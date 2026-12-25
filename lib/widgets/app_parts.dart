import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// 연한 선만 있는 정보 영역
class AppPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(AppSizes.panelRadius),
          border: Border.all(color: AppColors.line, width: AppSizes.thinLine),
        ),
        child: child,
      );
}

/// 상태 표시. 색과 글자를 항상 함께 쓴다.
class AppBadge extends StatelessWidget {
  final String label;
  final Color color;
  const AppBadge(this.label, {super.key, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: AppColors.line, width: AppSizes.thinLine),
        ),
        child: Text(label, style: AppText.mono(13), softWrap: false),
      );
}

class AppField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final bool obscureText;
  final bool fill;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final AppIcons? icon;

  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscureText = false,
    this.fill = false,
    this.inputFormatters,
    this.keyboardType,
    this.onChanged,
    this.icon,
  });

  OutlineInputBorder _border(double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.controlRadius),
        borderSide: BorderSide(color: AppColors.ink, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final input = Semantics(
      label: label,
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        inputFormatters: inputFormatters,
        keyboardType: keyboardType,
        onChanged: onChanged,
        maxLines: fill ? null : 1,
        expands: fill,
        textAlignVertical: fill ? TextAlignVertical.top : TextAlignVertical.center,
        cursorColor: AppColors.ink,
        style: AppText.body.copyWith(fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppText.body.copyWith(fontSize: 16, color: AppColors.inkSoft),
          filled: true,
          fillColor: AppColors.panel,
          hoverColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          prefixIcon: icon == null ? null : Center(widthFactor: 1, child: AppIcon(icon!)),
          prefixIconConstraints: const BoxConstraints(minWidth: 46),
          enabledBorder: _border(AppSizes.strongLine),
          focusedBorder: _border(2.5),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(label, style: AppText.label)),
        const SizedBox(height: 6),
        if (fill) Expanded(child: input) else input,
      ],
    );
  }
}

/// 이름과 값을 양 끝에 두는 한 줄
class AppInfoRow extends StatelessWidget {
  final String title;
  final String value;
  const AppInfoRow(this.title, this.value, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Text(title, style: AppText.caption),
            const SizedBox(width: 16),
            Expanded(child: Text(value, textAlign: TextAlign.end, style: AppText.strong)),
          ],
        ),
      );
}

/// 표. 좁은 화면에서는 [minWidth]를 지키며 가로로 넘긴다.
class AppTable extends StatelessWidget {
  final List<String> columns;
  final List<double> flex;
  final List<List<Widget>> rows;
  final double minWidth;
  final String emptyText;

  const AppTable({
    super.key,
    required this.columns,
    required this.flex,
    required this.rows,
    required this.emptyText,
    this.minWidth = 0,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: box.maxWidth < minWidth ? minWidth : box.maxWidth,
            child: AppPanel(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Table(
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    columnWidths: {
                      for (var i = 0; i < flex.length; i++) i: FlexColumnWidth(flex[i]),
                    },
                    children: [
                      TableRow(children: [
                        for (final c in columns) _cell(Text(c, style: AppText.caption)),
                      ]),
                      for (final row in rows)
                        TableRow(
                          decoration: const BoxDecoration(
                            border: Border(top: BorderSide(color: AppColors.line)),
                          ),
                          children: [for (final cell in row) _cell(cell)],
                        ),
                    ],
                  ),
                  if (rows.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: AppColors.line)),
                      ),
                      child: Text(emptyText, textAlign: TextAlign.center, style: AppText.caption),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _cell(Widget child) => Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        alignment: Alignment.centerLeft,
        child: child,
      );
}

