// 숫자 표기. 그룹·멤버·걸음은 서버(groups.dart), 알림 문구는 reminders.dart.

String comma(int v) => _comma(v);

String _comma(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}
