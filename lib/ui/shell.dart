import 'dart:async';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import '../data/home_widgets.dart';

import '../theme/tokens.dart';
import 'banner_slot.dart';
import 'group_page.dart';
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
  late Store _store;
  StreamSubscription<String>? _widgetTaps;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 홈 화면 위젯을 누르면 그 그룹 화면을 연다(앱이 꺼져 있었으면 첫 실행 값도 온다).
    try {
      _widgetTaps = HomeWidget.launches(HomeWidgets.groupIdOf).listen(_openGroup, onError: (_) {});
    } catch (_) {} // 테스트에는 플러그인이 없다
    // 로그인 직후: 이전 계정의 그룹을 지우고, 걸음 확인(권한 창은 띄우지 않는다) → 걸음 올리기 → 그룹 받기.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      StoreScope.of(context)
        ..clearGroups()
        ..refreshAll();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = StoreScope.of(context);
  }

  Future<void> _openGroup(String id) async {
    if (!_store.groups.any((g) => g.id == id)) await _store.refreshGroups();
    final g = _store.groups.where((g) => g.id == id).firstOrNull;
    if (g == null || !mounted) return;
    final nav = Navigator.of(context)..popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute(builder: (_) => GroupPage(group: g)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetTaps?.cancel();
    _store.syncWidgets(signedIn: false); // 로그아웃·계정 삭제: 위젯에 이전 계정 그룹을 남기지 않는다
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