/// 눌러서 펼치는 항목. 펼쳤을 때만 진한 선과 그림자가 생긴다.
class AppExpandable extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool monoSubtitle;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;
  final List<Widget> details;

  const AppExpandable({
    super.key,
    required this.title,
    required this.subtitle,
    required this.expanded,
    required this.onToggle,
    required this.details,
    this.monoSubtitle = false,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(AppSizes.panelRadius),
          border: Border.all(
            color: expanded ? AppColors.ink : AppColors.line,
            width: AppSizes.strongLine,
          ),
          boxShadow: expanded
              ? const [BoxShadow(color: AppColors.ink, offset: AppSizes.shadow)]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppPressable(
                    onPressed: onToggle,
                    expanded: expanded,
                    strong: false,
                    shadow: false,
                    color: Colors.transparent,
                    quietLine: Colors.transparent,
                    alignment: null,
                    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppText.strong.copyWith(fontSize: 16)),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: monoSubtitle
                                    ? AppText.mono(13, color: AppColors.inkSoft)
                                    : AppText.caption,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppIcon(expanded ? AppIcons.up : AppIcons.down),
                      ],
                    ),
                  ),
                ),
                if (onDelete != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: AppIconButton(
                      AppIcons.trash,
                      label: '$title 삭제',
                      color: AppColors.absent,
                      onPressed: onDelete!,
                    ),
                  ),
              ],
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Divider(height: 17, color: AppColors.line),
                    ...details,
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton('닫기', onPressed: onToggle),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [.6, .6],
            colors: [Colors.transparent, AppColors.work],
          ),
        ),
        child: Text('HNH', style: AppText.mono(size)),
      );
}

class AppLoading extends StatelessWidget {
  const AppLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(20),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.ink, semanticsLabel: '불러오는 중'),
        ),
      );
}

/// 넓은 화면에서도 휴대폰 너비로 가운데 정렬
class PhoneWidth extends StatelessWidget {
  final Widget child;
  const PhoneWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.phoneWidth),
          child: child,
        ),
      );
}

/// 뒤로 가기와 제목이 있는 입력 화면 틀
class FormScaffold extends StatelessWidget {
  final String title;
  final Widget body;

  /// 없으면 이전 화면으로 돌아간다.
  final VoidCallback? onBack;
  const FormScaffold({super.key, required this.title, required this.body, this.onBack});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: PhoneWidth(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSizes.page, 16, AppSizes.page, 8),
                  child: Row(
                    children: [
                      AppIconButton(
                        AppIcons.left,
                        label: '뒤로',
                        onPressed: onBack ?? () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(title, style: AppText.title.copyWith(fontSize: 22)),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      );
}

/// 복사 버튼이 있는 값
class AppCopyBox extends StatelessWidget {
  final String text;
  final String label;
  const AppCopyBox(this.text, {super.key, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppSizes.controlRadius),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Expanded(child: SelectableText(text, style: AppText.mono(17))),
            AppIconButton(
              AppIcons.copy,
              label: '$label 복사',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: text));
                showAppMessage(context, '복사했어요.');
              },
            ),
          ],
        ),
      );
}

class AppBottomNav extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final double maxWidth;

  const AppBottomNav({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.maxWidth = double.infinity,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.panel,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSizes.page, 10, AppSizes.page, 12),
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(child: AppNavItem(labels[i], selected: i == index, onPressed: () => onChanged(i))),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class AppNavItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final AlignmentGeometry alignment;

  const AppNavItem(
    this.label, {
    super.key,
    required this.selected,
    required this.onPressed,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
        onPressed: onPressed,
        selected: selected,
        strong: selected,
        shadow: selected,
        color: selected ? AppColors.work : Colors.transparent,
        quietLine: Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: alignment == Alignment.center ? 2 : 12),
        alignment: null,
        child: SizedBox(
          height: 43,
          child: Align(
            alignment: alignment,
            child: Text(label, style: AppText.strong, maxLines: 1, softWrap: false),
          ),
        ),
      );
}

void showAppMessage(BuildContext context, String message) {
  // 앞의 알림이 남아 있으면 지금 한 일과 다른 말이 보인다.
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> showDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
  required VoidCallback onDelete,
  String dismissLabel = '취소',
  String confirmLabel = '삭제',
}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: AppText.heading.copyWith(fontSize: 20)),
        content: Text(message, style: AppText.body),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          AppButton(dismissLabel, onPressed: () => Navigator.pop(ctx)),
          AppButton(
            confirmLabel,
            color: AppColors.absent,
            onPressed: () {
              Navigator.pop(ctx);
              onDelete();
            },
          ),
        ],
      ),
    );
