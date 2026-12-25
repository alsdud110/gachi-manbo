import 'package:flutter/material.dart' show Switch, TextField;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gachi_manbo/data/auth.dart';
import 'package:gachi_manbo/data/groups.dart';
import 'package:gachi_manbo/data/home_widgets.dart';
import 'package:gachi_manbo/data/mock.dart';
import 'package:gachi_manbo/data/reminders.dart';
import 'package:gachi_manbo/data/steps_service.dart';
import 'package:gachi_manbo/data/store.dart';
import 'package:gachi_manbo/main.dart';
import 'package:gachi_manbo/ui/splash.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeSteps implements StepsService {
  FakeSteps({this.initial = StepsStatus.notConnected, this.grant = true, this.steps = 5000});
  StepsStatus initial;
  final bool grant;
  final int? steps;

  @override
  Future<StepsStatus> status() async => initial;

  @override
  Future<StepsStatus> connect() async {
    if (initial == StepsStatus.unavailable || initial == StepsStatus.needsInstall) return initial;
    initial = grant ? StepsStatus.connected : StepsStatus.notConnected;
    return initial;
  }

  @override
  Future<int?> todaySteps() async => steps;

  @override
  Future<void> installHealthConnect() async {}
}

/// 서버 없이 도는 로그인.
class FakeAuth extends AuthService {
  FakeAuth({bool signedIn = true}) : _user = signedIn ? const AuthUser(uid: 'u1', nickname: '민영') : null;
  AuthUser? _user;
  String? nextError;

  @override
  AuthUser? get current => _user;

  @override
  List<SocialProvider> get providers => SocialProvider.values;

  @override
  Future<String?> signIn(SocialProvider provider) async {
    if (nextError != null) return nextError;
    _user = AuthUser(uid: 'u1', nickname: '', provider: provider);
    notifyListeners();
    return null;
  }

  @override
  Future<void> logout() async {
    _user = null;
    notifyListeners();
  }

  @override
  Future<String?> deleteAccount() async {
    await logout();
    return null;
  }

  @override
  Future<String?> signInReview(String email, String password) async {
    if (email != 'review@example.com' || password != 'pw') return '이메일이나 비밀번호가 맞지 않아요. 다시 확인해 주세요';
    _user = const AuthUser(uid: 'u1', nickname: '심사');
    notifyListeners();
    return null;
  }
}

const _family = Group(
  id: 'g1',
  name: '우리 가족 만보방',
  goal: 10000,
  inviteCode: 'K7MP2QXA',
  yesterday: {'me': true, 'grandma': false},
  members: [
    Member('아빠', 10420),
    Member('엄마', 10110),
    Member('민영', 8240, userId: 'me', isMe: true),
    Member('동생', 10050),
    Member('할머니', 5300, userId: 'grandma'),
  ],
);

/// 서버 없이 도는 그룹 저장소. 코드 'K7MP2QXA' 는 [_family] 로 들어간다.
class FakeRepo implements GroupRepo {
  FakeRepo([List<Group>? groups, this.goal = 8000]) : groups = [...?groups];
  final List<Group> groups;
  int? uploaded;
  bool offline = false;

  @override
  Future<List<Group>> fetchGroups() async {
    if (offline) throw Exception('offline');
    return List.of(groups);
  }

  @override
  Future<String?> createGroup(String name, int goal) async {
    groups.add(Group(name: name, goal: goal, members: const [Member('민영', 0, isMe: true)]));
    return null;
  }

  @override
  Future<String?> updateGroup(Group group, String name, int goal) async {
    final i = groups.indexWhere((g) => g.id == group.id);
    final g = groups[i];
    groups[i] = Group(id: g.id, name: name, goal: goal, members: g.members, inviteCode: g.inviteCode, isOwner: g.isOwner, yesterday: g.yesterday);
    return null;
  }

  @override
  Future<String?> joinGroup(String code) async {
    if (code != 'K7MP2QXA') return '초대 코드를 찾지 못했어요. 코드를 다시 확인해 주세요';
    groups.add(_family);
    return null;
  }

