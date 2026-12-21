import 'package:flutter/material.dart';

/// 같이만보 디자인 토큰. 화면 코드에서 색·간격·글꼴을 직접 쓰지 말고 여기서만 가져온다.
///
/// 방향: 새벽 운동장. 먹색 바닥에 흰 트랙 선, 포인트는 형광 연두 하나.
/// 걸음 숫자만 크게 왼쪽에 붙이고, 카드 대신 가는 선으로 나눈다. 그림자 없음, 모서리 4~8.
abstract final class AppColors {
  static const ink = Color(0xFFF1F0EA); // 바닥 위 글자
  static const inkSoft = Color(0xFFB4B7B0);
  static const inkFaint = Color(0xFF8C918A); // 바닥 위 5.2:1
  static const paper = Color(0xFF0F1210);
  static const card = Color(0xFF181C19);
  static const line = Color(0xFF2B312C);
  static const rule = Color(0x29F1F0EA);
  static const scrim = Color(0xC7080A09); // 사용법 안내 때 화면을 덮는 어둠

  /// 포인트(형광 연두). 선·면·큰 글자에. 이 위에 올리는 글자는 [onAccent].
  static const accent = Color(0xFFB8F04A);
  static const onAccent = Color(0xFF10200A);
}

/// 로그인 버튼 전용 브랜드 색. 각 회사 로그인 버튼 가이드를 따르고, 다른 데 쓰지 않는다.
abstract final class BrandColors {
  static const kakao = Color(0xFFFEE500);
  static const onKakao = Color(0xD9000000);
  static const google = Color(0xFFFFFFFF);
  static const onGoogle = Color(0xFF1F1F1F);
  static const googleBorder = Color(0xFF747775);
  static const apple = Color(0xFF000000);
  static const onApple = Color(0xFFFFFFFF);
}

abstract final class AppSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0, xxxl = 48.0;
}

abstract final class AppRadius {
  static const sm = 4.0, md = 8.0;
}

abstract final class AppText {
  /// 문장용(한글). LINE Seed Sans KR — assets/fonts/LICENSE.txt (OFL).
  static const family = 'LINESeedKR';

  /// 숫자 전용(라틴). 한글이 들어간 글자에는 쓰지 않는다.
  static const numberFamily = 'Bricolage';

  // 크기 단계: 12 · 14 · 16 · 20 · 24 · 28 · 48 · 72 · 96
  static const display = TextStyle(fontFamily: numberFamily, fontSize: 96, fontWeight: FontWeight.w700, height: 0.95, letterSpacing: -4, color: AppColors.ink);
  static const numberL = TextStyle(fontFamily: numberFamily, fontSize: 48, fontWeight: FontWeight.w700, height: 1.0, letterSpacing: -2, color: AppColors.ink);
  static const number = TextStyle(fontFamily: numberFamily, fontSize: 20, fontWeight: FontWeight.w700, height: 1.2, color: AppColors.ink);
  static const title = TextStyle(fontFamily: family, fontSize: 28, fontWeight: FontWeight.w700, height: 1.3, letterSpacing: -0.8, color: AppColors.ink);
  static const headline = TextStyle(fontFamily: family, fontSize: 20, fontWeight: FontWeight.w700, height: 1.4, letterSpacing: -0.4, color: AppColors.ink);
  static const button = TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w700, height: 1.4, color: AppColors.onAccent);
  static const body = TextStyle(fontFamily: family, fontSize: 16, height: 1.6, color: AppColors.ink);
  static const label = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w700, height: 1.3, color: AppColors.inkSoft);
  static const caption = TextStyle(fontFamily: family, fontSize: 12, height: 1.4, color: AppColors.inkFaint);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorSchemeSeed: AppColors.accent,
    fontFamily: AppText.family,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.paper,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.accent : AppColors.inkFaint)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => AppText.caption.copyWith(color: s.contains(WidgetState.selected) ? AppColors.accent : AppColors.inkFaint)),
    ),
  );
}
