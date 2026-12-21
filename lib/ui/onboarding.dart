import 'package:flutter/material.dart';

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
                    big: '10,000',
                    label: '같이만보',
                    title: ['하루 만 보,', '혼자 말고 같이'],
                    body: '가족·친구와 그룹을 만들어 오늘 걸음을 서로 확인해요.',
                  ),
                  _Page(
                    big: '2,000',
                    label: '벌금',
                    title: ['못 채운 사람은', '벌금이 쌓여요'],
                    body: '금액은 그룹마다 정해요. 앱은 계산만 하고, 돈은 멤버끼리 직접 주고받아요.',
                  ),
                  _Page(
                    big: '4',
                    label: '알림',
                    title: ['하루 네 번,', '시작부터 결과까지'],
                    body: '아침 시작, 저녁 현황, 마감 2시간 전, 자정 결과를 알려줘요.',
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

class _Page extends StatelessWidget {
  const _Page({required this.big, required this.label, required this.title, required this.body});

  final String big;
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
            FitLine(big, style: AppText.display.copyWith(color: AppColors.accent)),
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