  @override
  Future<void> uploadSteps(int steps) async => uploaded = steps;

  @override
  Future<String?> leaveGroup(Group group) async {
    groups.removeWhere((g) => g.id == group.id);
    return null;
  }

  String nickname = '민영';
  int? goal;

  @override
  Future<({String? nickname, int? goal})> fetchProfile() async => (nickname: nickname, goal: goal);

  @override
  Future<String?> updateGoal(int g) async {
    goal = g;
    return null;
  }

  @override
  Future<String?> updateNickname(String name) async {
    nickname = name;
    return null;
  }
}

/// 기기 알림 대신 예약 내용을 기억만 한다.
class FakeReminders implements Reminders {
  FakeReminders({this.grant = true});
  final bool grant;
  List<DailyNote>? scheduled;

  @override
  Future<bool> requestPermission() async => grant;

  @override
  Future<void> schedule(List<DailyNote> notes) async => scheduled = notes;

  @override
  Future<void> cancelAll() async => scheduled = null;
}

/// 홈 화면 위젯 저장 기록만 남긴다(플러그인 없음).
class FakeWidgets extends HomeWidgets {
  final saved = <({bool signedIn, int groups})>[];

  @override
  Future<void> save({required bool signedIn, required int steps, required bool linked, List<Group> groups = const []}) async =>
      saved.add((signedIn: signedIn, groups: groups.length));
}

Future<Store> _store({
  bool onboarded = true,
  bool guideSeen = true,
  StepsService? steps,
  FakeRepo? repo,
  FakeReminders? reminders,
  FakeWidgets? widgets,
}) async {
  SharedPreferences.setMockInitialValues({'onboarded': onboarded, 'guide_seen': guideSeen});
  final store = Store(
    await SharedPreferences.getInstance(),
    steps: steps ?? FakeSteps(),
    groups: repo ?? FakeRepo([_family]),
    reminders: reminders ?? FakeReminders(),
    widgets: widgets ?? FakeWidgets(),
  );
  await store.refreshProfile(); // 앱에서는 로그인 직후 받는 내 목표·이름
  return store;
}

/// BrokenText·FlowText 는 줄바꿈 보호용 보이지 않는 글자(U+2060)를 넣으므로 빼고 비교한다.
Finder _shown(String text) => find.byWidgetPredicate((w) {
  final t = w is RichText ? w.text.toPlainText() : null; // Text 도 안에서 RichText 를 그리므로 RichText 만 본다
  return t != null && t.replaceAll('\u2060', '') == text;
});

