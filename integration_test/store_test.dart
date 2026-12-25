// 스토어 스크린샷용. 서버·로그인 없이 예시 그룹으로 화면을 띄우고 'SHOT 이름'마다 캡처한다(release-app 스킬 capture.sh).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gachi_manbo/data/auth.dart';
import 'package:gachi_manbo/data/groups.dart';
import 'package:gachi_manbo/data/home_widgets.dart';
import 'package:gachi_manbo/data/reminders.dart';
import 'package:gachi_manbo/data/steps_service.dart';
import 'package:gachi_manbo/data/store.dart';
import 'package:gachi_manbo/main.dart';
import 'package:gachi_manbo/ui/banner_slot.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Steps implements StepsService {
  @override
  Future<StepsStatus> status() async => StepsStatus.connected;
  @override
  Future<StepsStatus> connect() async => StepsStatus.connected;
  @override
  Future<int?> todaySteps() async => 8240;
  @override
  Future<void> installHealthConnect() async {}
}

class _Auth extends AuthService {
  AuthUser? _u = const AuthUser(uid: 'me', nickname: '민영');
  @override
  AuthUser? get current => _u;
  @override
  List<SocialProvider> get providers => [SocialProvider.kakao, SocialProvider.google, SocialProvider.apple];
  @override
  Future<String?> signIn(SocialProvider p) async => null;
  @override
  Future<void> logout() async {
    _u = null;
    notifyListeners();
  }

  @override
  Future<String?> deleteAccount() async => null;
}

const _family = Group(
  id: 'g1',
  name: '우리 가족 만보방',
  goal: 10000,
  inviteCode: 'K7MP2QXA',
  yesterday: {'dad': true, 'mom': true, 'me': true, 'sis': true, 'grandma': false},
  members: [
    Member('아빠', 12480, userId: 'dad'),
    Member('엄마', 10110, userId: 'mom'),
    Member('민영', 8240, userId: 'me', isMe: true),
    Member('동생', 10050, userId: 'sis'),
    Member('할머니', 5300, userId: 'grandma'),
  ],
);
const _friends = Group(
  id: 'g2',
  name: '점심 산책 모임',
  goal: 7000,
  inviteCode: 'Q4TN8WZE',
  members: [
    Member('지수', 9120),
    Member('민영', 8240, userId: 'me', isMe: true),
    Member('현우', 6430),
  ],
);

class _Widgets extends HomeWidgets {
  @override
  Future<void> save({required bool signedIn, required int steps, required bool linked, List<Group> groups = const []}) async {}
}

class _Repo implements GroupRepo {
  @override
  Future<List<Group>> fetchGroups() async => const [_family, _friends];
  @override
  Future<String?> createGroup(String name, int goal) async => null;
  @override
  Future<String?> updateGroup(Group group, String name, int goal) async => null;
  @override
  Future<String?> joinGroup(String code) async => null;
  @override
  Future<void> uploadSteps(int steps) async {}
  @override
  Future<String?> leaveGroup(Group group) async => null;
  @override
  Future<({String? nickname, int? goal})> fetchProfile() async => (nickname: '민영', goal: 10000);
  @override
  Future<String?> updateNickname(String nickname) async => null;
  @override
  Future<String?> updateGoal(int goal) async => null;
}

class _Notes implements Reminders {
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> schedule(List<DailyNote> notes) async {}
  @override
  Future<void> cancelAll() async {}
}

void main() {
  final b = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  b.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    // ignore: avoid_print
    print('SHOT $name');
    await wait(t, 3500);
  }

  testWidgets('store', (t) async {
    BannerSlot.enabled = false;
    final prefs = await SharedPreferences.getInstance();
    final saved = {for (final k in prefs.getKeys()) k: prefs.get(k)};
    await prefs.setBool('onboarded', true);
    await prefs.setBool('guide_seen', true);
    await prefs.setBool('notes_on', true);
    final store = Store(prefs, steps: _Steps(), groups: _Repo(), reminders: _Notes(), widgets: _Widgets());
    await store.refreshProfile();
    final auth = _Auth();
    await t.pumpWidget(GachiManboApp(store: store, auth: auth));
    await wait(t, 4500);
    await shot(t, '01_home');

    await t.tap(find.text('우리 가족 만보방').first);
    await wait(t, 2500);
    await shot(t, '02_group');
    await t.pageBack();
    await wait(t, 1500);

    await t.tap(find.text('+ 만들기'));
    await wait(t, 2000);
    await t.enterText(find.byType(EditableText).first, '회사 계단 오르기');
    await wait(t, 300);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t, 1500);
    await shot(t, '03_create');
    final size = t.view.physicalSize / t.view.devicePixelRatio;
    await t.tapAt(Offset(size.width / 2, 120));
    await wait(t, 1500);

    await t.tap(find.text('알림').last);
    await wait(t, 2000);
    await shot(t, '04_notes');

    await auth.logout();
    await wait(t, 2500);
    await shot(t, '05_login');

    await prefs.clear();
    for (final e in saved.entries) {
      final v = e.value;
      if (v is bool) await prefs.setBool(e.key, v);
      if (v is String) await prefs.setString(e.key, v);
      if (v is int) await prefs.setInt(e.key, v);
    }
  });
}
