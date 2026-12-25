import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/api.dart';
import '../data/attendance.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_loader.dart';
import '../widgets/app_parts.dart';
import '../widgets/iso/office_scene.dart';
import '../widgets/iso/person.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _autoLogin = false;
  bool _isBusy = false;
  bool _isRestoring = true;
  final _look = PersonLook.random();

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final api = ApiScope.of(context);
    await api.restored;
    if (!mounted) return;
    final user = api.user;
    if (user != null) {
      Navigator.pushReplacementNamed(context, user.homeRoute);
    } else {
      setState(() => _isRestoring = false);
    }
  }

  Future<void> _login() async {
    final id = _idController.text.trim();
    if (id.isEmpty) {
      showAppMessage(context, '아이디를 입력해주세요');
      return;
    }
    if (_passwordController.text.isEmpty) {
      showAppMessage(context, '비밀번호를 입력해주세요');
      return;
    }

    final api = ApiScope.of(context);
    setState(() => _isBusy = true);
    try {
      await api.login(id, _passwordController.text, remember: _autoLogin);
      if (mounted) Navigator.pushReplacementNamed(context, api.user!.homeRoute);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showAppMessage(context, errorText(error));
    }
  }

  void _showPasswordHelp() => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('비밀번호를 잊으셨나요?', style: AppText.heading.copyWith(fontSize: 20)),
          content: Text(
            '사장님께 임시 비밀번호를 요청하세요. 사장님 앱의 직원 관리에서 만들 수 있고, 아이디도 함께 알 수 있어요.\n\n'
            '사장님이 잊으셨다면 앱 관리자에게 문의해주세요.',
            style: AppText.body,
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          actions: [AppButton('확인', color: AppColors.work, onPressed: () => Navigator.pop(ctx))],
        ),
      );

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isRestoring) return const Scaffold(body: AppLoading());
    return Scaffold(
      body: SafeArea(
        child: PhoneWidth(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSizes.page, 28, AppSizes.page, 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Align(alignment: Alignment.centerLeft, child: AppLogo(size: 26)),
                          const SizedBox(height: 12),
                          Semantics(
                            header: true,
                            child: Text('조금 더 편안한\n출퇴근의 시작', style: AppText.title.copyWith(fontSize: 28)),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: SizedBox(width: 290, child: OfficeScene(status: WorkStatus.before, look: _look)),
                          ),
                          const SizedBox(height: 16),
                          AppField(
                            label: '아이디',
                            hint: '아이디 (영문, 숫자)',
                            controller: _idController,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                            ],
                          ),
                          const SizedBox(height: 14),
                          AppField(
                            label: '비밀번호',
                            hint: '비밀번호',
                            controller: _passwordController,
                            obscureText: true,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              MergeSemantics(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(() => _autoLogin = !_autoLogin),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: _autoLogin,
                                        onChanged: (value) {
                                          setState(() {
                                            _autoLogin = value ?? false;
                                          });
                                        },
                                      ),
                                      Text('자동 로그인', style: AppText.label),
                                    ],
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppTextButton(
                                    '비밀번호 찾기',
                                    onPressed: _showPasswordHelp,
                                  ),
                                  AppTextButton(
                                    '회원가입',
                                    onPressed: () {
                                      Navigator.pushNamed(context, '/signup');
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: AppButton.primary(
                          _isBusy ? '로그인 중…' : '시작하기',
                          onPressed: _isBusy ? null : _login,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
