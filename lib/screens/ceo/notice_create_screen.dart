import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/api.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';

class NoticeCreateScreen extends StatefulWidget {
  const NoticeCreateScreen({super.key});

  @override
  State<NoticeCreateScreen> createState() => _NoticeCreateScreenState();
}

class _NoticeCreateScreenState extends State<NoticeCreateScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  bool _isBusy = false;

  Future<void> _submitNotice() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      showAppMessage(context, '제목과 내용을 모두 입력해주세요.');
      return;
    }

    setState(() => _isBusy = true);
    try {
      await ApiScope.of(context).createNotice(title: title, content: content);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showAppMessage(context, errorText(error));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: '공지사항 등록',
      body: Padding(
        padding: const EdgeInsets.fromLTRB(AppSizes.page, 12, AppSizes.page, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppField(label: '제목', hint: '제목을 입력하세요', controller: _titleController, inputFormatters: [LengthLimitingTextInputFormatter(100)]),
            const SizedBox(height: 14),
            Expanded(
              child: AppField(
                label: '내용',
                hint: '공지할 내용을 입력하세요',
                controller: _contentController,
                fill: true,
                inputFormatters: [LengthLimitingTextInputFormatter(5000)],
              ),
            ),
            const SizedBox(height: 20),
            AppButton.primary(_isBusy ? '등록 중…' : '등록 완료', onPressed: _isBusy ? null : _submitNotice),
          ],
        ),
      ),
    );
  }
}
