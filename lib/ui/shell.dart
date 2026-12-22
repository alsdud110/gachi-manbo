import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'banner_slot.dart';
import 'home_page.dart';
import '../data/store.dart';
import 'notifications_page.dart';
import 'settings_page.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 로그인 직후: 이전 계정의 그룹을 지우고, 걸음 확인(권한 창은 띄우지 않는다) → 걸음 올리기 → 그룹 받기.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      StoreScope.of(context)
        ..clearGroups()
        ..refreshAll();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 앱으로 돌아올 때마다 걸음을 다시 읽어 올리고 그룹 현황을 받는다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) StoreScope.of(context).refreshAll();
  }

  static const _titles = ['같이만보', '알림', '설정'];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomePage(),
      const NotificationsPage(),
      const SettingsPage(),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index], style: AppText.headline)),
      body: SafeArea(top: false, child: pages[_index]),
      // 하단 탭바 바로 위에 배너(광고가 없으면 자리도 없다).
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BannerSlot(),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: '홈'),
              NavigationDestination(icon: Icon(Icons.notifications_none), label: '알림'),
              NavigationDestination(icon: Icon(Icons.settings_outlined), label: '설정'),
            ],
          ),
        ],
      ),
    );
  }
}
