import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';

import '../data/auth.dart';
import '../data/mock.dart' show comma;
import '../data/steps_service.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'create_group_sheet.dart';
import 'line_break.dart';
import 'motion.dart';

/// 설정: 내 이름(그룹 멤버에게 보이는 이름) · 걸음 연동 · 계정(로그아웃·계정 삭제).
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _rename(BuildContext context) async {
    final store = StoreScope.of(context);
    final done = await showAppSheet<bool>(context, (_) => _RenameSheet(store: store));
    if (done == true && context.mounted) showAppSnack(context, '이름을 바꿨어요');
  }

  Future<void> _delete(BuildContext context) async {
    final auth = AuthScope.of(context);
    final ok = await showAppPopup<bool>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BrokenText(['계정을 지울까요'], style: AppText.headline),
            const SizedBox(height: AppSpace.sm),
            FlowText('계정과 걸음·그룹 기록이 모두 지워지고 되돌릴 수 없어요.', style: AppText.body.copyWith(color: AppColors.inkSoft)),
            const SizedBox(height: AppSpace.xl),
            Row(
              children: [
                Expanded(child: QuietButton('그만두기', onPressed: () => Navigator.pop(ctx, false))),
                Expanded(child: AccentButton('지우기', onPressed: () => Navigator.pop(ctx, true))),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final err = await auth.deleteAccount();
    if (err != null && context.mounted) showAppSnack(context, err);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final store = StoreScope.of(context);
    final user = auth.current;
    final (stepsText, stepsAction) = switch (store.stepsStatus) {
      StepsStatus.connected => ('연동됨 · 앱을 열 때마다 오늘 걸음을 올려요', null),
      StepsStatus.notConnected => ('연동 전 · 그룹에 내 걸음이 0보로 보여요', '연동하기'),
      StepsStatus.needsInstall => ('Health Connect 앱이 필요해요', '설치하기'),
      StepsStatus.unavailable => ('이 기기에서는 걸음을 읽을 수 없어요', null),
    };
    return ListView(
      padding: const EdgeInsets.all(AppSpace.xl),
      children: [
        Text('내 이름', style: AppText.label),
        Row(
          children: [
            Expanded(
              child: Text(store.nickname ?? '불러오는 중', style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            QuietButton('바꾸기', onPressed: () => _rename(context)),
          ],
        ),
        Text('그룹 멤버에게 이 이름으로 보여요.', style: AppText.caption),
        const SizedBox(height: AppSpace.xl),
        Text('내 하루 목표', style: AppText.label),
        Row(
          children: [
            Expanded(child: Text(store.goal == null ? '아직 안 정했어요' : '${comma(store.goal!)}걸음', style: AppText.body)),
            QuietButton(store.goal == null ? '정하기' : '바꾸기', onPressed: () async {
              final done = await showGoalSheet(context);
              if (done == true && context.mounted) showAppSnack(context, '목표를 저장했어요');
            }),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        Text('걸음 연동', style: AppText.label),
        Row(
          children: [
            Expanded(child: FlowText(stepsText, style: AppText.body)),
            if (stepsAction != null)
              QuietButton(stepsAction, onPressed: () async {
                if (store.stepsStatus == StepsStatus.needsInstall) {
                  await store.installHealthConnect();
                  return;
                }
                final ok = await store.connectSteps();
                if (context.mounted && !ok) showAppToast(context, '걸음 권한이 허용되지 않았어요');
              }),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        Text('계정', style: AppText.label),
        const SizedBox(height: AppSpace.sm),
        Text(user?.provider != null ? '${user!.provider!.label} 계정으로 로그인' : '로그인됨',
            style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: AppSpace.lg),
        const Hairline(),
        Align(alignment: Alignment.centerLeft, child: QuietButton('로그아웃', onPressed: auth.logout)),
        const Hairline(),
        Align(alignment: Alignment.centerLeft, child: QuietButton('계정 삭제', onPressed: () => _delete(context))),
        const Hairline(),
        Align(
          alignment: Alignment.centerLeft,
          child: QuietButton('개인정보 처리방침', onPressed: () async {
            final ok = await launchUrl(Uri.parse(AppLinks.privacy), mode: LaunchMode.inAppBrowserView);
            if (!ok && context.mounted) showAppSnack(context, '페이지를 열지 못했어요. 인터넷 연결을 확인해 주세요');
          }),
        ),
      ],
    );
  }
}

class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.store});
  final Store store;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _name = TextEditingController(text: widget.store.nickname ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await widget.store.updateNickname(_name.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      showAppSnack(context, error);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xl + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('이름 바꾸기', style: AppText.headline),
          const SizedBox(height: AppSpace.lg),
          TextField(
            controller: _name,
            maxLength: Store.nicknameMax,
            autofocus: true,
            style: AppText.body,
            cursorColor: AppColors.accent,
            decoration: const InputDecoration(
              counterText: '',
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.line, width: 1.5)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.accent, width: 1.5)),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          _busy
              ? const SizedBox(height: 52, child: Center(child: LinearSpinner(color: AppColors.accent)))
              : AccentButton('저장', onPressed: _submit),
        ],
      ),
    );
  }
}
