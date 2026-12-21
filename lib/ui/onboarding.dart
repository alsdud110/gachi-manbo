import 'package:flutter/material.dart';

import '../data/mock.dart' show comma;
import '../data/store.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'line_break.dart';
import 'motion.dart';
import 'text_anim.dart';

/// 첫 실행 안내 3장. 건너뛰어도 된다.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;
  static const _count = 3;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() => StoreScope.of(context).completeOnboarding();

  void _next() {
    if (_index == _count - 1) {
      _finish();
    } else {
      _page.nextPage(duration: Motion.sheet, curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _count - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpace.md, top: AppSpace.sm),
                child: last ? const SizedBox(height: 48) : QuietButton('건너뛰기', onPressed: _finish),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _page,
                onPageChanged: (i) => setState(() => _index = i),
                children: const [
                  _Page(
                    big: 10000,
                    format: comma,
                    label: '같이만보',
                    title: ['하루 만 보,', '혼자 말고 같이'],
                    body: '가족·친구와 그룹을 만들어 오늘 걸음을 서로 확인해요.',
                  ),
                  _Page(
                    big: 24,
                    format: _hour,
                    label: '마감',
                    title: ['밤 12시까지', '채웠는지 확인해요'],
                    body: '목표 걸음은 그룹마다 정해요. 자정이 지나면 그날 달성했는지 기록돼요.',
                  ),
                  _Page(
                    big: 4,
                    label: '알림',
                    title: ['하루 네 번,', '시작부터 결과까지'],
                    body: '알림 탭에서 켜면 아침·저녁·마감 2시간 전·자정에 이 휴대폰이 알려줘요.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.xl),
              child: Row(
                children: [
                  for (var i = 0; i < _count; i++)
                    AnimatedContainer(
                      duration: Motion.popup,
                      margin: const EdgeInsets.only(right: AppSpace.sm),
                      width: i == _index ? 24 : 8,
                      height: 4,
                      decoration: BoxDecoration(color: i == _index ? AppColors.accent : AppColors.line, borderRadius: BorderRadius.circular(2)),
                    ),
                  const Spacer(),
                  SizedBox(width: 148, child: AccentButton(last ? '시작하기' : '다음', onPressed: _next)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _hour(int h) => '$h:00';
String _plain(int v) => '$v';

class _Page extends StatelessWidget {
  const _Page({required this.big, this.format = _plain, required this.label, required this.title, required this.body});

  /// 0 에서 이 값까지 차오르는 큰 숫자.
  final int big;
  final String Function(int) format;
  final String label;
  final List<String> title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * 0.6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 숫자 카운트업(텍스트 애니메이션 1번). '동작 줄이기'면 바로 최종 값.
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: big.toDouble()),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => FitLine(format(v.round()), style: AppText.display.copyWith(color: AppColors.accent)),
            ),
            const SizedBox(height: AppSpace.xxl),
            LineStagger(
              children: [
                Text(label, style: AppText.label.copyWith(color: AppColors.accent)),
                const SizedBox(height: AppSpace.sm),
                BrokenText(title, style: AppText.title),
                const SizedBox(height: AppSpace.md),
                FlowText(body, style: AppText.body.copyWith(color: AppColors.inkSoft)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
