import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/api.dart';
import '../data/gender.dart';
import '../data/validation.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_loader.dart';
import '../widgets/app_parts.dart';
import '../widgets/gender_picker.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool _isCeo = true; // Toggle between CEO (true) and Employee (false)
  
  Gender? _gender;
  bool _isBusy = false;

  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  @override
  void dispose() {
    _companyController.dispose();
    _codeController.dispose();
    _idController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  /// 서버와 같은 규칙을 먼저 확인해 어떤 칸이 문제인지 알려준다.
  String? _findProblem() {
    final email = _emailController.text.trim();
    if (_isCeo && _companyController.text.trim().isEmpty) return '회사 이름을 입력해주세요.';
    if (!_isCeo && _codeController.text.trim().isEmpty) return '회사 코드를 입력해주세요.';
    if (!RegExp(r'^[a-zA-Z0-9]{4,20}$').hasMatch(_idController.text)) {
      return '아이디는 영문과 숫자 4~20자로 입력해주세요.';
    }
    if (_passwordController.text.length < 8) return '비밀번호는 8자 이상 입력해주세요.';
    if (_nameController.text.trim().isEmpty) return '이름을 입력해주세요.';
    if (_gender == null) return '성별을 선택해주세요.';
    if (_phoneController.text.trim().isEmpty) return '연락처를 입력해주세요.';
    if (!isValidPhone(_phoneController.text)) return '연락처를 확인해주세요.';
    if (email.isNotEmpty && !isValidEmail(email)) return '이메일 주소를 확인해주세요.';
    return null;
  }

  Future<void> _signup() async {
    final problem = _findProblem();
    if (problem != null) {
      _showError(problem);
      return;
    }

    final api = ApiScope.of(context);
    final email = _emailController.text.trim();
    setState(() => _isBusy = true);
    try {
      await api.signup({
        'role': _isCeo ? 'ceo' : 'employee',
        if (_isCeo)
          'companyName': _companyController.text.trim()
        else
          'companyCode': _codeController.text.trim(),
        'loginId': _idController.text,
        'password': _passwordController.text,
        'name': _nameController.text.trim(),
        'gender': _gender!.name,
        'phone': _phoneController.text,
        if (email.isNotEmpty) 'email': email,
      });
      if (!mounted) return;
      showAppMessage(context, '가입이 완료되었습니다.');
      Navigator.pushNamedAndRemoveUntil(context, api.user!.homeRoute, (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      _showError(errorText(error));
    }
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
          if (_isCeo)
            AppField(label: '회사 이름', hint: '회사 이름', controller: _companyController)
          else
            AppField(label: '회사 코드', hint: '사장님께 받은 회사 코드', controller: _codeController),
          const SizedBox(height: 14),
          AppField(
            label: '아이디',
            hint: '영문, 숫자 4~20자',
            controller: _idController,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]'))],
          ),
          const SizedBox(height: 14),
          AppField(
            label: '비밀번호',
            hint: '8자 이상',
            controller: _passwordController,
            obscureText: true,
          ),
          const SizedBox(height: 14),
          AppField(label: '이름', hint: '이름', controller: _nameController),
          const SizedBox(height: 14),
          GenderPicker(value: _gender, onChanged: (gender) => setState(() => _gender = gender)),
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
            label: '이메일 (선택)',
            hint: '이메일 주소',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 32),
          AppButton.primary(
            _isBusy ? '가입 중…' : '가입 완료하기',
            onPressed: _isBusy ? null : _signup,
          ),
        ],
      ),
    );
  }
}
