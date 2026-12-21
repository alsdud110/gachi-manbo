import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/groups.dart';
import '../data/mock.dart';
import '../data/steps_service.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'coach_guide.dart';
import 'common.dart';
import 'create_group_sheet.dart';
import 'group_page.dart';
import 'line_break.dart';
import 'motion.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // 사용법 안내가 짚을 실제 위젯들
  final _goalKey = GlobalKey();
  final _connectKey = GlobalKey();
  final _groupKey = GlobalKey();
  bool _guideLaunched = false;

  /// 처음 한 번: 프로필(목표)을 받아 화면이 자리 잡은 뒤 버튼을 하나씩 짚어준다.
  void _maybeShowGuide(Store store) {
    if (_guideLaunched || store.guideSeen || !store.profileLoaded) return;
    _guideLaunched = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showCoachGuide(context, [
        GuideStep(_goalKey, '먼저 하루 목표를 정해요', '몇 보를 걸을지 정하면 오늘 얼마나 남았는지 보여줘요. 그룹 없이 혼자 써도 돼요.'),
        GuideStep(_connectKey, '걸음을 연동해요', '휴대폰 건강 앱의 걸음을 읽어 와요. 연동해야 그룹 멤버에게 내 걸음이 보여요.'),
        GuideStep(_groupKey, '그룹을 만들거나 코드로 들어가요', '만들면 초대 코드가 생겨요. 받은 사람은 코드로 들어가기에 8자리를 넣어요.'),
      ]);
      await store.markGuideSeen();
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    _maybeShowGuide(store);
    final steps = store.steps;
    final goal = store.goal;
    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.card,
      onRefresh: store.refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xl),
        children: [
          Text(_todayLabel(), style: AppText.caption),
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
          if (goal != null) ...[
            ProgressLine(value: steps / goal),
            const SizedBox(height: AppSpace.sm),
            Row(
              key: _goalKey,
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _editGoal(context),
                    child: Text('목표 ${comma(goal)}걸음 · 바꾸기', style: AppText.caption),
                  ),
                ),
                Text(
                  steps >= goal ? '오늘 목표 달성' : '${comma(math.max(0, goal - steps))}걸음 남았어요',
                  style: AppText.caption.copyWith(color: AppColors.accent),
                ),
              ],
            ),
          ] else if (store.profileLoaded)
            Row(
              key: _goalKey,
              children: [
                Expanded(child: FlowText('하루 목표를 정해 주세요. 그룹 없이 혼자 써도 돼요.', style: AppText.caption)),
                QuietButton('목표 정하기', onPressed: () => _editGoal(context)),
              ],
            ),
          if (!store.isRealSteps) ...[
            const SizedBox(height: AppSpace.md),
            _ConnectNotice(key: _connectKey, store: store),
          ],
          const SizedBox(height: AppSpace.xxl),
          Row(
            key: _groupKey,
            children: [
              Expanded(child: Text('나의 그룹', style: AppText.headline)),
              QuietButton(
                '코드로 들어가기',
                onPressed: () async {
                  if (!await _hasGoal(context, store)) return;
                  if (!context.mounted) return;
                  final joined = await showJoinGroupSheet(context);
                  if (joined == true && context.mounted) showAppSnack(context, '그룹에 들어갔어요');
                },
              ),
              QuietButton(
                '+ 만들기',
                onPressed: () async {
                  if (!await _hasGoal(context, store)) return;
                  if (!context.mounted) return;
                  final made = await showCreateGroupSheet(context);
                  if (made == true && context.mounted) showAppSnack(context, '그룹을 만들었어요');
                },
              ),
            ],
          ),
          const Hairline(),
          if (store.groupsLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpace.xl),
              child: Center(child: LinearSpinner(color: AppColors.accent)),
            )
          else if (store.groupsError != null && store.groups.isEmpty)
            _Notice(store.groupsError!, action: '다시 불러오기', onAction: store.refreshGroups)
          else if (store.groups.isEmpty)
            const _Notice('아직 그룹이 없어요. 그룹을 만들거나, 받은 초대 코드로 들어가요.')
          else
            for (final g in store.groups) ...[_GroupRow(group: g), const Hairline()],
        ],
      ),
    );
  }
}

/// 하루 목표가 없으면 그룹을 만들거나 들어가지 못하게 막고, 바로 목표를 정할 수 있게 안내한다.
/// 목표가 있거나 이 안내에서 목표를 정했으면 true.
Future<bool> _hasGoal(BuildContext context, Store store) async {
  if (store.goal != null) return true;
  final go = await showAppPopup<bool>(
    context,
    (ctx) => Padding(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BrokenText(['먼저 하루 목표를', '정해 주세요'], style: AppText.headline),
          const SizedBox(height: AppSpace.sm),
          FlowText('목표를 정해야 그룹을 만들거나 들어갈 수 있어요.', style: AppText.body.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: AppSpace.xl),
          Row(
            children: [
              Expanded(child: QuietButton('나중에', onPressed: () => Navigator.pop(ctx, false))),
              Expanded(child: AccentButton('목표 정하기', onPressed: () => Navigator.pop(ctx, true))),
            ],
          ),
        ],
      ),
    ),
  );
  if (go != true || !context.mounted) return false;
  await _editGoal(context);
  return store.goal != null;
}

Future<void> _editGoal(BuildContext context) async {
  final done = await showGoalSheet(context);
  if (done == true && context.mounted) showAppSnack(context, '목표를 저장했어요');
}

String _todayLabel() {
  final d = kstToday();
  const week = ['월', '화', '수', '목', '금', '토', '일'];
  return '${d.month}월 ${d.day}일 ${week[d.weekday - 1]}요일';
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FlowText(text, style: AppText.body.copyWith(color: AppColors.inkSoft)),
        if (action != null) QuietButton(action!, onPressed: onAction!),
      ],
    ),
  );
}

/// 걸음 연동 전·불가 상태 안내. 0보가 '안 걸어서'가 아니라 '아직 못 읽어서'라는 걸 알린다.
class _ConnectNotice extends StatelessWidget {
  const _ConnectNotice({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final status = store.stepsStatus;
    final unavailable = status == StepsStatus.unavailable;
    final install = status == StepsStatus.needsInstall;
    final message = unavailable
        ? '이 기기에서는 걸음을 읽을 수 없어요.'
        : install
        ? '걸음을 읽으려면 Health Connect 앱이 필요해요.'
        : '걸음 연동 전이에요. 연동하면 오늘 내 걸음이 보여요.';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: FlowText(message, style: AppText.caption)),
        if (!unavailable) ...[
          const SizedBox(width: AppSpace.md),
          QuietButton(
            install ? '설치하기' : '걸음 연동',
            onPressed: () async {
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
            },
          ),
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
                Expanded(
                  child: Text(group.name, style: AppText.headline, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: AppSpace.sm),
                const Icon(Icons.chevron_right, color: AppColors.inkFaint),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            Text('하루 ${comma(group.goal)}보', style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: AppSpace.md),
            ProgressLine(value: total == 0 ? 0 : group.doneCount / total),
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
