import 'package:flutter/material.dart';

import '../data/mock.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'line_break.dart';

class GroupPage extends StatelessWidget {
  const GroupPage({super.key, required this.group});
  final Group group;

  @override
  Widget build(BuildContext context) {
    final sorted = [...group.members]..sort((a, b) => b.steps - a.steps);
    return Scaffold(
      appBar: AppBar(title: Text(group.name, style: AppText.headline, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xl),
        children: [
          Text('오늘의 미션', style: AppText.label),
          const SizedBox(height: AppSpace.xs),
          FlowText('하루 ${comma(group.goal)}보 걷기', style: AppText.title),
          const SizedBox(height: AppSpace.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Stat('${group.doneCount}', '성공', AppColors.accent),
              const SizedBox(width: AppSpace.xl),
              _Stat('${group.failCount}', '실패(잠정)', AppColors.ink),
              const Spacer(),
              _Stat(comma(group.expectedPenalty), '예상 벌금(원)', AppColors.penalty),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          Text('멤버', style: AppText.headline),
          const Hairline(),
          for (final m in sorted) ...[
            _MemberRow(member: m, goal: group.goal),
            const Hairline(),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color);
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppText.numberL.copyWith(color: color)),
          const SizedBox(height: AppSpace.xs),
          Text(label, style: AppText.caption),
        ],
      );
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.goal});
  final Member member;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final done = member.steps >= goal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: AppSpace.sm),
                ProgressLine(value: member.steps / goal, color: done ? AppColors.accent : AppColors.inkFaint),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.lg),
          Text(comma(member.steps), style: AppText.number),
          const SizedBox(width: AppSpace.sm),
          Icon(done ? Icons.check : Icons.remove, size: 20, color: done ? AppColors.accent : AppColors.inkFaint),
        ],
      ),
    );
  }
}
