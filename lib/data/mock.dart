// 목업용 더미 데이터. 실제 서비스에서는 서버(Firestore 등)에서 받아온다.

class Member {
  const Member(this.name, this.steps);
  final String name;
  final int steps;
}

class Group {
  const Group({
    required this.name,
    required this.goal,
    required this.penalty,
    required this.members,
  });

  final String name;
  final int goal;
  final int penalty;
  final List<Member> members;

  int get doneCount => members.where((m) => m.steps >= goal).length;
  int get failCount => members.length - doneCount;
  int get expectedPenalty => failCount * penalty;
}

const int myGoal = 10000;
const int mySteps = 8240;

const groups = <Group>[
  Group(
    name: '우리 가족 만보방',
    goal: 10000,
    penalty: 2000,
    members: [
      Member('아빠', 10420),
      Member('엄마', 10110),
      Member('민영', 8240),
      Member('동생', 10050),
      Member('할머니', 5300),
    ],
  ),
  Group(
    name: '동네 걷기 모임',
    goal: 8000,
    penalty: 1000,
    members: [
      Member('민영', 8240),
      Member('가', 9100),
      Member('나', 8800),
      Member('다', 8010),
      Member('라', 8300),
      Member('마', 4200),
      Member('바', 6100),
      Member('사', 3900),
    ],
  ),
  Group(
    name: '직장인 건강 챌린지',
    goal: 12000,
    penalty: 3000,
    members: [
      Member('민영', 8240),
      Member('A', 12500),
      Member('B', 12300),
      Member('C', 12010),
      Member('D', 12200),
      Member('E', 7000),
      Member('F', 6500),
      Member('G', 5000),
      Member('H', 4000),
      Member('I', 3000),
      Member('J', 2000),
      Member('K', 9000),
    ],
  ),
];

/// 정산 화면용 예시. 실제 돈은 오가지 않고 화면에만 보여준다.
class Owe {
  const Owe(this.name, this.amount, this.paid);
  final String name;
  final int amount;
  final bool paid;
}

class SettleGroup {
  const SettleGroup(this.name, this.owes);
  final String name;
  final List<Owe> owes;

  int get total => owes.fold(0, (s, o) => s + o.amount);
  int get unpaid => owes.where((o) => !o.paid).fold(0, (s, o) => s + o.amount);
}

const settleMonth = '12월';

const settlements = <SettleGroup>[
  SettleGroup('우리 가족 만보방', [
    Owe('할머니', 6000, true),
    Owe('민영', 4000, false),
    Owe('동생', 2000, true),
  ]),
  SettleGroup('동네 걷기 모임', [
    Owe('마', 3000, false),
    Owe('사', 4000, true),
    Owe('바', 2000, false),
  ]),
  SettleGroup('직장인 건강 챌린지', [
    Owe('J', 9000, true),
    Owe('I', 6000, false),
  ]),
];

class PushItem {
  const PushItem(this.time, this.title, this.body);
  final String time;
  final String title;
  final String body;
}

// 알림 4종 시나리오 (시작 → 중간 현황 → 마감 임박 → 결과)
const pushes = <PushItem>[
  PushItem('오전 8:00', '오늘도 만보 도전!', '우리 가족 만보방의 새로운 미션이 시작됐어요.'),
  PushItem('오후 6:00', '아빠가 오늘의 미션을 달성했어요!', '현재 5명 중 2명이 성공했습니다.'),
  PushItem('오후 10:00', '미션 종료까지 2시간!', '민영님, 1,760걸음만 더 걸으면 성공이에요.'),
  PushItem('오전 12:00', '오늘의 만보 미션 결과',
      '성공 3명 · 실패 2명 (잠정)\n예상 벌금 4,000원\n걸음 수 동기화 후 최종 확정됩니다.'),
];

String won(int v) => '${_comma(v)}원';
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
