import 'package:flutter/material.dart';

import '../data/mock.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'line_break.dart';

/// 정산 탭. 보여주기용 화면이라 돈을 보내거나 받는 기능은 없다.
class SettlementPage extends StatelessWidget {
  const SettlementPage({super.key});

  @override
  Widget build(BuildContext context) {
    final total = settlements.fold<int>(0, (s, g) => s + g.total);
    final unpaid = settlements.fold<int>(0, (s, g) => s + g.unpaid);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xl),
      children: [
        Text('$settleMonth 모인 벌금', style: AppText.label),
        const SizedBox(height: AppSpace.sm),
        // 이 화면에서 제일 큰 것: 이번 달 총 벌금.
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(child: FitLine(comma(total), style: AppText.display.copyWith(color: AppColors.penalty))),
            const SizedBox(width: AppSpace.sm),
            Text('원', style: AppText.headline),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Text('아직 안 낸 금액 ${won(unpaid)}', style: AppText.caption),
        const SizedBox(height: AppSpace.md),
        FlowText('보여주기용 화면이에요. 앱에서 돈을 보내거나 받지는 않아요.', style: AppText.caption),
        const SizedBox(height: AppSpace.xl),
        for (final g in settlements) _GroupBlock(group: g),
      ],
    );
  }
}

class _GroupBlock extends StatelessWidget {
  const _GroupBlock({required this.group});
  final SettleGroup group;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(group.name, style: AppText.headline, maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: AppSpace.sm),
              Text(won(group.total), style: AppText.number),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          const Hairline(),
          for (final o in group.owes) ...[
            _OweRow(owe: o),
            const Hairline(),
          ],
        ],
      ),
    );
  }
}

class _OweRow extends StatelessWidget {
  const _OweRow({required this.owe});
  final Owe owe;

  @override
  Widget build(BuildContext context) {
    final paid = owe.paid;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Row(
        children: [
          Expanded(child: Text(owe.name, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(won(owe.amount), style: AppText.number.copyWith(color: paid ? AppColors.inkFaint : AppColors.penalty)),
          const SizedBox(width: AppSpace.md),
          SizedBox(
            width: 64,
            child: Text(
              paid ? '냈어요' : '아직이에요',
              textAlign: TextAlign.right,
              style: AppText.caption.copyWith(color: paid ? AppColors.accent : AppColors.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}
