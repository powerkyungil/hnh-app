import 'package:flutter/material.dart';
import '../data/gender.dart';
import '../theme/tokens.dart';
import 'app_button.dart';

class GenderPicker extends StatelessWidget {
  final Gender? value;
  final ValueChanged<Gender> onChanged;
  const GenderPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('성별', style: AppText.label),
      const SizedBox(height: 6),
      Row(
        children: [
          for (final gender in Gender.values) ...[
            if (gender != Gender.values.first) const SizedBox(width: 12),
            Expanded(
              child: AppPressable(
                onPressed: () => onChanged(gender),
                selected: gender == value,
                strong: gender == value,
                shadow: gender == value,
                color: gender == value ? AppColors.select : AppColors.panel,
                minHeight: 52,
                child: Text(gender.label, style: AppText.button),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 6),
      Text('사무실 그림 속 내 모습에 쓰여요.', style: AppText.caption),
    ],
  );
}
