import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/auth.dart';

import 'data/store.dart';
import 'theme/tokens.dart';
import 'ui/login_page.dart';
import 'ui/onboarding.dart';
import 'ui/shell.dart';
import 'ui/splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await Supabase.initialize(url: SupabaseConfig.url, publishableKey: SupabaseConfig.publishableKey);
  runApp(GachiManboApp(store: Store(prefs), auth: SupabaseAuthService()));
}

class GachiManboApp extends StatelessWidget {
  const GachiManboApp({super.key, required this.store, required this.auth});
  final Store store;
  final AuthService auth;

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      auth: auth,
      child: StoreScope(
        store: store,
        child: MaterialApp(
          title: '같이만보',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          // 아이패드·가로 화면에서 늘어지지 않게 휴대폰 폭으로 가운데에 둔다.
          builder: (context, child) => ColoredBox(
            color: AppColors.paper,
            child: Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: child),
            ),
          ),
          // 켜질 때 두 발이 쿵·쿵 디딘 뒤 앱으로 넘어간다(시스템 실행 화면은 먹색만).
          home: const FootstepSplash(child: _Gate()),
        ),
      ),
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    if (!StoreScope.of(context).onboarded) return const OnboardingScreen();
    return AuthScope.of(context).signedIn ? const Shell() : const LoginPage();
  }
}
