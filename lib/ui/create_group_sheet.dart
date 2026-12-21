import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mock.dart';
import '../data/store.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'motion.dart';

/// 그룹 만들기 시트. 만들면 true.
Future<bool?> showCreateGroupSheet(BuildContext context) {
  final store = StoreScope.of(context);
  return showAppSheet<bool>(context, (_) => _CreateGroup(store: store));
}

class _CreateGroup extends StatefulWidget {
  const _CreateGroup({required this.store});
  final Store store;

  @override
  State<_CreateGroup> createState() => _CreateGroupState();
}

class _CreateGroupState extends State<_CreateGroup> {
  final _name = TextEditingController();
  final _goal = TextEditingController(text: '10000');
  final _penalty = TextEditingController(text: '2000');

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    _penalty.dispose();
    super.dispose();
  }

  void _submit() {
    final goal = int.tryParse(_goal.text);
    final penalty = int.tryParse(_penalty.text);
    final error = Store.groupError(_name.text, goal, penalty);
    if (error != null) {
      showAppSnack(context, error);
      return;
    }
    widget.store.addGroup(_name.text, goal, penalty);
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
          Text('그룹 만들기', style: AppText.headline),
          const SizedBox(height: AppSpace.lg),
          _Field(label: '이름', controller: _name, hint: '예: 우리 가족 만보방', maxLength: Store.nameMax),
          const SizedBox(height: AppSpace.md),
          _Field(label: '하루 목표 걸음', controller: _goal, number: true, maxLength: 5),
          const SizedBox(height: AppSpace.md),
          _Field(label: '못 채우면 벌금(원)', controller: _penalty, number: true, maxLength: 6),
          const SizedBox(height: AppSpace.sm),
          Text('금액 ${won(int.tryParse(_penalty.text) ?? 0)}은 멤버끼리 직접 주고받아요.', style: AppText.caption),
          const SizedBox(height: AppSpace.xl),
          AccentButton('만들기', onPressed: _submit),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller, this.hint, this.number = false, required this.maxLength});
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool number;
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
          inputFormatters: [
            if (number) FilteringTextInputFormatter.digitsOnly else FilteringTextInputFormatter.deny(RegExp(r'[\n\r\t]')),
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
