import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import 'groups.dart';

/// 홈 화면 그룹 위젯(iOS GroupWidget, 안드로이드 GroupWidgetProvider)에 넘기는 값.
/// 위젯은 서버에 묻지 않고, 앱이 마지막으로 연 때 저장한 이 값을 그린다.
class HomeWidgets {
  static const appGroup = 'group.com.gachimanbo.app';
  static const key = 'gachi';

  /// 위젯을 누르면 열리는 주소. `homeWidget` 이 있어야 home_widget 이 위젯 클릭으로 알아본다.
  static String? groupIdOf(Uri uri) => uri.host == 'group' ? uri.queryParameters['id'] : null;

  Future<void> save({required bool signedIn, required int steps, required bool linked, List<Group> groups = const []}) async {
    final data = {
      'signedIn': signedIn,
      'day': _day(kstToday()),
      'updated': DateTime.now().millisecondsSinceEpoch,
      'steps': steps,
      'linked': linked,
      'groups': [
        for (final g in groups) {'id': g.id, 'name': g.name, 'goal': g.goal, 'done': g.doneCount, 'total': g.members.length},
      ],
    };
    try {
      await HomeWidget.setAppGroupId(appGroup);
      await HomeWidget.saveWidgetData<String>(key, jsonEncode(data));
      await HomeWidget.updateWidget(iOSName: 'GroupWidget', androidName: 'GroupWidgetProvider');
    } catch (e) {
      debugPrint('home widget save failed: $e'); // 테스트·웹에서는 플러그인이 없다
    }
  }

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
