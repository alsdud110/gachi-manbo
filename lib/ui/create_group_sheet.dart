import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/groups.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'motion.dart';

/// 그룹 만들기 시트. 만들면 true.
Future<bool?> showCreateGroupSheet(BuildContext context) {
  final store = StoreScope.of(context);
  return showAppSheet<bool>(context, (_) => _CreateGroup(store: store));
}

/// 그룹 편집 시트(주인만). 저장하면 true.
Future<bool?> showEditGroupSheet(BuildContext context, Group group) {
  final store = StoreScope.of(context);
  return showAppSheet<bool>(context, (_) => _CreateGroup(store: store, editing: group));
}

class _CreateGroup extends StatefulWidget {
  const _CreateGroup({required this.store, this.editing});
  final Store store;
  final Group? editing;

  @override
  State<_CreateGroup> createState() => _CreateGroupState();
}

class _CreateGroupState extends State<_CreateGroup> {
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _goal = TextEditingController(text: '${widget.editing?.goal ?? 10000}');
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final g = widget.editing;
    final goal = int.tryParse(_goal.text);
    final error = g == null ? await widget.store.addGroup(_name.text, goal) : await widget.store.editGroup(g, _name.text, goal);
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
          Text(widget.editing == null ? '그룹 만들기' : '그룹 편집', style: AppText.headline),
          const SizedBox(height: AppSpace.lg),
          _Field(label: '이름', controller: _name, hint: '예: 우리 가족 만보방', maxLength: Store.nameMax),
          const SizedBox(height: AppSpace.md),
          _Field(label: '하루 목표 걸음', controller: _goal, number: true, maxLength: 5),
          const SizedBox(height: AppSpace.md),
          const SizedBox(height: AppSpace.sm),
          Text(widget.editing == null ? '밤 12시까지 목표를 채웠는지 매일 기록해요.' : '바꾼 목표는 오늘 기록부터 적용돼요.', style: AppText.caption),
          const SizedBox(height: AppSpace.xl),
          _busy
              ? const SizedBox(height: 52, child: Center(child: LinearSpinner(color: AppColors.accent)))
              : AccentButton(widget.editing == null ? '만들기' : '저장', onPressed: _submit),
        ],
      ),
    );
  }
}

/// 개인 하루 목표 시트(홈·설정). 저장하면 true.
Future<bool?> showGoalSheet(BuildContext context) {
  final store = StoreScope.of(context);
  return showAppSheet<bool>(context, (_) => _GoalSheet(store: store));
}

class _GoalSheet extends StatefulWidget {
  const _GoalSheet({required this.store});
  final Store store;

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  late final _goal = TextEditingController(text: widget.store.goal?.toString() ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await widget.store.setGoal(int.tryParse(_goal.text));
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
          Text('내 하루 목표', style: AppText.headline),
          const SizedBox(height: AppSpace.lg),
          _Field(label: '하루 목표 걸음', controller: _goal, hint: '예: 8000', number: true, maxLength: 5),
          const SizedBox(height: AppSpace.sm),
          Text('1,000~50,000걸음. 그룹 목표와는 따로예요.', style: AppText.caption),
          const SizedBox(height: AppSpace.xl),
          _busy
              ? const SizedBox(height: 52, child: Center(child: LinearSpinner(color: AppColors.accent)))
              : AccentButton('저장', onPressed: _submit),
        ],
      ),
    );
  }
}

/// 초대 코드로 들어가기 시트. 들어가면 true.
Future<bool?> showJoinGroupSheet(BuildContext context) {
  final store = StoreScope.of(context);
  return showAppSheet<bool>(context, (_) => _JoinGroup(store: store));
}

class _JoinGroup extends StatefulWidget {
  const _JoinGroup({required this.store});
  final Store store;

  @override
  State<_JoinGroup> createState() => _JoinGroupState();
}

class _JoinGroupState extends State<_JoinGroup> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await widget.store.joinGroup(_code.text);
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
          Text('코드로 들어가기', style: AppText.headline),
          const SizedBox(height: AppSpace.lg),
          _Field(label: '초대 코드 8자리', controller: _code, hint: '예: K7MP2QXA', maxLength: 8, code: true),
          const SizedBox(height: AppSpace.sm),
          Text('그룹 주인에게 받은 코드를 넣어요.', style: AppText.caption),
          const SizedBox(height: AppSpace.xl),
          _busy
              ? const SizedBox(height: 52, child: Center(child: LinearSpinner(color: AppColors.accent)))
              : AccentButton('들어가기', onPressed: _submit),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller, this.hint, this.number = false, this.code = false, required this.maxLength});
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool number;
  final bool code;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        TextField(
          controller: controller,
          maxLength: maxLength,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          textCapitalization: code ? TextCapitalization.characters : TextCapitalization.none,
          autocorrect: !code,
          inputFormatters: [
            if (number)
              FilteringTextInputFormatter.digitsOnly
            else if (code)
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]'))
            else
              FilteringTextInputFormatter.deny(RegExp(r'[\n\r\t]')),
          ],
          style: AppText.body,
          cursorColor: AppColors.accent,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.body.copyWith(color: AppColors.inkFaint),
            counterText: '',
            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.line, width: 1.5)),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.accent, width: 1.5)),
          ),
        ),
      ],
    );
  }
}
