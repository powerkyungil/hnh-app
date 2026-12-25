import 'package:flutter/material.dart';
import '../theme/tokens.dart';
import 'app_icon.dart';

/// 누르면 그림자 쪽으로 움직이고 그림자가 사라지는 공통 표면.
class AppPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;

  /// 진한 선. 끄면 [quietLine] 색의 선을 쓴다.
  final bool strong;
  final bool shadow;
  final Color quietLine;
  final bool? selected;
  final bool? expanded;
  final String? semanticLabel;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final AlignmentGeometry? alignment;

  const AppPressable({
    super.key,
    required this.child,
    required this.onPressed,
    this.color = AppColors.panel,
    this.strong = true,
    this.shadow = true,
    this.quietLine = AppColors.line,
    this.selected,
    this.expanded,
    this.semanticLabel,
    this.minHeight = AppSizes.touch,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    this.alignment = Alignment.center,
  });

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _down = false;
  bool _focused = false;

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final strong = widget.strong && enabled;
    final shadow = widget.shadow && enabled;
    final pressed = _down && shadow;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      expanded: widget.expanded,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.onPressed,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onPressed?.call();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: enabled ? (_) => _setDown(true) : null,
          onTapUp: enabled ? (_) => _setDown(false) : null,
          onTapCancel: enabled ? () => _setDown(false) : null,
          onTap: widget.onPressed,
          child: Transform.translate(
            offset: pressed ? AppSizes.shadow : Offset.zero,
            child: Container(
              constraints: BoxConstraints(minHeight: widget.minHeight, minWidth: AppSizes.touch),
              padding: widget.padding,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(AppSizes.controlRadius),
                border: Border.all(
                  color: strong || _focused ? AppColors.ink : widget.quietLine,
                  width: _focused ? 3 : AppSizes.strongLine,
                ),
                boxShadow: shadow && !pressed
                    ? const [BoxShadow(color: AppColors.ink, offset: AppSizes.shadow)]
                    : null,
              ),
              child: widget.alignment == null
                  ? widget.child
                  : Align(
                      alignment: widget.alignment!,
                      widthFactor: 1,
                      heightFactor: 1,
                      child: widget.child,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final AppIcons? icon;
  final bool large;

  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.color = AppColors.panel,
    this.icon,
    this.large = false,
  });

  /// 화면에서 가장 중요한 동작
  const AppButton.primary(
    this.label, {
    super.key,
    required this.onPressed,
    this.color = AppColors.work,
    this.icon,
    this.large = true,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
        onPressed: onPressed,
        color: color,
        minHeight: large ? 58 : AppSizes.touch,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[AppIcon(icon!), const SizedBox(width: 8)],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: large ? AppText.button.copyWith(fontSize: 18) : AppText.button,
              ),
            ),
          ],
        ),
      );
}

class AppIconButton extends StatelessWidget {
  final AppIcons icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;

  const AppIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.panel,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: AppPressable(
          onPressed: onPressed,
          color: color,
          shadow: false,
          semanticLabel: label,
          padding: EdgeInsets.zero,
          child: SizedBox.square(dimension: 41, child: Center(child: AppIcon(icon))),
        ),
      );
}

/// 문장 사이에 놓는 글자 버튼
class AppTextButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const AppTextButton(this.label, {super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => AppPressable(
        onPressed: onPressed,
        color: Colors.transparent,
        quietLine: Colors.transparent,
        strong: false,
        shadow: false,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          label,
          style: AppText.label.copyWith(decoration: TextDecoration.underline),
        ),
      );
}
