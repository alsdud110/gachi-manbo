import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'mock.dart' show comma;

/// 하루 알림 한 개. 매일 같은 시각에 이 휴대폰이 직접 띄운다(서버 푸시 아님).
class DailyNote {
  const DailyNote(this.id, this.hour, this.minute, this.title, this.body);
  final int id;
  final int hour;
  final int minute;
  final String title;
  final String body;

  String get timeLabel {
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${hour < 12 ? '오전' : '오후'} $h:${minute.toString().padLeft(2, '0')}';
  }
}

/// 하루 알림 4개의 문구. 이 휴대폰에 있는 기록(내 목표·그룹 수)으로 만든다.
/// 알림은 매일 반복되므로, 날마다 바뀌는 걸음 수는 넣지 않는다(앱을 안 연 날 지난 숫자가 뜨지 않게).
List<DailyNote> dailyNotes({int? goal, int groupCount = 0}) {
  final goalText = goal == null ? null : '${comma(goal)}걸음';
  final withGroup = groupCount > 0 ? ' 그룹 멤버 걸음도 함께 보여요.' : '';
  return [
    DailyNote(1, 8, 0, '오늘도 같이 걸어요',
        goalText == null ? '하루 목표를 정하고 시작해요.' : '오늘 목표는 $goalText이에요.'),
    DailyNote(2, 18, 0, '저녁 걸음 확인',
        '${goalText == null ? '오늘 얼마나 걸었는지' : '목표 $goalText까지 얼마나 남았는지'} 확인해요.$withGroup'),
    DailyNote(3, 22, 0, '마감 2시간 전', '자정이 지나면 오늘 걸음으로 달성 여부가 정해져요. 조금만 더 걸어요.'),
    DailyNote(4, 0, 0, '오늘 기록 마감', '어제 걸음이 기록됐어요. 앱에서 결과를 확인해요.'),
  ];
}

/// 알림 예약. 실제 앱은 [LocalReminders], 테스트는 가짜를 쓴다.
abstract class Reminders {
  /// 알림 권한을 묻는다. 허용하면 true.
  Future<bool> requestPermission();

  /// 하루 알림을 모두 새로 예약한다(이전 예약은 지운다).
  Future<void> schedule(List<DailyNote> notes);
  Future<void> cancelAll();
}

class LocalReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      // 기기 시간대를 못 읽으면 한국 시간으로 둔다.
      debugPrint('timezone fallback: $e');
      tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) return await ios.requestPermissions(alert: true, sound: true) ?? false;
    return true;
  }

  @override
  Future<void> schedule(List<DailyNote> notes) async {
    await _init();
    await _plugin.cancelAll();
    const details = NotificationDetails(
      android: AndroidNotificationDetails('daily', '하루 알림', channelDescription: '아침 시작·저녁 현황·마감 전·자정 기록'),
      iOS: DarwinNotificationDetails(),
    );
    final now = tz.TZDateTime.now(tz.local);
    for (final n in notes) {
      var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, n.hour, n.minute);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      try {
        await _plugin.zonedSchedule(
          id: n.id,
          title: n.title,
          body: n.body,
          scheduledDate: at,
          notificationDetails: details,
          // 정확한 시각 권한(SCHEDULE_EXACT_ALARM) 없이 예약한다. 몇 분 늦게 올 수 있다.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        debugPrint('schedule ${n.id} failed: $e');
      }
    }
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }
}
