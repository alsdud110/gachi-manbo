// 처음 설치부터 계정 삭제까지 실제 앱·실제 서버로 한 번에 눌러 보는 흐름(녹화용).
// 소셜 로그인은 계정 비밀번호가 필요해 자동화할 수 없으므로 개발 빌드의 "로그인 없이 시작"(익명)으로 들어간다.
// 마지막에 계정을 지워 서버에 남는 데이터가 없다.
// 실행: 앱을 지운 뒤 flutter test integration_test/full_flow_test.dart -d <시뮬레이터>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gachi_manbo/main.dart' as app;
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // 녹화에서 사람이 쓰는 속도처럼 보이도록 실제 시간으로 화면을 그린다.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, [int ms = 1200]) async {
    await t.pump();
    await Future<void>.delayed(Duration(milliseconds: ms));
    await t.pump();
  }

  /// [finder] 가 나타날 때까지 기다린다(서버 응답 등). 없으면 실패.
  Future<void> until(WidgetTester t, Finder finder, {int seconds = 20}) async {
    for (var i = 0; i < seconds * 5; i++) {
      if (finder.evaluate().isNotEmpty) return;
      await wait(t, 200);
    }
    fail('기다려도 안 나옴: $finder');
  }

  Future<void> gone(WidgetTester t, Finder finder, {int seconds = 10}) async {
    for (var i = 0; i < seconds * 5; i++) {
      if (finder.evaluate().isEmpty) return;
      await wait(t, 200);
    }
    fail('사라지지 않음: $finder');
  }

  Future<void> tap(WidgetTester t, Finder finder, [int after = 1200]) async {
    await until(t, finder);
    await t.tap(finder.first);
    await wait(t, after);
  }

  /// BrokenText·FlowText 는 보이지 않는 줄바꿈 보호 글자(U+2060)를 넣으므로 빼고 찾는다.
  Finder shown(String text) => find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().replaceAll('⁠', '') == text);

  testWidgets('처음 설치 → 온보딩 → 로그인 → 사용법 안내 → 목표 → 그룹 → 알림 → 설정 → 계정 삭제', (t) async {
    await app.main();
    // 중간에 실패해도 서버에 만든 테스트 계정(그룹·걸음 포함)을 지운다. 끝까지 가면 이미 지워져 있다.
    addTearDown(() async {
      if (Supabase.instance.client.auth.currentUser == null) return;
      try {
        await Supabase.instance.client.rpc<void>('delete_account');
      } catch (_) {}
    });
    await wait(t, 2000);

    // 1. 온보딩 3장
    await tap(t, find.text('다음'), 1500);
    await tap(t, find.text('다음'), 1500);
    await tap(t, find.text('시작하기'), 1500);

    // 2. 로그인(개발용 익명)
    await until(t, find.text('카카오로 시작하기'));
    await wait(t, 1500);
    await tap(t, find.text('개발용: 로그인 없이 시작'));
    await until(t, find.text('나의 그룹'));

    // 3. 사용법 안내: 버튼을 하나씩 짚어준다
    await until(t, shown('먼저 하루 목표를 정해요'));
    await wait(t, 2200);
    while (find.text('다음').evaluate().isNotEmpty) {
      await tap(t, find.text('다음'), 2200);
    }
    await tap(t, find.text('시작하기'), 1500);

    // 4. 목표 없이 그룹 만들기를 누르면 막고 안내한다 → 안내 창에서 바로 하루 목표 정하기
    await tap(t, find.text('+ 만들기'), 2500);
    await tap(t, find.text('목표 정하기').last);
    await t.enterText(find.byType(EditableText).first, '8000');
    await wait(t, 800);
    await tap(t, find.text('저장'), 1800);
    await until(t, find.text('목표 8,000걸음 · 바꾸기'));

    // 5. 목표를 정하면 하던 일(그룹 만들기)로 바로 이어진다
    await until(t, find.text('그룹 만들기'));
    await wait(t, 800);
    await t.enterText(find.byType(EditableText).first, '녹화 테스트 산책방');
    await wait(t, 800);
    await tap(t, find.text('만들기'), 1800);
    // 시트의 이름 칸에도 같은 글자가 있으니, 시트가 닫히고 목록에만 남을 때까지 기다린다.
    await gone(t, find.byType(EditableText));
    await until(t, find.text('녹화 테스트 산책방'));
    await wait(t, 1200);

    // 6. 그룹 화면: 초대 코드 복사, 멤버 확인, 돌아가기
    await tap(t, find.text('녹화 테스트 산책방'), 1800);
    await tap(t, find.text('복사'), 1800);
    await t.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await wait(t, 1500);
    await t.pageBack();
    await wait(t, 1500);

    // 7. 알림 탭(이 휴대폰에서 예약하는 하루 4개)
    await tap(t, find.text('알림').last, 2500);
    await t.drag(find.byType(Scrollable).last, const Offset(0, -400));
    await wait(t, 1500);

    // 8. 설정 탭 → 계정 삭제(서버에 만든 테스트 데이터도 함께 지워진다)
    await tap(t, find.text('설정').last, 2500);
    await tap(t, find.text('계정 삭제'));
    await tap(t, find.text('지우기'), 2000);
    await until(t, find.text('카카오로 시작하기'));
    await wait(t, 2000);
  });
}
