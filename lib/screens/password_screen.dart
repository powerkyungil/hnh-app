import 'package:flutter/material.dart';
import '../data/api.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_loader.dart';
import '../widgets/app_parts.dart';

/// 비밀번호 변경. 임시 비밀번호로 로그인했으면 바꾸기 전까지 다른 화면으로 갈 수 없다.
class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key});

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  late final Api _api = ApiScope.of(context);
  late final bool _forced = _api.user!.mustChangePassword;
  bool _isBusy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String? _findProblem() {
    if (_current.text.isEmpty) return '${_forced ? '임시' : '지금'} 비밀번호를 입력해주세요.';
    if (_next.text.length < 8) return '새 비밀번호는 8자 이상 입력해주세요.';
    if (_next.text != _repeat.text) return '새 비밀번호가 서로 달라요.';
    return null;
  }

  Future<void> _submit() async {
    final problem = _findProblem();
    if (problem != null) return showAppMessage(context, problem);
    setState(() => _isBusy = true);
    try {
      await _api.changePassword(current: _current.text, next: _next.text);
      if (!mounted) return;
      showAppMessage(context, '비밀번호를 바꿨어요.');
      if (_forced) {
        Navigator.pushNamedAndRemoveUntil(context, _api.user!.homeRoute, (_) => false);
      } else {
        Navigator.pop(context);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showAppMessage(context, errorText(error));
    }
  }

  void _leave() {
    if (!_forced) return Navigator.pop(context);
    _api.logout();
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) => FormScaffold(
        title: _forced ? '새 비밀번호 정하기' : '비밀번호 변경',
        onBack: _leave,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(AppSizes.page, 12, AppSizes.page, 24),
          children: [
            Text(
              _forced
                  ? '임시 비밀번호로 로그인했어요. 앞으로 쓸 비밀번호를 정해주세요.'
                  : '비밀번호를 바꾸면 다른 기기에서는 로그아웃돼요.',
              style: AppText.body,
            ),
            const SizedBox(height: 20),
            AppField(label: _forced ? '임시 비밀번호' : '지금 비밀번호', controller: _current, obscureText: true),
            const SizedBox(height: 14),
            AppField(label: '새 비밀번호', hint: '8자 이상', controller: _next, obscureText: true),
            const SizedBox(height: 14),
            AppField(label: '새 비밀번호 확인', controller: _repeat, obscureText: true),
            const SizedBox(height: 24),
            AppButton.primary(_isBusy ? '바꾸는 중…' : '비밀번호 바꾸기', onPressed: _isBusy ? null : _submit),
          ],
        ),
      );
}
