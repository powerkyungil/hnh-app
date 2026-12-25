import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_parts.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool _isCeo = true; // Toggle between CEO (true) and Employee (false)
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _signup() {
    if (!_isCeo && _codeController.text.trim().isEmpty) {
      _showError('회사 코드를 입력해주세요.');
      return;
    }
    if (_nameController.text.trim().isEmpty) {
      _showError('이름을 입력해주세요.');
      return;
    }
    if (_phoneController.text.trim().isEmpty) {
      _showError('연락처를 입력해주세요.');
      return;
    }

    showAppMessage(context, '가입이 완료되었습니다.');
    Navigator.pop(context);
  }

  void _showError(String message) {
    showAppMessage(context, message);
  }

  Widget _roleButton(String label, bool isCeo) {
    final selected = _isCeo == isCeo;
    return Expanded(
      child: AppPressable(
        onPressed: () => setState(() => _isCeo = isCeo),
        selected: selected,
        strong: selected,
        shadow: selected,
        color: selected ? AppColors.select : AppColors.panel,
        minHeight: 56,
        child: Text(label, style: AppText.button),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: '회원가입',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSizes.page, 12, AppSizes.page, 28),
        children: [
          Text('환영합니다!\n역할을 선택하고 가입을 진행해주세요.', style: AppText.heading.copyWith(fontSize: 19)),
          const SizedBox(height: 20),
          Row(
            children: [
              _roleButton('사장님', true),
              const SizedBox(width: 12),
              _roleButton('직원', false),
            ],
          ),
          const SizedBox(height: 28),
          Text('기본 정보', style: AppText.heading),
          const SizedBox(height: 12),
          if (!_isCeo) ...[
            AppField(label: '회사 코드', hint: '회사 코드', controller: _codeController),
            const SizedBox(height: 14),
          ],
          AppField(label: '이름', hint: '이름', controller: _nameController),
          const SizedBox(height: 14),
          AppField(
            label: '연락처',
            hint: '연락처 (숫자만 입력)',
            controller: _phoneController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 14),
          AppField(
            label: '이메일',
            hint: '이메일 주소',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 32),
          AppButton.primary('가입 완료하기', onPressed: _signup),
        ],
      ),
    );
  }
}
