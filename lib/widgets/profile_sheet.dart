import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/api.dart';
import '../data/gender.dart';
import '../data/validation.dart';
import '../screens/password_screen.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_loader.dart';
import 'app_parts.dart';
import 'gender_picker.dart';

/// 내 정보 확인, 수정, 로그아웃
void showProfileSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ProfileSheet(),
  );
}

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet();

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  late final Api _api = ApiScope.of(context);
  late CurrentUser _user = _api.user!;
  late final _phone = TextEditingController(text: _user.phone);
  late final _email = TextEditingController(text: _user.email);
  late Gender? _gender = _user.gender;
  bool _isEditing = false;
  bool _isBusy = false;
  String? _problem;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final email = _email.text.trim();
    if (!isValidPhone(_phone.text)) return setState(() => _problem = '연락처를 확인해주세요.');
    if (email.isNotEmpty && !isValidEmail(email)) {
      return setState(() => _problem = '이메일 주소를 확인해주세요.');
    }
    setState(() {
      _isBusy = true;
      _problem = null;
    });
    try {
      await _api.updateProfile(phone: _phone.text, email: email, gender: _gender);
      if (!mounted) return;
      setState(() {
        _user = _api.user!;
        _isEditing = false;
      });
    } catch (error) {
      if (mounted) setState(() => _problem = errorText(error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _changePassword() {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute<void>(builder: (_) => const PasswordScreen()));
  }

  void _logout() {
    final navigator = Navigator.of(context);
    _api.logout();
    navigator.pushNamedAndRemoveUntil('/login', (_) => false);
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
              AppInfoRow('이름', _user.name),
              AppInfoRow('회사', _user.company),
              AppInfoRow('가입일', _user.joinedOn),
              if (_isEditing) ...[
                const SizedBox(height: 8),
                GenderPicker(value: _gender, onChanged: (gender) => setState(() => _gender = gender)),
                const SizedBox(height: 14),
                AppField(
                  label: '연락처',
                  controller: _phone,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 14),
                AppField(
                  label: '이메일',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                ),
              ] else ...[
                AppInfoRow('성별', _user.gender?.label ?? '-'),
                AppInfoRow('연락처', _user.phone),
                AppInfoRow('이메일', _user.email ?? '-'),
              ],
              if (_problem != null) ...[
                const SizedBox(height: 12),
                Semantics(liveRegion: true, child: Text(_problem!, style: AppText.strong)),
              ],
              const SizedBox(height: 24),
              if (_isEditing)
                AppButton.primary(
                  _isBusy ? '저장 중…' : '저장하기',
                  onPressed: _isBusy ? null : _save,
                )
              else ...[
                AppButton('비밀번호 변경', large: true, onPressed: _changePassword),
                const SizedBox(height: 12),
                AppButton('로그아웃', large: true, color: AppColors.absent, onPressed: _logout),
              ],
            ],
          ),
        ),
      );
}
