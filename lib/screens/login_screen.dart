import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/attendance.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_parts.dart';
import '../widgets/iso/office_scene.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _autoLogin = false;

  void _login() {
    final id = _idController.text.trim();
    if (id.isEmpty) {
      showAppMessage(context, '아이디를 입력해주세요');
      return;
    }
    
    if (id.toLowerCase().contains('ceo')) {
      Navigator.pushReplacementNamed(context, '/ceo_main');
    } else {
      Navigator.pushReplacementNamed(context, '/employee_main');
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                          const Center(
                            child: SizedBox(width: 290, child: OfficeScene(status: WorkStatus.before)),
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
                                    onPressed: () {
                                      // TODO: Find Password logic
                                    },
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
                        child: AppButton.primary('시작하기', onPressed: _login),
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
