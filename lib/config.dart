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

/// 앱 밖의 안내 페이지.
class AppLinks {
  /// 개인정보 처리방침 (docs/privacy/index.html 을 GitHub Pages 로 공개한 주소).
  /// 스토어 등록 정보에도 같은 주소를 넣는다. 계정 삭제 안내는 이 주소 뒤에 #delete.
  static const privacy = 'https://alsdud110.github.io/gachi-manbo/privacy/';
}
