import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'groups.dart';
import 'home_widgets.dart';
import 'mock.dart' show comma;
import 'reminders.dart';
import 'steps_service.dart';

/// 앱 상태. 그룹·멤버 걸음은 서버(GroupRepo), 내 걸음은 Health Connect/HealthKit에서 읽는다.
class Store extends ChangeNotifier {
  Store(this._prefs, {StepsService? steps, GroupRepo? groups, Reminders? reminders, HomeWidgets? widgets})
      : _widgets = widgets ?? HomeWidgets(),
        _stepsService = steps ?? HealthStepsService(),
        _repo = groups ?? SupabaseGroupRepo(),
        _reminders = reminders ?? LocalReminders();

  final SharedPreferences _prefs;
  final StepsService _stepsService;
  final GroupRepo _repo;
  final Reminders _reminders;
  final HomeWidgets _widgets;
  List<Group> _groups = const [];

  static const nameMax = 20;
  static const goalMin = 1000, goalMax = 50000;
  static const _onboardedKey = 'onboarded';

  List<Group> get groups => _groups;
  bool get onboarded => _prefs.getBool(_onboardedKey) ?? false;

  Future<void> completeOnboarding() async {
    await _prefs.setBool(_onboardedKey, true);
    notifyListeners();
  }

  static const _guideKey = 'guide_seen';

  /// 홈의 버튼 짚어주기 안내를 봤는지(건너뛰기 포함). 기기마다 한 번만 보여준다.
  bool get guideSeen => _prefs.getBool(_guideKey) ?? false;

  Future<void> markGuideSeen() => _prefs.setBool(_guideKey, true);

  // ---- 걸음 ----

  StepsStatus _stepsStatus = StepsStatus.notConnected;
  int _steps = 0;

  StepsStatus get stepsStatus => _stepsStatus;

  /// 연동 전에는 0보(멋대로 숫자를 지어내지 않는다). 연동 전이라는 건 홈에서 따로 알린다.
  int get steps => _steps;
  bool get isRealSteps => _stepsStatus == StepsStatus.connected;

  /// 앱을 열 때·앞으로 돌아올 때 호출. 권한 창은 띄우지 않는다.
  Future<void> refreshSteps() async {
    _stepsStatus = await _stepsService.status();
    if (_stepsStatus == StepsStatus.connected) {
      final v = await _stepsService.todaySteps();
      if (v != null) {
        _steps = v;
        await _repo.uploadSteps(v);
      }
    }
    notifyListeners();
  }

  /// 앱을 열 때·앞으로 돌아올 때. 내 걸음을 올린 뒤 그룹 현황을 받는다.
  Future<void> refreshAll() async {
    await refreshSteps();
    await Future.wait([refreshGroups(), refreshProfile()]);
    await _rescheduleNotes();
  }

  // ---- 알림(이 휴대폰에서 예약) ----

  static const _notesKey = 'notes_on';

  bool get notesOn => _prefs.getBool(_notesKey) ?? false;

  /// 지금 기록(목표·그룹 수)으로 만든 하루 알림 4개. 알림 탭 미리보기와 예약에 같이 쓴다.
  List<DailyNote> get notes => dailyNotes(goal: _goal, groupCount: _groups.length);

  /// 알림 켜기. 권한을 거절하면 false.
  Future<bool> turnNotesOn() async {
    if (!await _reminders.requestPermission()) return false;
    await _prefs.setBool(_notesKey, true);
    await _reminders.schedule(notes);
    notifyListeners();
    return true;
  }

  Future<void> turnNotesOff() async {
    await _prefs.setBool(_notesKey, false);
    await _reminders.cancelAll();
    notifyListeners();
  }

  /// 목표·그룹이 바뀌면 문구도 바뀌므로 다시 예약한다.
  Future<void> _rescheduleNotes() async {
    if (notesOn) await _reminders.schedule(notes);
  }

  /// "걸음 연동" 버튼. 권한을 요청한다. 연동되면 true.
  Future<bool> connectSteps() async {
    _stepsStatus = await _stepsService.connect();
    if (_stepsStatus == StepsStatus.connected) {
      final v = await _stepsService.todaySteps();
      if (v != null) {
        _steps = v;
        await _repo.uploadSteps(v);
        await refreshGroups();
      }
    }
    notifyListeners();
    return _stepsStatus == StepsStatus.connected;
  }

  Future<void> installHealthConnect() => _stepsService.installHealthConnect();

  // ---- 그룹 ----

  /// 그룹 입력 검사. 문제가 있으면 사용자에게 보여줄 문장, 없으면 null.
  static String? groupError(String name, int? goal) {
    final n = name.trim();
    if (n.isEmpty) return '그룹 이름을 적어주세요';
    if (n.length > nameMax) return '그룹 이름은 $nameMax자까지예요';
    final goalErr = goalError(goal);
    if (goalErr != null) return goalErr;
    return null;
  }

  bool _groupsLoading = false;
  bool _groupsLoaded = false;
  String? _groupsError;

