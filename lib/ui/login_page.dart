import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/auth.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'line_break.dart';
import 'motion.dart';

/// 온보딩 다음 화면. 로그인해야 그룹을 만들고 같이 걸을 수 있다.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  /// 진행 중인 버튼. 개발용 버튼은 null 대신 [_devBusy].
  SocialProvider? _busy;
  bool _devBusy = false;
  bool get _idle => _busy == null && !_devBusy;

  Future<void> _done(String? err) async {
    if (!mounted) return;
    setState(() {
      _busy = null;
      _devBusy = false;
    });
    if (err != null && err.isNotEmpty) showAppSnack(context, err);
  }

  Future<void> _go(SocialProvider p) async {
    setState(() => _busy = p);
    await _done(await AuthScope.of(context).signIn(p));
  }

  Future<void> _dev() async {
    setState(() => _devBusy = true);
    await _done(await AuthScope.of(context).signInDev());
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              // 길게 누르면 스토어 심사용 이메일 로그인(일반 사용자에게는 보이지 않는 입구).
              GestureDetector(
                onLongPress: _idle ? () => showAppSheet<void>(context, (_) => _ReviewLogin(auth: auth)) : null,
                child: Text('같이만보', style: AppText.label.copyWith(color: AppColors.accent)),
              ),
              const SizedBox(height: AppSpace.sm),
              const BrokenText(['로그인하고', '같이 걸어요'], style: AppText.title),
              const SizedBox(height: AppSpace.md),
              FlowText('그룹을 만들고 멤버의 걸음을 보려면 계정이 필요해요.', style: AppText.body.copyWith(color: AppColors.inkSoft)),
              const Spacer(),
              for (final p in auth.providers) ...[
                _SocialButton(p, busy: _busy == p, enabled: _idle, onTap: () => _go(p)),
                const SizedBox(height: AppSpace.sm),
              ],
              if (auth.devSignInAvailable)
                _devBusy
                    ? const SizedBox(height: 48, child: Center(child: LinearSpinner(size: 18)))
                    : QuietButton('개발용: 로그인 없이 시작', onPressed: _idle ? _dev : () {}),
              const SizedBox(height: AppSpace.xs),
              Text('가입 절차 없이 쓰던 계정으로 바로 시작해요', style: AppText.caption, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

/// 스토어 심사용 이메일 로그인 시트. 계정은 Supabase 에서 미리 만든 것만 쓴다(여기서 가입하지 않는다).
class _ReviewLogin extends StatefulWidget {
  const _ReviewLogin({required this.auth});
  final AuthService auth;

  @override
  State<_ReviewLogin> createState() => _ReviewLoginState();
}

class _ReviewLoginState extends State<_ReviewLogin> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await widget.auth.signInReview(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      showAppSnack(context, error);
      return;
    }
    Navigator.of(context).pop();
  }

  InputDecoration _deco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: AppText.body.copyWith(color: AppColors.inkFaint),
    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.line, width: 1.5)),
    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.accent, width: 1.5)),
  );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpace.xl,
        AppSpace.lg,
        AppSpace.xl,
        AppSpace.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('심사용 로그인', style: AppText.headline),
          const SizedBox(height: AppSpace.lg),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            style: AppText.body,
            cursorColor: AppColors.accent,
            decoration: _deco('이메일'),
          ),
          const SizedBox(height: AppSpace.md),
          TextField(
            controller: _password,
            obscureText: true,
            autocorrect: false,
            style: AppText.body,
            cursorColor: AppColors.accent,
            decoration: _deco('비밀번호'),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpace.xl),
          _busy
              ? const SizedBox(
                  height: 52,
                  child: Center(child: LinearSpinner(color: AppColors.accent)),
                )
              : AccentButton('로그인', onPressed: _submit),
        ],
      ),
    );
  }
}

/// 공식 로고 (각 회사 로그인 버튼 가이드의 심볼).
const _kakaoSymbol =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 18 18"><path fill="#000000" d="M9 .6C4.03.6 0 3.713 0 7.552c0 2.388 1.558 4.493 3.932 5.745l-.999 3.648c-.088.322.28.579.563.392l4.377-2.889c.37.036.745.057 1.127.057 4.97 0 9-3.113 9-6.953C18 3.713 13.97.6 9 .6"/></svg>';
const _googleG =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
    '<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>'
    '<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>'
    '<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>'
    '<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>'
    '</svg>';

/// 카카오 · Google · Apple 로그인 버튼 (하루살이와 같은 모양).
/// 색과 문구는 각 회사 가이드를 따르고, 로고는 왼쪽 · 문구는 가운데.
class _SocialButton extends StatelessWidget {
  const _SocialButton(this.provider, {required this.busy, required this.enabled, required this.onTap});
  final SocialProvider provider;
  final bool busy, enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border, logo, label) = switch (provider) {
      SocialProvider.kakao => (
        BrandColors.kakao,
        BrandColors.onKakao,
        null,
        SvgPicture.string(_kakaoSymbol, width: 20, height: 20),
        '카카오로 시작하기',
      ),
      SocialProvider.google => (
        BrandColors.google,
        BrandColors.onGoogle,
        BrandColors.googleBorder,
        SvgPicture.string(_googleG, width: 20, height: 20),
        'Google로 시작하기',
      ),
      SocialProvider.apple => (
        BrandColors.apple,
        BrandColors.onApple,
        null,
        const Icon(Icons.apple, size: 24, color: BrandColors.onApple),
        'Apple로 계속하기',
      ),
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: Motion.popup,
        opacity: enabled || busy ? 1 : 0.5,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: border == null ? BorderSide.none : BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: SizedBox(
              height: 52,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: AppSpace.lg,
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: Center(child: busy ? LinearSpinner(size: 18, color: fg) : logo),
                    ),
                  ),
                  Text(label, style: AppText.button.copyWith(color: fg)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
