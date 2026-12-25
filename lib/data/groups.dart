import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Member {
  const Member(this.name, this.steps, {this.userId = '', this.isMe = false});
  final String name;
  final int steps;
  final String userId;
  final bool isMe;
}

class Group {
  const Group({
    this.id = '',
    required this.name,
    required this.goal,
    required this.members,
    this.inviteCode = '',
    this.isOwner = false,
    this.yesterday = const {},
  });

  final String id;
  final String name;
  final int goal;
  final List<Member> members;
  final String inviteCode;
  final bool isOwner;

  /// 어제(한국 날짜) 자정 기록: 멤버 userId → 달성 여부. 기록이 없으면 비어 있다.
  final Map<String, bool> yesterday;

  int get doneCount => members.where((m) => m.steps >= goal).length;
  int get failCount => members.length - doneCount;
}

/// 한국 날짜 기준 오늘. 서버의 kst_today() 와 같은 날을 쓴다(걸음은 오늘·어제만 올릴 수 있다).
DateTime kstToday([DateTime? now]) {
  final t = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 9));
  return DateTime.utc(t.year, t.month, t.day);
}

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// 그룹·걸음 서버. 실제 앱은 [SupabaseGroupRepo], 테스트는 가짜를 쓴다.
/// 쓰기 함수는 성공하면 null, 실패하면 사용자에게 보여줄 문장을 돌려준다.
abstract class GroupRepo {
  /// 내가 속한 그룹과 멤버의 오늘 걸음.
  Future<List<Group>> fetchGroups();
  Future<String?> createGroup(String name, int goal);
  Future<String?> joinGroup(String code);

  /// 주인만: 그룹 이름·목표 걸음 바꾸기. 성공하면 null.
  Future<String?> updateGroup(Group group, String name, int goal);

  /// 오늘 내 걸음을 올린다. 실패해도 앱은 계속 쓸 수 있으니 오류를 던지지 않는다.
  Future<void> uploadSteps(int steps);

  /// 그룹 나가기. 주인이면 그룹을 지운다(멤버 모두 나가짐).
  Future<String?> leaveGroup(Group group);

  /// 내 프로필: 그룹 멤버에게 보이는 이름, 개인 하루 목표(정하기 전엔 null).
  Future<({String? nickname, int? goal})> fetchProfile();
  Future<String?> updateNickname(String nickname);
  Future<String?> updateGoal(int goal);
}

class SupabaseGroupRepo implements GroupRepo {
  SupabaseClient get _db => Supabase.instance.client;
  String? get _uid => _db.auth.currentUser?.id;

  @override
  Future<List<Group>> fetchGroups() async {
    final me = _uid;
    if (me == null) return const [];
    // RLS 가 내가 속한 그룹·같은 그룹 사람만 돌려준다.
    final rows = await _db
        .from('groups')
        .select('id, name, goal_steps, invite_code, owner_id, group_members(user_id, profiles(nickname))')
        .order('created_at');
    final steps = await _db.from('daily_steps').select('user_id, steps').eq('day', _day(kstToday()));
    final byUser = {for (final r in steps) r['user_id'] as String: r['steps'] as int};
    final results = await _db
        .from('settlements')
        .select('group_id, user_id, met')
        .eq('day', _day(kstToday().subtract(const Duration(days: 1))));
    final yesterday = <String, Map<String, bool>>{};
    for (final r in results) {
      (yesterday[r['group_id'] as String] ??= {})[r['user_id'] as String] = r['met'] as bool;
    }
    return [
      for (final g in rows)
        Group(
          id: g['id'] as String,
          name: g['name'] as String,
          goal: g['goal_steps'] as int,
          inviteCode: g['invite_code'] as String,
          isOwner: g['owner_id'] == me,
          yesterday: yesterday[g['id']] ?? const {},
          members: [
            for (final m in (g['group_members'] as List))
              Member(
                (m['profiles']?['nickname'] as String?) ?? '걷는 사람',
                byUser[m['user_id']] ?? 0,
                userId: m['user_id'] as String,
                isMe: m['user_id'] == me,
              ),
          ],
        ),
    ];
  }

  @override
  Future<String?> createGroup(String name, int goal) async {
    try {
      await _db.from('groups').insert({'name': name.trim(), 'goal_steps': goal});
      return null;
    } catch (e) {
      debugPrint('create group failed: $e');
      return '그룹을 만들지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  @override
  Future<String?> updateGroup(Group group, String name, int goal) async {
    try {
      await _db.from('groups').update({'name': name.trim(), 'goal_steps': goal}).eq('id', group.id);
      return null;
    } catch (e) {
      debugPrint('update group failed: $e');
      return '그룹을 바꾸지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  @override
  Future<String?> joinGroup(String code) async {
    try {
      await _db.rpc<dynamic>('join_group', params: {'code': code});
      return null;
    } on PostgrestException catch (e) {
      debugPrint('join group failed: ${e.code} ${e.message}');
      return switch (e.code) {
        'P0002' => '초대 코드를 찾지 못했어요. 코드를 다시 확인해 주세요',
        '23514' => '그룹 인원이 가득 찼어요(최대 50명). 그룹 주인에게 알려 주세요',
        _ => '그룹에 들어가지 못했어요. 잠시 뒤 다시 시도해 주세요',
      };
    } catch (e) {
      debugPrint('join group failed: $e');
      return '인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  @override
  Future<void> uploadSteps(int steps) async {
    final me = _uid;
    if (me == null) return;
    try {
      await _db.from('daily_steps').upsert(
        {'user_id': me, 'day': _day(kstToday()), 'steps': steps.clamp(0, 200000)},
        onConflict: 'user_id,day',
      );
    } catch (e) {
      debugPrint('upload steps failed: $e');
    }
  }

  @override
  Future<String?> leaveGroup(Group group) async {
    final me = _uid;
    if (me == null) return '로그인이 필요해요';
    try {
      if (group.isOwner) {
        await _db.from('groups').delete().eq('id', group.id);
      } else {
        await _db.from('group_members').delete().eq('group_id', group.id).eq('user_id', me);
      }
      return null;
    } catch (e) {
      debugPrint('leave group failed: $e');
      return '그룹에서 나가지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  @override
  Future<({String? nickname, int? goal})> fetchProfile() async {
    final me = _uid;
    if (me == null) return (nickname: null, goal: null);
    try {
      final row = await _db.from('profiles').select('nickname, goal_steps').eq('id', me).maybeSingle();
      return (nickname: row?['nickname'] as String?, goal: row?['goal_steps'] as int?);
    } catch (e) {
      debugPrint('fetch profile failed: $e');
      return (nickname: null, goal: null);
    }
  }

  @override
  Future<String?> updateGoal(int goal) async {
    final me = _uid;
    if (me == null) return '로그인이 필요해요';
    try {
      await _db.from('profiles').update({'goal_steps': goal}).eq('id', me);
      return null;
    } catch (e) {
      debugPrint('update goal failed: $e');
      return '목표를 저장하지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }

  @override
  Future<String?> updateNickname(String nickname) async {
    final me = _uid;
    if (me == null) return '로그인이 필요해요';
    try {
      await _db.from('profiles').update({'nickname': nickname}).eq('id', me);
      return null;
    } catch (e) {
      debugPrint('update nickname failed: $e');
      return '이름을 바꾸지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';
    }
  }
}
