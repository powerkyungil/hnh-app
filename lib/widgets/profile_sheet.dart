import 'package:flutter/material.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_parts.dart';

/// 내 정보 확인, 수정, 로그아웃
void showProfileSheet(
  BuildContext context, {
  required String name,
  required String role,
  required String joinDate,
  required String phone,
  required String email,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ProfileSheet(
      name: name,
      role: role,
      joinDate: joinDate,
      phone: phone,
      email: email,
    ),
  );
}

class _ProfileSheet extends StatefulWidget {
  final String name;
  final String role;
  final String joinDate;
  final String phone;
  final String email;
  const _ProfileSheet({
    required this.name,
    required this.role,
    required this.joinDate,
    required this.phone,
    required this.email,
  });

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  bool _isEditing = false;
  late final _role = TextEditingController(text: widget.role);
  late final _phone = TextEditingController(text: widget.phone);
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _role.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSizes.page,
            20,
            AppSizes.page,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('내 정보', style: AppText.title.copyWith(fontSize: 22))),
                  if (!_isEditing)
                    AppButton('수정', onPressed: () => setState(() => _isEditing = true)),
                ],
              ),
              const SizedBox(height: 16),
              AppInfoRow('이름', widget.name),
              if (!_isEditing) AppInfoRow('직급', _role.text),
              AppInfoRow('입사일', widget.joinDate),
              if (_isEditing) ...[
                const SizedBox(height: 8),
                AppField(label: '직급', controller: _role),
                const SizedBox(height: 14),
                AppField(label: '연락처', controller: _phone),
                const SizedBox(height: 14),
                AppField(label: '이메일', controller: _email),
              ] else ...[
                AppInfoRow('연락처', _phone.text),
                AppInfoRow('이메일', _email.text),
              ],
              const SizedBox(height: 24),
              if (_isEditing)
                AppButton.primary('저장하기', onPressed: () => setState(() => _isEditing = false))
              else
                AppButton(
                  '로그아웃',
                  large: true,
                  color: AppColors.absent,
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushReplacementNamed(context, '/login');
                  },
                ),
            ],
          ),
        ),
      );
}
