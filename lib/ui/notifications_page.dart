import 'package:flutter/material.dart';

import '../data/reminders.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'line_break.dart';
import 'motion.dart';

/// 하루 알림 4개. 서버가 아니라 이 휴대폰이 정해진 시각에 직접 띄운다.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  Future<void> _toggle(BuildContext context, Store store) async {
    if (store.notesOn) {
      await store.turnNotesOff();
      if (context.mounted) showAppToast(context, '알림을 껐어요');
      return;
    }
    final ok = await store.turnNotesOn();
    if (!context.mounted) return;
    ok ? showAppSnack(context, '알림을 켰어요') : showAppSnack(context, '알림 권한이 꺼져 있어요. 휴대폰 설정에서 같이만보 알림을 허용해 주세요');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xl),
      children: [
        FlowText('하루 네 번, 이 순서로 알려줘요', style: AppText.title),
        const SizedBox(height: AppSpace.sm),
        FlowText('인터넷 없이도 이 휴대폰이 정해진 시각에 직접 알려줘요.', style: AppText.caption),
        const SizedBox(height: AppSpace.lg),
        // 켜짐·꺼짐이 같은 자리·같은 모양으로 보이게 스위치 하나로 둔다(행 전체를 눌러도 된다).
        MergeSemantics(
          child: InkWell(
            onTap: () => _toggle(context, store),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(child: Text('알림 받기', style: AppText.body)),
                  Switch(
                    value: store.notesOn,
                    onChanged: (_) => _toggle(context, store),
                    thumbColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected) ? AppColors.paper : AppColors.inkFaint,
                    ),
                    trackColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected) ? AppColors.accent : AppColors.line,
                    ),
                    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        const Hairline(),
        for (final n in store.notes) ...[
          _NoteRow(note: n, on: store.notesOn),
          const Hairline(),
        ],
      ],
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note, required this.on});
  final DailyNote note;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(note.timeLabel, style: AppText.caption.copyWith(color: on ? AppColors.accent : AppColors.inkFaint)),
          const SizedBox(height: AppSpace.xs),
          FlowText(note.title, style: AppText.headline),
          const SizedBox(height: AppSpace.xs),
          FlowText(note.body, style: AppText.body.copyWith(color: AppColors.inkSoft)),
        ],
      ),
    );
  }
}
