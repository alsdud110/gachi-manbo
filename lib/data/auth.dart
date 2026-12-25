import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:url_launcher/url_launcher.dart' show closeInAppWebView;

import '../config.dart';

/// 가입 때 소셜 계정 이름이 없으면 서버(handle_new_user 트리거)가 넣는 기본 이름.
const kDefaultNickname = '걷는 사람';

/// 로그인 수단. 이메일·비밀번호 가입은 두지 않는다.
enum SocialProvider {
  kakao('카카오'),
  google('구글'),
  apple('Apple');

  const SocialProvider(this.label);
  final String label;
}

class AuthUser {
  const AuthUser({required this.uid, required this.nickname, this.provider});
  final String uid;
  final String nickname;
  final SocialProvider? provider;
}

/// 계정 관리. 실제 앱은 [SupabaseAuthService], 테스트는 가짜를 쓴다.
abstract class AuthService extends ChangeNotifier {
  AuthUser? get current;
  bool get signedIn => current != null;

  /// 이 기기에서 보여줄 로그인 버튼 (Apple 은 iOS 에서만).
  List<SocialProvider> get providers;

  /// 성공하면 null, 실패하면 안내 문구. 취소는 '' (안내 없이 조용히 끝낸다).
  Future<String?> signIn(SocialProvider provider);

  /// 개발 빌드에서만: 소셜 로그인 없이 바로 시작 (서버의 익명 계정). 출시 빌드에서는 늘 false.
  bool get devSignInAvailable => false;
  Future<String?> signInDev() async => '개발 빌드에서만 쓸 수 있어요';

  /// 스토어 심사용: 이메일·비밀번호 계정(Supabase 에서 대표가 직접 만든 1개)으로 로그인.
  /// 로그인 화면의 '같이만보' 글자를 길게 누르면 나온다. 가입 화면은 두지 않는다.
  Future<String?> signInReview(String email, String password) async => '지원하지 않는 로그인이에요';

  Future<void> logout();

  /// 서버의 계정·기록을 지운다. 성공하면 null, 실패하면 안내 문구 (계정은 그대로 둔다).
  Future<String?> deleteAccount();
}

/// Supabase 로그인 (하루살이 구조를 따른다).
///
/// - 카카오: Supabase 웹 로그인. iOS 는 앱 안의 Safari 창으로, Android 는 기본 브라우저로 열고
///   [SupabaseConfig.redirectUrl] 로 돌아온다. 앱에 카카오 SDK 를 넣지 않는다.
/// - 구글·Apple: 휴대폰 기본 로그인 창 → ID 토큰을 Supabase 에 넘긴다.
///   (구글을 웹 로그인으로 하면 동의 화면에 Supabase 주소가 보여서 바꿨다. 2026-12-22)
class SupabaseAuthService extends AuthService {
  SupabaseAuthService() {
    _sub = _auth.onAuthStateChange.listen(
      (_) {
        _closeLoginSheet();
        if (!_holdNotify) notifyListeners();
      },
      onError: (Object e) {
        debugPrint('auth state error: $e');
        _closeLoginSheet();
      },
    );
  }

  /// Apple 로그인 중 이름을 프로필에 저장할 때까지 화면 전환(홈 → 프로필 읽기)을 미룬다.
  bool _holdNotify = false;

  static bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  late final StreamSubscription<AuthState> _sub;
  GoTrueClient get _auth => Supabase.instance.client.auth;

  /// 앱 안 Safari 창으로 로그인 화면을 열어 둔 동안만 true. 돌아와도 저절로 닫히지 않아 직접 닫는다.
  bool _loginSheetOpen = false;

  void _closeLoginSheet() {
    if (!_loginSheetOpen) return;
    _loginSheetOpen = false;
    unawaited(closeInAppWebView().catchError((Object _) {}));
  }

  @override
  AuthUser? get current {
    final u = _auth.currentUser;
    if (u == null) return null;
    final meta = u.userMetadata ?? const {};
    final nick = [
      'nickname',
      'name',
      'full_name',
      'user_name',
      'preferred_username',
    ].map((k) => meta[k]).whereType<String>().firstWhere((v) => v.trim().isNotEmpty, orElse: () => '');
    final provider = SocialProvider.values.where((p) => p.name == u.appMetadata['provider']).firstOrNull;
    return AuthUser(uid: u.id, nickname: nick, provider: provider);
  }

  @override
  List<SocialProvider> get providers => [SocialProvider.kakao, SocialProvider.google, if (_isIOS) SocialProvider.apple];

