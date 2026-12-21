import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mock.dart' as mock;
import 'mock.dart' show Group, Member, comma;
import 'steps_service.dart';

/// 앱 상태. 그룹은 아직 더미, 걸음은 Health Connect/HealthKit에서 읽는다.
class Store extends ChangeNotifier {
  Store(this._prefs, {StepsService? steps})
      : _stepsService = steps ?? HealthStepsService(),
        _groups = [...mock.groups];

  final SharedPreferences _prefs;
  final StepsService _stepsService;
  final List<Group> _groups;

  static const nameMax = 20;
  static const goalMin = 1000, goalMax = 50000;
  static const penaltyMax = 100000;
  static const _onboardedKey = 'onboarded';

  List<Group> get groups => List.unmodifiable(_groups);
  bool get onboarded => _prefs.getBool(_onboardedKey) ?? false;

  Future<void> completeOnboarding() async {
    await _prefs.setBool(_onboardedKey, true);
    notifyListeners();
  }

  // ---- 걸음 ----

  StepsStatus _stepsStatus = StepsStatus.notConnected;
  int _steps = mock.mySteps;

  StepsStatus get stepsStatus => _stepsStatus;

  /// 연동 전에는 예시 걸음(8,240)을 보여준다.
  int get steps => _steps;
  bool get isRealSteps => _stepsStatus == StepsStatus.connected;

  /// 앱을 열 때·앞으로 돌아올 때 호출. 권한 창은 띄우지 않는다.
  Future<void> refreshSteps() async {
    _stepsStatus = await _stepsService.status();
    if (_stepsStatus == StepsStatus.connected) {
      final v = await _stepsService.todaySteps();
      if (v != null) _steps = v;
    }
    notifyListeners();
  }

  /// "걸음 연동" 버튼. 권한을 요청한다. 연동되면 true.
  Future<bool> connectSteps() async {
    _stepsStatus = await _stepsService.connect();
    if (_stepsStatus == StepsStatus.connected) {
      final v = await _stepsService.todaySteps();
      if (v != null) _steps = v;
    }
    notifyListeners();
    return _stepsStatus == StepsStatus.connected;
  }

  Future<void> installHealthConnect() => _stepsService.installHealthConnect();

  // ---- 그룹 ----

  /// 그룹 입력 검사. 문제가 있으면 사용자에게 보여줄 문장, 없으면 null.
  static String? groupError(String name, int? goal, int? penalty) {
    final n = name.trim();
    if (n.isEmpty) return '그룹 이름을 적어주세요';
    if (n.length > nameMax) return '그룹 이름은 $nameMax자까지예요';
    if (goal == null || goal < goalMin || goal > goalMax) {
      return '목표 걸음은 ${comma(goalMin)}~${comma(goalMax)} 사이로 정해주세요';
    }
    if (penalty == null || penalty < 0 || penalty > penaltyMax) {
      return '벌금은 0~${comma(penaltyMax)}원 사이로 정해주세요';
    }
    return null;
  }

  /// 새 그룹. 검사를 통과하지 못하면 false.
  bool addGroup(String name, int? goal, int? penalty) {
    if (groupError(name, goal, penalty) != null) return false;
    _groups.add(Group(
      name: name.trim(),
      goal: goal!,
      penalty: penalty!,
      members: [Member('민영', _steps)],
    ));
    notifyListeners();
    return true;
  }
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);

  static Store of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
