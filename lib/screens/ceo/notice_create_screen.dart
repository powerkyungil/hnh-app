import 'package:flutter/material.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_parts.dart';

class NoticeCreateScreen extends StatefulWidget {
  const NoticeCreateScreen({super.key});

  @override
  State<NoticeCreateScreen> createState() => _NoticeCreateScreenState();
}

class _NoticeCreateScreenState extends State<NoticeCreateScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  void _submitNotice() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      showAppMessage(context, '제목과 내용을 모두 입력해주세요.');
      return;
    }

    // Return the new notice data to the previous screen
    Navigator.pop(context, {
      'title': title,
      'content': content,
      'date': '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
    });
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
            AppField(label: '제목', hint: '제목을 입력하세요', controller: _titleController),
            const SizedBox(height: 14),
            Expanded(
              child: AppField(
                label: '내용',
                hint: '공지할 내용을 입력하세요',
                controller: _contentController,
                fill: true,
              ),
            ),
            const SizedBox(height: 20),
            AppButton.primary('등록 완료', onPressed: _submitNotice),
          ],
        ),
      ),
    );
  }
}
