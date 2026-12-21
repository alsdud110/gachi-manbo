import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'home_page.dart';
import 'line_break.dart';
import '../data/store.dart';
import 'notifications_page.dart';
import 'settlement_page.dart';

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
    // 첫 프레임 뒤에 걸음 상태를 확인한다(권한 창은 띄우지 않는다).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) StoreScope.of(context).refreshSteps();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 앱으로 돌아올 때마다 걸음을 다시 읽는다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) StoreScope.of(context).refreshSteps();
  }

  static const _titles = ['같이만보', '그룹', '알림', '정산', '설정'];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomePage(),
      const _Soon('그룹 목록은 홈에서 볼 수 있어요.'),
      const NotificationsPage(),
      const SettlementPage(),
      const _Soon('알림 시간과 걸음 연동을 여기서 바꿔요.'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index], style: AppText.headline),
        actions: [
          IconButton(
            tooltip: '알림',
            onPressed: () => setState(() => _index = 2),
            icon: const Icon(Icons.notifications_none, color: AppColors.ink),
          ),
        ],
      ),
      body: SafeArea(top: false, child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: '홈'),
          NavigationDestination(icon: Icon(Icons.group_outlined), label: '그룹'),
          NavigationDestination(icon: Icon(Icons.notifications_none), label: '알림'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: '정산'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: '설정'),
        ],
      ),
    );
  }
}

class _Soon extends StatelessWidget {
  const _Soon(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Align(
          alignment: Alignment.topLeft,
          child: FlowText(text, style: AppText.body.copyWith(color: AppColors.inkSoft)),
        ),
      );
}
