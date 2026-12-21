import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 앱이 켜질 때 왼발(흰색) → 오른발(연두)이 한 발씩 '쿵, 쿵' 디딘 뒤 [child] 로 넘어간다.
/// 위에서 떨어져 닿는 순간 살짝 납작해졌다 튀고, 닿은 자리에 원이 퍼진다(HTML 시안 A).
/// [child] 는 스플래시가 사라지기 시작할 때 그린다. 미리 그리면 온보딩 숫자 카운트업·사용법 안내가
/// 스플래시 뒤에서 먼저 끝나 버린다. (로그인 확인·저장소 준비는 main() 에서 이미 끝난 뒤다.)
/// '동작 줄이기'를 켠 기기에서는 움직이지 않고 바로 [child] 를 보여준다.
class FootstepSplash extends StatefulWidget {
  const FootstepSplash({super.key, required this.child});
  final Widget child;

  /// 스플래시 층(테스트에서 떠 있는지 본다).
  static const layerKey = ValueKey('footstep-splash');

  @override
  State<FootstepSplash> createState() => _FootstepSplashState();
}

class _FootstepSplashState extends State<FootstepSplash> with SingleTickerProviderStateMixin {
  // 왼발 0~420ms, 오른발 520~940ms, 잠깐 멈춤, 1150~1400ms 사라짐.
  static const _total = 1400;
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: _total));
  static const _fadeFrom = 1150;
  bool _done = false;
  bool _childShown = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_childShown && _c.value * _total >= _fadeFrom) setState(() => _childShown = true);
    });
    _c.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && !_done) {
      _c.stop();
      _done = _childShown = true;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// 전체 시간 [ms] 구간을 0→1 로 잘라 본다.
  double _span(int from, int to) => ((_c.value * _total - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (_childShown) widget.child else const ColoredBox(color: AppColors.paper, child: SizedBox.expand()),
        if (!_done)
          // 사라지는 동안 밑의 화면을 누를 수 있게 둔다.
          IgnorePointer(
            key: FootstepSplash.layerKey,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => Opacity(
                opacity: 1 - Curves.easeIn.transform(_span(_fadeFrom, _total)),
                child: ColoredBox(
                  color: AppColors.paper,
                  child: Center(
                    child: SizedBox(
                      width: 120,
                      height: 120,
                      child: Stack(
                        children: [
                          Positioned(left: 4, top: 22, child: _Foot(t: _span(0, 420), ring: _span(230, 710), left: true)),
                          Positioned(right: 4, top: 2, child: _Foot(t: _span(520, 940), ring: _span(750, 1230), left: false)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 발 하나의 '쿵': [t] 0→1 동안 떨어짐 → 납작 → 살짝 튐 → 제자리. [ring] 0→1 동안 바닥 원이 퍼진다.
class _Foot extends StatelessWidget {
  const _Foot({required this.t, required this.ring, required this.left});
  final double t;
  final double ring;
  final bool left;

  @override
  Widget build(BuildContext context) {
    // 0~55%: 위에서 떨어지며 나타남 / 55~68%: 닿아서 납작 / 68~82%: 살짝 튐 / 82~100%: 제자리
    double dy = 0, sx = 1, sy = 1, opacity = 1;
    if (t < .55) {
      final k = Curves.easeIn.transform(t / .55);
      dy = -46 * (1 - k);
      sx = sy = 1.15 - .15 * k;
      opacity = k;
    } else if (t < .68) {
      final k = (t - .55) / .13;
      sx = 1 + .14 * k;
      sy = 1 - .18 * k;
    } else if (t < .82) {
      final k = (t - .68) / .14;
      dy = -3 * k;
      sx = 1.14 - .18 * k;
      sy = .82 + .23 * k;
    } else {
      final k = (t - .82) / .18;
      dy = -3 * (1 - k);
      sx = .96 + .04 * k;
      sy = 1.05 - .05 * k;
    }
    final color = left ? AppColors.ink : AppColors.accent;
    return SizedBox(
      width: 60,
      height: 100,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 바닥에 퍼지는 원
          if (ring > 0 && ring < 1)
            Positioned(
              left: 3,
              right: 3,
              bottom: -4,
              height: 14,
              child: Transform.scale(
                scale: .2 + 1.4 * Curves.easeOut.transform(ring),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: OvalBorder(side: BorderSide(color: color.withValues(alpha: .9 * (1 - ring)), width: 2)),
                  ),
                ),
              ),
            ),
          Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, dy),
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(sx, sy, 1),
                child: CustomPaint(size: const Size(60, 100), painter: _FootPainter(color, mirror: left)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 앱 아이콘(assets/icon/app_icon.svg)과 같은 발 모양: 앞꿈치·뒤꿈치 타원 + 발가락 5개.
class _FootPainter extends CustomPainter {
  _FootPainter(this.color, {required this.mirror});
  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    // 아이콘 좌표계(가로 -80~80, 세로 -170~230)를 상자에 맞춘다.
    final s = (size.width / 160).clamp(0.0, size.height / 400);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(mirror ? -s : s, s)
      ..translate(0, -30);
    final p = Paint()..color = color;
    canvas
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: 124, height: 196), p)
      ..drawOval(Rect.fromCenter(center: const Offset(10, 150), width: 92, height: 112), p);
    for (final (x, y, r) in const [(-50.0, -118.0, 19.0), (-16.0, -138.0, 17.0), (16.0, -140.0, 15.0), (42.0, -128.0, 13.0), (60.0, -106.0, 11.0)]) {
      canvas.drawCircle(Offset(x, y), r, p);
    }
  }

  @override
  bool shouldRepaint(_FootPainter old) => old.color != color || old.mirror != mirror;
}
