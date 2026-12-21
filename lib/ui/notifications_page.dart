import 'package:flutter/material.dart';

import '../data/mock.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'line_break.dart';

/// 하루 동안 도착하는 알림 4종을 미리 보여주는 화면.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xl),
      children: [
        FlowText('하루 네 번, 이 순서로 알려줘요', style: AppText.title),
        const SizedBox(height: AppSpace.lg),
        const Hairline(),
        for (final p in pushes) ...[
          _PushRow(item: p),
          const Hairline(),
        ],
      ],
    );
  }
}

class _PushRow extends StatelessWidget {
  const _PushRow({required this.item});
  final PushItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.time, style: AppText.caption.copyWith(color: AppColors.accent)),
          const SizedBox(height: AppSpace.xs),
          FlowText(item.title, style: AppText.headline),
          const SizedBox(height: AppSpace.xs),
          FlowText(item.body, style: AppText.body.copyWith(color: AppColors.inkSoft)),
        ],
      ),
    );
  }
}
