import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'line_break.dart';

/// 연두 면 버튼. 화면당 하나만 쓴다.
class AccentButton extends StatelessWidget {
  const AccentButton(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(AppRadius.md)),
          child: FitLine(label, style: AppText.button, alignment: Alignment.center),
        ),
      );
}

/// 면 없이 글자만 있는 버튼.
class QuietButton extends StatelessWidget {
  const QuietButton(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          child: Text(label, style: AppText.label),
        ),
      );
}

class Hairline extends StatelessWidget {
  const Hairline({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 1, thickness: 1, color: AppColors.line);
}

/// 가는 진행선. 칠해진 만큼이 달성.
class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.color = AppColors.accent});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: 4,
          color: color,
          backgroundColor: AppColors.line,
        ),
      );
}
