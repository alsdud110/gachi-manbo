import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gachi_manbo/data/mock.dart';
import 'package:gachi_manbo/data/steps_service.dart';
import 'package:gachi_manbo/data/store.dart';
import 'package:gachi_manbo/main.dart';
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

Future<Store> _store({bool onboarded = true, StepsService? steps}) async {
  SharedPreferences.setMockInitialValues({'onboarded': onboarded});
  return Store(await SharedPreferences.getInstance(), steps: steps ?? FakeSteps());
}

void main() {
  test('가족 방 집계: 성공 3명, 실패 2명, 예상 벌금 4,000원', () {
    final g = groups.first;
    expect(g.doneCount, 3);
    expect(g.failCount, 2);
    expect(g.expectedPenalty, 4000);
  });

  test('천 단위 쉼표', () {
    expect(comma(8240), '8,240');
    expect(won(4000), '4,000원');
  });

  test('정산 예시 합계', () {
    expect(settlements.first.total, 12000);
    expect(settlements.first.unpaid, 4000);
  });

  group('그룹 입력 검사', () {
    test('정상 값', () => expect(Store.groupError('가족', 10000, 2000), isNull));
    test('이름 비어 있음', () => expect(Store.groupError('  ', 10000, 2000), isNotNull));
    test('이름 너무 김', () => expect(Store.groupError('가' * 21, 10000, 2000), isNotNull));
    test('목표 범위 밖', () {
      expect(Store.groupError('가족', 10, 2000), isNotNull);
      expect(Store.groupError('가족', 99999, 2000), isNotNull);
      expect(Store.groupError('가족', null, 2000), isNotNull);
    });
    test('벌금 범위 밖', () => expect(Store.groupError('가족', 10000, 999999), isNotNull));
    test('잘못된 값이면 추가되지 않는다', () async {
      final s = await _store();
      expect(s.addGroup('', 10000, 2000), isFalse);
      expect(s.groups.length, groups.length);
      expect(s.addGroup('새 그룹', 10000, 0), isTrue);
      expect(s.groups.length, groups.length + 1);
    });
  });

  group('걸음 연동', () {
    test('연동 전에는 예시 걸음', () async {
      final s = await _store();
      await s.refreshSteps();
      expect(s.isRealSteps, isFalse);
      expect(s.steps, mySteps);
    });
    test('권한을 허용하면 실제 걸음으로 바뀐다', () async {
      final s = await _store(steps: FakeSteps(steps: 7777));
      expect(await s.connectSteps(), isTrue);
      expect(s.isRealSteps, isTrue);
      expect(s.steps, 7777);
    });
    test('권한을 거절하면 예시 걸음 그대로', () async {
      final s = await _store(steps: FakeSteps(grant: false));
      expect(await s.connectSteps(), isFalse);
      expect(s.steps, mySteps);
    });
    test('읽기에 실패하면 이전 값을 지키고 죽지 않는다', () async {
      final s = await _store(steps: FakeSteps(initial: StepsStatus.connected, steps: null));
      await s.refreshSteps();
      expect(s.steps, mySteps);
    });
    test('이 기기에서 못 쓰면 unavailable', () async {
      final s = await _store(steps: FakeSteps(initial: StepsStatus.unavailable));
      expect(await s.connectSteps(), isFalse);
      expect(s.stepsStatus, StepsStatus.unavailable);
    });
  });

  testWidgets('온보딩을 끝낸 사용자는 홈이 바로 보인다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store()));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('같이만보'), findsWidgets);
    expect(find.text('우리 가족 만보방'), findsOneWidget);
    expect(find.text('걸음 연동'), findsOneWidget);
  });

  testWidgets('정산 탭은 보여주기용 안내가 보인다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store()));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('정산'));
    await tester.pump(const Duration(seconds: 1));
    // FlowText 는 줄바꿈 보호용 보이지 않는 글자(U+2060)를 넣으므로 빼고 비교한다.
    expect(
      find.byWidgetPredicate((w) => w is Text && (w.data ?? '').replaceAll('\u2060', '').contains('보여주기용')),
      findsOneWidget,
    );
    expect(find.text('12월 모인 벌금'), findsOneWidget);
  });

  testWidgets('처음 켜면 온보딩이 먼저 나온다', (tester) async {
    await tester.pumpWidget(GachiManboApp(store: await _store(onboarded: false)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('건너뛰기'), findsOneWidget);
    await tester.tap(find.text('건너뛰기'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('나의 그룹'), findsOneWidget);
  });
}
