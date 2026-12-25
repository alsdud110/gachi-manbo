import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/groups.dart';
import '../data/mock.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'create_group_sheet.dart';
import 'line_break.dart';
import 'motion.dart';

class GroupPage extends StatelessWidget {
  const GroupPage({super.key, required this.group});
  final Group group;

  @override
  Widget build(BuildContext context) {
    // 당겨서 새로고침하면 Store 의 최신 그룹으로 다시 그린다(나갔거나 지워졌으면 받은 값 그대로).
    final store = StoreScope.of(context);
    final g = store.groups.where((x) => x.id == group.id).firstOrNull ?? group;
    final sorted = [...g.members]..sort((a, b) => b.steps - a.steps);
    return Scaffold(
      appBar: AppBar(
        title: Text(g.name, style: AppText.headline, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (g.isOwner)
            TextButton(
              onPressed: () async {
                if (await showEditGroupSheet(context, g) == true && context.mounted) showAppSnack(context, '그룹을 바꿨어요');
              },
              child: Text('편집', style: AppText.body.copyWith(color: AppColors.accent)),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.card,
        onRefresh: store.refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xl),
          children: [
            Text('오늘의 미션', style: AppText.label),
            const SizedBox(height: AppSpace.xs),
            FlowText('하루 ${comma(g.goal)}보 걷기', style: AppText.title),
            const SizedBox(height: AppSpace.lg),
            _TodaySummary(done: g.doneCount, total: g.members.length),
            const SizedBox(height: AppSpace.xl),
            if (g.inviteCode.isNotEmpty) ...[_InviteCode(code: g.inviteCode), const SizedBox(height: AppSpace.xl)],
            if (g.yesterday.isNotEmpty) ...[_Yesterday(results: g.yesterday), const SizedBox(height: AppSpace.xl)],
            Text('멤버 ${g.members.length}명', style: AppText.headline),
            const Hairline(),
            for (final m in sorted) ...[
              _MemberRow(member: m, goal: g.goal, yesterday: g.yesterday[m.userId]),
              const Hairline(),
            ],
            const SizedBox(height: AppSpace.xl),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(g.isOwner ? '그룹 삭제' : '그룹 나가기', onPressed: () => _leave(context)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 초대 코드: 이 코드를 받은 사람이 '코드로 들어가기'에 넣으면 그룹에 들어온다.
extension on GroupPage {
  Future<void> _leave(BuildContext context) async {
    final store = StoreScope.of(context);
    final owner = group.isOwner;
    final ok = await showAppPopup<bool>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BrokenText([owner ? '그룹을 지울까요' : '그룹에서 나갈까요'], style: AppText.headline),
            const SizedBox(height: AppSpace.sm),
            FlowText(
              owner ? '멤버 모두 이 그룹에서 빠지고, 기록도 함께 지워져요. 되돌릴 수 없어요.' : '다시 들어오려면 초대 코드가 필요해요.',
              style: AppText.body.copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: AppSpace.xl),
            Row(
              children: [
                Expanded(child: QuietButton('그만두기', onPressed: () => Navigator.pop(ctx, false))),
                Expanded(child: AccentButton(owner ? '지우기' : '나가기', onPressed: () => Navigator.pop(ctx, true))),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await store.leaveGroup(group);
    if (!context.mounted) return;
    if (err != null) {
      showAppSnack(context, err);
      return;
    }
    Navigator.of(context).pop();
    showAppSnack(context, owner ? '그룹을 지웠어요' : '그룹에서 나왔어요');
  }
}

/// 어제 자정 기록 요약.
class _Yesterday extends StatelessWidget {
  const _Yesterday({required this.results});
  final Map<String, bool> results;

  @override
  Widget build(BuildContext context) {
    final met = results.values.where((v) => v).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('어제 결과', style: AppText.label),
        const SizedBox(height: AppSpace.xs),
        Text('달성 $met명 · 미달 ${results.length - met}명', style: AppText.body),
      ],
    );
  }
}

class _InviteCode extends StatelessWidget {
  const _InviteCode({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('초대 코드', style: AppText.label),
      Row(
        children: [
          Expanded(child: FitLine(code, style: AppText.number.copyWith(letterSpacing: 2))),
          QuietButton(
            '복사',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) showAppToast(context, '초대 코드를 복사했어요');
            },
          ),
        ],
      ),
      FlowText('같이 걸을 사람에게 이 코드를 보내 주세요.', style: AppText.caption),
    ],
  );
}

/// 오늘 달성 요약: "3 / 5명 달성" 한 덩어리 + 진행선 + 한 줄 설명 (시안 A, 2026-12-22).
class _TodaySummary extends StatelessWidget {
  const _TodaySummary({required this.done, required this.total});
  final int done, total;

  @override
  Widget build(BuildContext context) {
    final left = total - done;
    final note = total > 0 && left == 0
        ? '모두 달성했어요'
        : done == 0
        ? '아직 아무도 못 채웠어요'
        : '$left명이 아직 걷는 중이에요';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$done',
                style: AppText.numberL.copyWith(color: done > 0 ? AppColors.accent : AppColors.inkFaint),
              ),
              TextSpan(
                text: ' / $total',
                style: AppText.number.copyWith(color: AppColors.inkFaint),
              ),
              TextSpan(text: '명 달성', style: AppText.body),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        ProgressLine(value: total == 0 ? 0 : done / total),
        const SizedBox(height: AppSpace.xs),
        Text(note, style: AppText.caption),
      ],
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.goal, this.yesterday});
  final Member member;
  final int goal;

  /// 어제 달성 여부. 어제 기록이 없으면 null.
  final bool? yesterday;

  @override
  Widget build(BuildContext context) {
    final done = member.steps >= goal;
    // 이름과 걸음 수를 한 줄로 묶고, 아래에 진행선 → 어제 결과 / 오늘 남은 걸음 (시안 A, 2026-12-22).
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  member.isMe ? '${member.name} (나)' : member.name,
                  style: AppText.body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: comma(member.steps), style: AppText.number),
                    TextSpan(text: '보', style: AppText.caption),
                  ],
                ),
                maxLines: 1,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          ProgressLine(value: member.steps / goal, color: done ? AppColors.accent : AppColors.inkFaint),
          const SizedBox(height: AppSpace.xs),
          Row(
            children: [
              Expanded(child: Text(yesterday == null ? '' : (yesterday! ? '어제 달성' : '어제 미달'), style: AppText.caption)),
              Text(
                done ? '오늘 달성' : '${comma(goal - member.steps)}보 남음',
                style: AppText.caption.copyWith(color: done ? AppColors.accent : AppColors.inkFaint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
