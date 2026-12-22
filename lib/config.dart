import 'package:flutter/foundation.dart';

/// 서버 연결 정보.
///
/// 둘 다 앱에 들어가는 **공개용** 값이다 (데이터는 서버의 RLS 규칙이 지킨다).
/// secret / service_role 키는 절대 여기에 넣지 않는다.
class SupabaseConfig {
  static const url = 'https://qszvzlijbyrovyfpookm.supabase.co';
  static const publishableKey = 'sb_publishable_R61R5VdcHT3e7rbjm_kEeA_hy1_bw-t';

  /// 소셜 로그인 후 앱으로 돌아오는 주소. Supabase → Authentication → URL Configuration → Redirect URLs 에 등록한다.
  /// iOS Info.plist CFBundleURLSchemes, AndroidManifest intent-filter 와 같아야 한다.
  static const redirectUrl = 'com.gachimanbo.app://login-callback';
}

/// 앱 기본 Google 로그인 (Google Cloud 프로젝트 gachi-manbo). 클라이언트 ID 는 공개값이다.
/// Android 는 패키지명 + 서명 SHA-1 로 등록한 Android 클라이언트(업로드 키·디버그 키·Play 앱 서명 키)로 확인된다.
class GoogleConfig {
  /// 웹 클라이언트 — ID 토큰을 받을 서버(Supabase) 쪽. Supabase Google Client IDs 첫 번째 값.
  static const serverClientId = '895406136747-recl7v8fcv6qvg4s3oul2fjq5vgvnu1j.apps.googleusercontent.com';

  /// iOS 클라이언트. Info.plist 의 GIDClientID, 역순 URL 스킴과 같아야 한다.
  static const iosClientId = '895406136747-ut4vf4tm7cj2qv78hbref8kdskegbsbd.apps.googleusercontent.com';
}

/// 앱 밖의 안내 페이지.
class AppLinks {
  /// 개인정보 처리방침 (docs/privacy/index.html 을 GitHub Pages 로 공개한 주소).
  /// 스토어 등록 정보에도 같은 주소를 넣는다. 계정 삭제 안내는 이 주소 뒤에 #delete.
  static const privacy = 'https://alsdud110.github.io/gachi-manbo/privacy/';
}

/// AdMob 광고 정보. 공개돼도 되는 값이다.
///
/// 넣을 곳이 두 군데다(하루살이와 같다).
/// - **광고 단위 ID** (가운데가 `/`): 아래 [bannerAndroid]·[bannerIos]
/// - **앱 ID** (가운데가 `~`): android/app/src/main/AndroidManifest.xml 의 APPLICATION_ID,
///   ios/Runner/Info.plist 의 GADApplicationIdentifier
///
/// AdMob 앱: 같이만보 Android ~1853024058 · iOS ~1322541017 (2026-12-22 등록, 스토어 연결 전).
class AdConfig {
  /// AdMob 에서 만든 '배너' 광고 단위 ID. 비워 두면 출시 빌드에서는 배너 자리가 생기지 않는다.
  static const bannerAndroid = 'ca-app-pub-7446781962805745/8987765273';
  static const bannerIos = 'ca-app-pub-7446781962805745/3471714716';

  // Google 이 공개한 테스트용 적응형 배너. 디버그 빌드는 늘 이것을 쓴다
  // (개발 중에 진짜 광고를 누르면 계정이 정지될 수 있다).
  static const _testAndroid = 'ca-app-pub-3940256099942544/9214589741';
  static const _testIos = 'ca-app-pub-3940256099942544/2435281174';

  /// 지금 빌드·기기에서 쓸 배너 단위. 광고를 쓸 수 없으면 null.
  static String? get bannerUnitId {
    if (kIsWeb) return null;
    final (real, test) = switch (defaultTargetPlatform) {
      TargetPlatform.android => (bannerAndroid, _testAndroid),
      TargetPlatform.iOS => (bannerIos, _testIos),
      _ => ('', ''),
    };
    final id = kDebugMode ? test : real;
    return id.isEmpty ? null : id;
  }
}