  /// 처음 불러오는 중. 이미 한 번 받은 뒤의 새로고침은 화면을 비우지 않는다.
  bool get groupsLoading => _groupsLoading && !_groupsLoaded;
  String? get groupsError => _groupsError;

  Future<void> refreshGroups() async {
    _groupsLoading = true;
    notifyListeners();
    try {
      _groups = await _repo.fetchGroups();
      _groupsLoaded = true;
      _groupsError = null;
    } catch (e) {
      debugPrint('fetch groups failed: $e');
      _groupsError = '그룹을 불러오지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';
    }
    _groupsLoading = false;
    notifyListeners();
    if (_groupsError == null) await syncWidgets();
  }

  /// 홈 화면 위젯에 지금 걸음·그룹을 넘긴다. 로그아웃하면 signedIn: false.
  Future<void> syncWidgets({bool signedIn = true}) =>
      _widgets.save(signedIn: signedIn, steps: _steps, linked: isRealSteps, groups: signedIn ? _groups : const []);

  /// 로그아웃하면 이전 계정의 그룹을 지운다.
  void clearGroups() {
    _groups = const [];
    _nickname = null;
    _goal = null;
    _profileLoaded = false;
    _groupsLoaded = false;
    _groupsError = null;
    notifyListeners();
  }

  /// 새 그룹. 성공하면 null, 실패하면 안내 문구.
  /// 하루 목표를 정해야 그룹을 만들거나 들어갈 수 있다.
  static const needGoal = '먼저 하루 목표를 정해 주세요. 목표를 정해야 그룹을 만들거나 들어갈 수 있어요';

  Future<String?> addGroup(String name, int? goal) async {
    if (_goal == null) return needGoal;
    final error = groupError(name, goal);
    if (error != null) return error;
    final fail = await _repo.createGroup(name.trim(), goal!);
    if (fail != null) return fail;
    await refreshGroups();
    return null;
  }

  /// 그룹 이름·목표 바꾸기(주인만). 성공하면 null, 실패하면 안내 문구.
  Future<String?> editGroup(Group group, String name, int? goal) async {
    final error = groupError(name, goal);
    if (error != null) return error;
    final fail = await _repo.updateGroup(group, name.trim(), goal!);
    if (fail != null) return fail;
    await refreshGroups();
    return null;
  }

  /// 그룹 나가기(주인이면 그룹 삭제). 성공하면 null, 실패하면 안내 문구.
  Future<String?> leaveGroup(Group group) async {
    final fail = await _repo.leaveGroup(group);
    if (fail != null) return fail;
    await refreshGroups();
    return null;
  }

  // ---- 닉네임 ----

  static const nicknameMax = 20;
  String? _nickname;

  /// 그룹 멤버에게 보이는 내 이름. 아직 못 받았으면 null.
  String? get nickname => _nickname;

  int? _goal;
  bool _profileLoaded = false;

  /// 개인 하루 목표. 아직 정하지 않았으면 null(그룹 없이 혼자 쓸 때도 이 목표를 본다).
  int? get goal => _goal;

  /// 프로필을 한 번이라도 받았는지. 받기 전에는 '목표를 정해 주세요'를 띄우지 않는다.
  bool get profileLoaded => _profileLoaded;

  Future<void> refreshProfile() async {
    final p = await _repo.fetchProfile();
    _nickname = p.nickname;
    _goal = p.goal;
    _profileLoaded = true;
    notifyListeners();
  }

  static String? goalError(int? goal) => goal == null || goal < goalMin || goal > goalMax
      ? '목표 걸음은 ${comma(goalMin)}~${comma(goalMax)} 사이로 정해주세요'
      : null;

  Future<String?> setGoal(int? goal) async {
    final error = goalError(goal);
    if (error != null) return error;
    final fail = await _repo.updateGoal(goal!);
    if (fail != null) return fail;
    _goal = goal;
    notifyListeners();
    await _rescheduleNotes();
    return null;
  }

  static String? nicknameError(String name) {
    final n = name.trim();
    if (n.isEmpty) return '이름을 적어주세요';
    if (n.length > nicknameMax) return '이름은 $nicknameMax자까지예요';
    return null;
  }

  Future<String?> updateNickname(String name) async {
    final error = nicknameError(name);
    if (error != null) return error;
    final fail = await _repo.updateNickname(name.trim());
    if (fail != null) return fail;
    _nickname = name.trim();
    await refreshGroups();
    return null;
  }

  /// 초대 코드로 들어가기. 성공하면 null, 실패하면 안내 문구.
  Future<String?> joinGroup(String code) async {
    if (_goal == null) return needGoal;
    final c = code.trim().toUpperCase();
    if (!RegExp(r'^[A-HJKMNP-Z2-9]{8}$').hasMatch(c)) return '초대 코드 8자리를 확인해 주세요';
    final fail = await _repo.joinGroup(c);
    if (fail != null) return fail;
    await refreshGroups();
    return null;
  }
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);

  static Store of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