  @override
  Future<String?> signIn(SocialProvider provider) async {
    try {
      switch (provider) {
        case SocialProvider.kakao:
          final opened = await _auth.signInWithOAuth(
            OAuthProvider.kakao,
            redirectTo: SupabaseConfig.redirectUrl,
            // iOS: 기본 브라우저로 내보내면 App Store 심사(Guideline 4)에서 반려된다.
            authScreenLaunchMode: _isIOS ? LaunchMode.inAppBrowserView : LaunchMode.externalApplication,
          );
          _loginSheetOpen = opened && _isIOS;
          // 결과는 앱으로 돌아올 때 onAuthStateChange 로 들어온다.
          return opened ? null : '로그인 화면을 열지 못했어요. 다시 시도해 주세요';
        case SocialProvider.google:
          return await _google();
        case SocialProvider.apple:
          return await _apple();
      }
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return '';
      debugPrint('google sign-in failed: ${e.code}');
      return '구글 로그인에 실패했어요. 잠시 뒤 다시 시도해 주세요';
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return '';
      return 'Apple 로그인에 실패했어요. 잠시 뒤 다시 시도해 주세요';
    } on AuthException catch (e) {
      debugPrint('sign-in failed: ${e.message}');
      return '로그인에 실패했어요. 잠시 뒤 다시 시도해 주세요';
    } catch (e) {
      debugPrint('sign-in failed: $e');
      return '인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  /// kDebugMode 는 컴파일 상수라 출시 빌드에서는 이 길이 빠진다.
  /// Supabase → Authentication → Sign In / Providers → "Allow anonymous sign-ins" 를 켜야 동작한다.
  @override
  bool get devSignInAvailable => kDebugMode;

  @override
  Future<String?> signInDev() async {
    if (!kDebugMode) return '개발 빌드에서만 쓸 수 있어요';
    try {
      await _auth.signInAnonymously();
      return null;
    } on AuthException catch (e) {
      debugPrint('dev sign-in failed: ${e.message}');
      return '익명 로그인이 꺼져 있어요. Supabase 에서 Allow anonymous sign-ins 를 켜 주세요';
    } catch (e) {
      debugPrint('dev sign-in failed: $e');
      return '인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  // shortcut: google_sign_in 은 initialize 를 앱 실행당 한 번만 허용해서 nonce 도 실행당 하나다.
  // 같은 실행 안에서 다시 로그인하면 같은 nonce 를 쓴다(토큰 자체는 매번 새로 받는다).
  static final String _googleNonce = _nonce();
  static Future<void>? _googleInit;

  Future<String?> _google() async {
    await (_googleInit ??= GoogleSignIn.instance.initialize(
      clientId: _isIOS ? GoogleConfig.iosClientId : null,
      serverClientId: GoogleConfig.serverClientId,
      nonce: sha256.convert(utf8.encode(_googleNonce)).toString(),
    ));
    final account = await GoogleSignIn.instance.authenticate();
    final token = account.authentication.idToken;
    if (token == null) return '구글 로그인에 실패했어요. 다시 시도해 주세요';
    await _auth.signInWithIdToken(provider: OAuthProvider.google, idToken: token, nonce: _googleNonce);
    return null;
  }

  /// 다음 로그인 때 구글 계정을 다시 고를 수 있게 휴대폰의 구글 로그인 상태도 지운다.
  Future<void> _googleSignOut() async {
    if (_googleInit == null) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('google sign-out failed: $e');
    }
  }

  @override
  Future<String?> signInReview(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) return '이메일과 비밀번호를 넣어 주세요';
    try {
      await _auth.signInWithPassword(email: email.trim(), password: password);
      return null;
    } on AuthException catch (e) {
      debugPrint('review sign-in failed: ${e.statusCode}');
      return '이메일이나 비밀번호가 맞지 않아요. 다시 확인해 주세요';
    } catch (e) {
      debugPrint('review sign-in failed: $e');
      return '인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  Future<String?> _apple() async {
    final raw = _nonce();
    final cred = await SignInWithApple.getAppleIDCredential(
      scopes: [AppleIDAuthorizationScopes.fullName],
      nonce: sha256.convert(utf8.encode(raw)).toString(),
    );
    final token = cred.identityToken;
    if (token == null) return 'Apple 로그인에 실패했어요. 다시 시도해 주세요';
    // Apple 은 이름을 그 Apple ID 의 첫 로그인 때 한 번만 준다(토큰에는 없다).
    // 가입 트리거가 프로필을 기본 이름으로 먼저 만들어 두므로, 받은 이름을 프로필에도 넣는다.
    final name = [cred.familyName, cred.givenName].whereType<String>().join().trim();
    _holdNotify = true;
    try {
      await _auth.signInWithIdToken(provider: OAuthProvider.apple, idToken: token, nonce: raw);
      if (name.isNotEmpty) await _saveAppleName(name.length > 20 ? name.substring(0, 20) : name);
    } finally {
      _holdNotify = false;
      notifyListeners();
    }
    return null;
  }

  /// 메타데이터와 프로필(그룹에 보이는 이름)에 저장. 사용자가 이미 바꾼 이름은 덮지 않는다.
  Future<void> _saveAppleName(String name) async {
    final uid = _auth.currentUser?.id;
    if (uid == null) return;
    try {
      await _auth.updateUser(UserAttributes(data: {'nickname': name}));
      await Supabase.instance.client
          .from('profiles')
          .update({'nickname': name})
          .eq('id', uid)
          .eq('nickname', kDefaultNickname);
    } catch (e) {
      debugPrint('apple name save failed: $e'); // 로그인은 이미 됐으니 기본 이름으로 계속 쓴다
    }
  }

  static String _nonce() {
    final r = Random.secure();
    return base64UrlEncode(List.generate(32, (_) => r.nextInt(256)));
  }

  @override
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('sign-out failed: $e');
    }
    await _googleSignOut();
    notifyListeners();
  }

  @override
  Future<String?> deleteAccount() async {
    if (current == null) return '로그인이 필요해요';
    try {
      await Supabase.instance.client.rpc<void>('delete_account');
    } catch (e) {
      debugPrint('delete failed: $e');
      return '지우지 못했어요. 계정은 그대로 있어요. 인터넷 연결을 확인하고 다시 시도해 주세요';
    }
    // 서버에서 계정이 지워졌으니 이 기기의 세션만 정리한다.
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    await _googleSignOut();
    notifyListeners();
    return null;
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

class AuthScope extends InheritedNotifier<AuthService> {
  const AuthScope({super.key, required AuthService auth, required super.child}) : super(notifier: auth);

  static AuthService of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AuthScope>()!.notifier!;
}
