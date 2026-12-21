import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/mock.dart';
import '../data/steps_service.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'create_group_sheet.dart';
import 'group_page.dart';
import 'line_break.dart';
import 'motion.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final steps = store.steps;
    final remain = math.max(0, myGoal - steps);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xl),
      children: [
        Text('12월 21일 월요일', style: AppText.caption),
        const SizedBox(height: AppSpace.lg),
        Text('오늘 나의 걸음', style: AppText.label),
        const SizedBox(height: AppSpace.sm),
        // 이 화면에서 제일 큰 것: 걸음 수.
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: steps.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => FitLine(comma(v.round()), style: AppText.display),
        ),
        const SizedBox(height: AppSpace.md),
        ProgressLine(value: steps / myGoal),
        const SizedBox(height: AppSpace.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('목표 ${comma(myGoal)}걸음', style: AppText.caption),
            Text(remain == 0 ? '오늘 목표 달성' : '${comma(remain)}걸음 남았어요',
                style: AppText.caption.copyWith(color: AppColors.accent)),
          ],
        ),
        if (!store.isRealSteps) ...[
          const SizedBox(height: AppSpace.md),
          _ConnectNotice(store: store),
        ],
        const SizedBox(height: AppSpace.xxl),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('나의 그룹', style: AppText.headline),
            QuietButton('+ 그룹 만들기', onPressed: () async {
              final made = await showCreateGroupSheet(context);
              if (made == true && context.mounted) showAppSnack(context, '그룹을 만들었어요');
            }),
          ],
        ),
        const Hairline(),
        for (final g in store.groups) ...[
          _GroupRow(group: g),
          const Hairline(),
        ],
      ],
    );
  }
}

/// 걸음 연동 전·불가 상태 안내. 지금 보이는 걸음은 예시라는 걸 숨기지 않는다.
class _ConnectNotice extends StatelessWidget {
  const _ConnectNotice({required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final status = store.stepsStatus;
    final unavailable = status == StepsStatus.unavailable;
    final install = status == StepsStatus.needsInstall;
    final message = unavailable
        ? '이 기기에서는 걸음을 읽을 수 없어요. 지금 걸음은 예시예요.'
        : install
            ? 'Health Connect 앱이 필요해요. 지금 걸음은 예시예요.'
            : '지금 걸음은 예시예요. 연동하면 내 걸음으로 바뀌어요.';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: FlowText(message, style: AppText.caption)),
        if (!unavailable) ...[
          const SizedBox(width: AppSpace.md),
          QuietButton(install ? '설치하기' : '걸음 연동', onPressed: () async {
            if (install) {
              await store.installHealthConnect();
              return;
            }
            final ok = await store.connectSteps();
            if (!context.mounted) return;
            if (ok) {
              showAppSnack(context, '걸음을 연동했어요');
            } else {
              showAppToast(context, '걸음 권한이 허용되지 않았어요');
            }
          }),
        ],
      ],
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.group});
  final Group group;

  @override
  Widget build(BuildContext context) {
    final total = group.members.length;
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GroupPage(group: group))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(group.name, style: AppText.headline, maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: AppSpace.sm),
                const Icon(Icons.chevron_right, color: AppColors.inkFaint),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            Text('하루 ${comma(group.goal)}보 · 실패하면 ${won(group.penalty)}', style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: AppSpace.md),
            ProgressLine(value: group.doneCount / total),
            const SizedBox(height: AppSpace.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$total명 참여', style: AppText.caption),
                Text('${group.doneCount}/$total명 달성', style: AppText.caption.copyWith(color: AppColors.accent)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
