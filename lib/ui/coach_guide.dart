import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'common.dart';
import 'line_break.dart';
import 'motion.dart';

/// 사용법 안내 한 장: [key] 를 단 실제 위젯을 밝히고 말풍선으로 설명한다.
class GuideStep {
  const GuideStep(this.key, this.title, this.body);
  final GlobalKey key;
  final String title;
  final String body;
}

/// 화면을 어둡게 하고 버튼을 하나씩 짚어주는 안내. 화면에 없는 단계(키가 안 붙은 것)는 건너뛴다.
/// 끝까지 보거나 건너뛰면 끝난다.
Future<void> showCoachGuide(BuildContext context, List<GuideStep> steps) {
  final shown = steps.where((s) => s.key.currentContext != null).toList();
  if (shown.isEmpty) return Future.value();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: Motion.popup,
    pageBuilder: (_, _, _) => _CoachOverlay(steps: shown),
    transitionBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
  );
}

class _CoachOverlay extends StatefulWidget {
  const _CoachOverlay({required this.steps});
  final List<GuideStep> steps;

  @override
  State<_CoachOverlay> createState() => _CoachOverlayState();
}

class _CoachOverlayState extends State<_CoachOverlay> with SingleTickerProviderStateMixin {
  int _i = 0;

  /// 테두리 깜빡임: 밝아졌다 흐려지기를 반복한다.
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  bool get _last => _i == widget.steps.length - 1;

  /// 밝힐 위젯의 화면 위치. 이미 사라졌으면 null.
  Rect? _target() {
    final box = widget.steps[_i].key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    return (box.localToGlobal(Offset.zero) & box.size).inflate(AppSpace.sm);
  }

  void _next() => _last ? Navigator.of(context).pop() : setState(() => _i++);

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_i];
    final rect = _target();
    final screen = MediaQuery.sizeOf(context);
    // 아래 공간이 넉넉하면 버튼 아래에, 아니면 위에 말풍선을 둔다.
    final below = rect == null || rect.bottom < screen.height * 0.6;
    final bubble = _Bubble(
      title: step.title,
      body: step.body,
      index: _i,
      count: widget.steps.length,
      last: _last,
      onNext: _next,
      onSkip: () => Navigator.of(context).pop(),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            // '동작 줄이기'를 켠 사람에게는 깜빡이지 않는다.
            painter: _HolePainter(
              rect,
              MediaQuery.disableAnimationsOf(context)
                  ? null
                  : CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
            ),
          ),
        ),
        if (rect == null)
          Center(child: Padding(padding: const EdgeInsets.all(AppSpace.lg), child: bubble))
        else if (below)
          Positioned(left: AppSpace.lg, right: AppSpace.lg, top: rect.bottom + AppSpace.md, child: bubble)
        else
          Positioned(left: AppSpace.lg, right: AppSpace.lg, bottom: screen.height - rect.top + AppSpace.md, child: bubble),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.title,
    required this.body,
    required this.index,
    required this.count,
    required this.last,
    required this.onNext,
    required this.onSkip,
  });
  final String title, body;
  final int index, count;
  final bool last;
  final VoidCallback onNext, onSkip;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppColors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.sm, AppSpace.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.sm),
                child: BrokenText([title], style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: AppSpace.xs),
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.sm),
                child: FlowText(body, style: AppText.caption.copyWith(color: AppColors.inkSoft)),
              ),
              Row(
                children: [
                  for (var k = 0; k < count; k++)
                    Container(
                      margin: const EdgeInsets.only(right: AppSpace.xs),
                      width: k == index ? 16 : 8,
                      height: 4,
                      decoration: BoxDecoration(
                        color: k == index ? AppColors.accent : AppColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  const Spacer(),
                  if (!last) QuietButton('건너뛰기', onPressed: onSkip),
                  QuietButton(last ? '시작하기' : '다음', onPressed: onNext),
                ],
              ),
            ],
          ),
        ),
      );
}

/// 화면 전체를 어둡게 칠하고 [hole] 자리만 뚫어 연두 테두리를 두른다.
/// [pulse] 가 있으면 테두리가 그 값(0→1)을 따라 흐려졌다 밝아진다.
class _HolePainter extends CustomPainter {
  _HolePainter(this.hole, this.pulse) : super(repaint: pulse);
  final Rect? hole;
  final Animation<double>? pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRect(Offset.zero & size);
    final r = hole == null ? null : RRect.fromRectAndRadius(hole!, const Radius.circular(AppRadius.md));
    if (r != null) {
      path
        ..addRRect(r)
        ..fillType = PathFillType.evenOdd;
    }
    canvas.drawPath(path, Paint()..color = AppColors.scrim);
    if (r != null) {
      final t = pulse?.value ?? 1;
      canvas.drawRRect(
        r,
        Paint()
          ..color = AppColors.accent.withValues(alpha: 0.25 + 0.75 * t)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 + t,
      );
    }
  }

  @override
  bool shouldRepaint(_HolePainter old) => old.hole != hole || old.pulse != pulse;
}