/// 켜질 때 발자국 스플래시(1.4초)를 넘기고 앱 화면이 자리 잡을 때까지 진행한다.
Future<void> _boot(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  test('가족 방 집계: 달성 3명, 아직 2명', () {
    const g = _family;
    expect(g.doneCount, 3);
    expect(g.failCount, 2);
  });

  test('천 단위 쉼표', () {
    expect(comma(8240), '8,240');
  });

  group('그룹 입력 검사', () {
    test('정상 값', () => expect(Store.groupError('가족', 10000), isNull));
    test('이름 비어 있음', () => expect(Store.groupError('  ', 10000), isNotNull));
    test('이름 너무 김', () => expect(Store.groupError('가' * 21, 10000), isNotNull));
    test('목표 범위 밖', () {
      expect(Store.groupError('가족', 10), isNotNull);
      expect(Store.groupError('가족', 99999), isNotNull);
      expect(Store.groupError('가족', null), isNotNull);
    });
    test('잘못된 값이면 서버에 보내지 않는다', () async {
      final repo = FakeRepo();
      final s = await _store(repo: repo);
      expect(await s.addGroup('', 10000), isNotNull);
      expect(repo.groups, isEmpty);
      expect(await s.addGroup('새 그룹', 10000), isNull);
      expect(s.groups.single.name, '새 그룹');
    });
  });

  group('초대 코드', () {
    test('형식이 틀리면 서버에 묻지 않는다', () async {
      final s = await _store(repo: FakeRepo());
      expect(await s.joinGroup('abc'), '초대 코드 8자리를 확인해 주세요');
      expect(s.groups, isEmpty);
    });
    test('소문자·공백이 있어도 들어간다', () async {
      final s = await _store(repo: FakeRepo());
      expect(await s.joinGroup(' k7mp2qxa '), isNull);
      expect(s.groups.single.name, '우리 가족 만보방');
    });
    test('없는 코드면 서버 안내 문구', () async {
      final s = await _store(repo: FakeRepo());
      expect(await s.joinGroup('ZZZZZZZZ'), '초대 코드를 찾지 못했어요. 코드를 다시 확인해 주세요');
    });
  });

  group('그룹 나가기 · 이름', () {
    test('나가면 목록에서 빠진다', () async {
      final s = await _store();
      await s.refreshGroups();
      expect(await s.leaveGroup(s.groups.single), isNull);
      expect(s.groups, isEmpty);
    });
    test('이름은 1~20자', () async {
      final repo = FakeRepo();
      final s = await _store(repo: repo);
      expect(await s.updateNickname('   '), isNotNull);
      expect(await s.updateNickname('가' * 21), isNotNull);
      expect(repo.nickname, '민영');
      expect(await s.updateNickname(' 걷는민영 '), isNull);
      expect(repo.nickname, '걷는민영');
      expect(s.nickname, '걷는민영');
    });
  });

  group('개인 목표', () {
    test('처음엔 목표가 없고, 정하면 저장된다', () async {
      final repo = FakeRepo(null, null);
      final s = await _store(repo: repo);
      await s.refreshProfile();
      expect(s.goal, isNull);
      expect(await s.setGoal(999), isNotNull);
      expect(await s.setGoal(null), isNotNull);
      expect(await s.setGoal(7000), isNull);
      expect(repo.goal, 7000);
      expect(s.goal, 7000);
    });
  });

  group('알림(이 휴대폰에서 예약)', () {
    test('하루 4개, 시각 순서대로', () {
      final notes = dailyNotes();
      expect(notes.map((n) => n.timeLabel), ['오전 8:00', '오후 6:00', '오후 10:00', '오전 12:00']);
      expect(notes.first.body, '하루 목표를 정하고 시작해요.');
    });
    test('목표가 있으면 문구에 넣고, 걸음 숫자는 넣지 않는다', () {
      final notes = dailyNotes(goal: 8000, groupCount: 1);
      expect(notes.first.body, '오늘 목표는 8,000걸음이에요.');
      expect(notes[1].body, contains('그룹 멤버'));
      expect(notes.any((n) => n.body.contains('8,240')), isFalse);
    });
    test('권한을 거절하면 켜지지 않는다', () async {
      final r = FakeReminders(grant: false);
      final s = await _store(reminders: r);
      expect(await s.turnNotesOn(), isFalse);
      expect(s.notesOn, isFalse);
      expect(r.scheduled, isNull);
    });
    test('켜면 4개 예약, 목표를 바꾸면 새 문구로 다시 예약, 끄면 모두 취소', () async {
      final r = FakeReminders();
      final s = await _store(reminders: r, repo: FakeRepo());
      expect(await s.turnNotesOn(), isTrue);
      expect(r.scheduled, hasLength(4));
      await s.setGoal(6000);
      expect(r.scheduled!.first.body, '오늘 목표는 6,000걸음이에요.');
      await s.turnNotesOff();
      expect(r.scheduled, isNull);
      expect(s.notesOn, isFalse);
    });
  });

  group('목표 없이는 그룹 못 씀', () {
    test('만들기·코드로 들어가기 둘 다 막고 안내한다', () async {
      final repo = FakeRepo(null, null);
      final s = await _store(repo: repo);
      expect(await s.addGroup('새 그룹', 10000), Store.needGoal);
      expect(await s.joinGroup('K7MP2QXA'), Store.needGoal);
      expect(repo.groups, isEmpty);
    });
  });

  group('서버 연결', () {
    test('실제 걸음을 읽으면 서버에 올린다', () async {
      final repo = FakeRepo();
      final s = await _store(
        steps: FakeSteps(initial: StepsStatus.connected, steps: 6543),
        repo: repo,
      );
      await s.refreshAll();
      expect(repo.uploaded, 6543);
    });
    test('연동 전에는 서버에 올리지 않는다', () async {
      final repo = FakeRepo();
      final s = await _store(repo: repo);
      await s.refreshAll();
      expect(repo.uploaded, isNull);
    });
    test('그룹을 못 받아도 죽지 않고 안내한다', () async {
      final s = await _store(repo: FakeRepo()..offline = true);
      await s.refreshGroups();
      expect(s.groups, isEmpty);
      expect(s.groupsError, isNotNull);
    });
  });

  group('걸음 연동', () {
    test('연동 전에는 0보(지어낸 숫자 없음)', () async {
      final s = await _store();
      await s.refreshSteps();
      expect(s.isRealSteps, isFalse);
      expect(s.steps, 0);
    });
    test('권한을 허용하면 실제 걸음으로 바뀐다', () async {
      final s = await _store(steps: FakeSteps(steps: 7777));
      expect(await s.connectSteps(), isTrue);
      expect(s.isRealSteps, isTrue);
      expect(s.steps, 7777);
    });
    test('권한을 거절하면 0보 그대로', () async {
      final s = await _store(steps: FakeSteps(grant: false));
      expect(await s.connectSteps(), isFalse);
      expect(s.steps, 0);
    });
    test('읽기에 실패하면 이전 값을 지키고 죽지 않는다', () async {
      final s = await _store(steps: FakeSteps(initial: StepsStatus.connected, steps: null));
      await s.refreshSteps();
      expect(s.steps, 0);
    });
    test('이 기기에서 못 쓰면 unavailable', () async {
      final s = await _store(steps: FakeSteps(initial: StepsStatus.unavailable));
      expect(await s.connectSteps(), isFalse);
      expect(s.stepsStatus, StepsStatus.unavailable);
    });
  });

  testWidgets('온보딩을 끝낸 사용자는 홈이 바로 보인다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store(), auth: FakeAuth()));
    await _boot(tester);
    expect(find.text('같이만보'), findsWidgets);
    expect(find.text('우리 가족 만보방'), findsOneWidget);
    expect(find.text('걸음 연동'), findsOneWidget);
  });

  testWidgets('처음 홈에 오면 버튼을 하나씩 짚어주고, 다시는 안 나온다', (tester) async {
    final store = await _store(guideSeen: false, repo: FakeRepo());
    await tester.pumpWidget(GachiManboApp(store: store, auth: FakeAuth()));
    await _boot(tester);
    await tester.pump(const Duration(milliseconds: 300)); // 안내 창이 뜨는 프레임
    expect(_shown('먼저 하루 목표를 정해요'), findsOneWidget);
    await tester.tap(find.text('다음'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_shown('걸음을 연동해요'), findsOneWidget);
    await tester.tap(find.text('다음'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_shown('그룹을 만들거나 코드로 들어가요'), findsOneWidget);
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(_shown('그룹을 만들거나 코드로 들어가요'), findsNothing);
    expect(store.guideSeen, isTrue);
  });

  testWidgets('안내는 건너뛸 수 있다', (tester) async {
    final store = await _store(guideSeen: false, repo: FakeRepo());
    await tester.pumpWidget(GachiManboApp(store: store, auth: FakeAuth()));
    await _boot(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('건너뛰기'));
    await tester.pumpAndSettle();
    expect(_shown('먼저 하루 목표를 정해요'), findsNothing);
    expect(store.guideSeen, isTrue);
  });

  testWidgets('목표를 안 정했으면 10,000보를 멋대로 보여주지 않는다', (tester) async {
    await tester.pumpWidget(
      GachiManboApp(
        store: await _store(repo: FakeRepo(null, null)),
        auth: FakeAuth(),
      ),
    );
    await _boot(tester);
    expect(find.textContaining('10,000'), findsNothing);
    expect(find.textContaining('8,240'), findsNothing); // 연동 전 지어낸 걸음 없음
    expect(_shown('걸음 연동 전이에요. 연동하면 오늘 내 걸음이 보여요.'), findsOneWidget);
    expect(find.text('목표 정하기'), findsOneWidget);
    await tester.tap(find.text('목표 정하기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, '6000');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('목표 6,000걸음 · 바꾸기'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('알림 탭에서 켜고 끈다', (tester) async {
    final r = FakeReminders();
    await tester.pumpWidget(
      GachiManboApp(
        store: await _store(reminders: r),
        auth: FakeAuth(),
      ),
    );
    await _boot(tester);
    await tester.tap(find.text('알림').last);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(r.scheduled, hasLength(4));
    await tester.tap(find.text('알림 받기'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(r.scheduled, isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('목표 없이 그룹 만들기를 누르면 목표부터 정하라고 막는다', (tester) async {
    await tester.pumpWidget(
      GachiManboApp(
        store: await _store(repo: FakeRepo(null, null)),
        auth: FakeAuth(),
      ),
    );
    await _boot(tester);
    await tester.tap(find.text('+ 만들기'));
    await tester.pumpAndSettle();
    expect(_shown('목표를 정해야 그룹을 만들거나 들어갈 수 있어요.'), findsOneWidget);
    expect(find.text('그룹 만들기'), findsNothing);
    await tester.tap(find.text('목표 정하기').last);
    await tester.pumpAndSettle();
    expect(find.text('내 하루 목표'), findsOneWidget);
  });

  testWidgets('그룹 화면 위에 오늘 몇 명 중 몇 명이 채웠는지 보인다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store(), auth: FakeAuth()));
    await _boot(tester);
    await tester.tap(find.text('우리 가족 만보방'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 5명 달성', findRichText: true), findsOneWidget);
    expect(find.text('2명이 아직 걷는 중이에요'), findsOneWidget);
  });

  testWidgets('그룹 화면을 아래로 당기면 친구 걸음을 새로 받는다', (tester) async {
    final repo = FakeRepo([_family]);
    await tester.pumpWidget(
      GachiManboApp(
        store: await _store(repo: repo),
        auth: FakeAuth(),
      ),
    );
    await _boot(tester);
    await tester.tap(find.text('우리 가족 만보방'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('할머니'), 200);
    expect(find.text('5,300보', findRichText: true), findsOneWidget);
    // 그사이 할머니가 앱을 열어 걸음을 올렸다
    repo.groups[0] = Group(
      id: _family.id,
      name: _family.name,
      goal: _family.goal,
      inviteCode: _family.inviteCode,
      members: [for (final m in _family.members) m.name == '할머니' ? Member('할머니', 9876, userId: 'grandma') : m],
    );
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000)); // 맨 위로
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 400)); // 맨 위에서 더 당김
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('할머니'), 200);
    expect(find.text('9,876보', findRichText: true), findsOneWidget);
    expect(find.text('5,300보', findRichText: true), findsNothing);
  });

  testWidgets('켜질 때 발자국 스플래시가 1.4초 뒤 사라지고, 그 뒤에 앱 화면이 시작된다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store(onboarded: false), auth: FakeAuth(signedIn: false)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(FootstepSplash.layerKey), findsOneWidget);
    expect(find.text('건너뛰기'), findsNothing); // 스플래시 뒤에서 온보딩이 먼저 돌지 않는다
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byKey(FootstepSplash.layerKey), findsNothing);
    expect(find.text('건너뛰기'), findsOneWidget);
  });

  testWidgets('그룹이 없으면 만들기·코드 안내가 보인다', (tester) async {
    await tester.pumpWidget(
      GachiManboApp(
        store: await _store(repo: FakeRepo()),
        auth: FakeAuth(),
      ),
    );
    await _boot(tester);
    expect(
      find.byWidgetPredicate((w) => w is Text && (w.data ?? '').replaceAll('\u2060', '').contains('아직 그룹이 없어요')),
      findsOneWidget,
    );
    expect(find.text('코드로 들어가기'), findsOneWidget);
  });

  testWidgets('주인은 그룹 이름·목표를 바꾸고, 멤버에게는 편집이 없다', (tester) async {
    final mine = Group(id: 'g2', name: '회사 걷기', goal: 10000, isOwner: true, members: const [Member('민영', 9000, isMe: true)]);
    final repo = FakeRepo([_family, mine]);
    await tester.pumpWidget(GachiManboApp(store: await _store(repo: repo), auth: FakeAuth()));
    await _boot(tester);
    await tester.tap(find.text('우리 가족 만보방'));
    await tester.pumpAndSettle();
    expect(find.text('편집'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('회사 걷기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('회사 걷기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('편집'));
    await tester.pumpAndSettle();
    expect(find.text('그룹 편집'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '점심 산책');
    await tester.enterText(find.byType(TextField).last, '500');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('그룹 편집'), findsOneWidget); // 범위 밖 목표는 막힌다
    await tester.pump(const Duration(seconds: 2));
    await tester.enterText(find.byType(TextField).last, '8000');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(repo.groups.last.name, '점심 산책');
    expect(repo.groups.last.goal, 8000);
    expect(find.text('점심 산책'), findsOneWidget); // 앱바 제목
    expect(find.byWidgetPredicate((w) => w is Text && (w.data ?? '').replaceAll('\u2060', '').contains('8,000보')), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('그룹 화면에 초대 코드가 보인다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store(), auth: FakeAuth()));
    await _boot(tester);
    await tester.tap(find.text('우리 가족 만보방'));
    await tester.pumpAndSettle();
    expect(find.text('K7MP2QXA'), findsOneWidget);
    expect(find.text('달성 1명 · 미달 1명'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('민영 (나)'), 200);
    expect(find.text('어제 달성'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('어제 미달'), 200);
    await tester.scrollUntilVisible(find.text('그룹 나가기'), 200);
    await tester.tap(find.text('그룹 나가기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    expect(find.text('우리 가족 만보방'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('처음 켜면 온보딩이 먼저 나온다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store(onboarded: false), auth: FakeAuth(signedIn: false)));
    await _boot(tester);
    expect(find.text('건너뛰기'), findsOneWidget);
    await tester.tap(find.text('건너뛰기'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('카카오로 시작하기'), findsOneWidget);
    await tester.tap(find.text('카카오로 시작하기'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('나의 그룹'), findsOneWidget);
  });

  testWidgets('로그인에 실패하면 화면에 남고 안내가 뜬다', (tester) async {
    final auth = FakeAuth(signedIn: false)..nextError = '로그인에 실패했어요. 잠시 뒤 다시 시도해 주세요';
    await tester.pumpWidget(GachiManboApp(store: await _store(), auth: auth));
    await _boot(tester);
    await tester.tap(find.text('Google로 시작하기'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('로그인에 실패했어요. 잠시 뒤 다시 시도해 주세요'), findsOneWidget);
    expect(find.text('Google로 시작하기'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('로그인 화면의 같이만보를 길게 누르면 심사용 이메일 로그인이 나온다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store(), auth: FakeAuth(signedIn: false)));
    await _boot(tester);
    expect(find.text('심사용 로그인'), findsNothing);
    await tester.longPress(find.text('같이만보'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('심사용 로그인'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).at(0), 'review@example.com');
    await tester.enterText(find.byType(EditableText).at(1), 'wrong');
    await tester.tap(find.text('로그인'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('이메일이나 비밀번호가 맞지 않아요. 다시 확인해 주세요'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).at(1), 'pw');
    await tester.tap(find.text('로그인'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('나의 그룹'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('설정에서 로그아웃하면 로그인 화면으로 돌아가고, 위젯에서도 그룹을 지운다', (tester) async {
    final widgets = FakeWidgets();
    await tester.pumpWidget(GachiManboApp(store: await _store(widgets: widgets), auth: FakeAuth()));
    await _boot(tester);
    expect(widgets.saved.last, (signedIn: true, groups: 1));
    await tester.tap(find.text('설정'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('민영'), findsOneWidget);
    await tester.tap(find.text('로그아웃'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('카카오로 시작하기'), findsOneWidget);
    expect(widgets.saved.last, (signedIn: false, groups: 0));
  });
}
