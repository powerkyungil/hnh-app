import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/profile_sheet.dart';
import '../notice_view.dart';
import 'employee_history_view.dart';
import 'employee_home_view.dart';
import 'employee_request_view.dart';

class EmployeeMainScreen extends StatefulWidget {
  const EmployeeMainScreen({super.key});

  @override
  State<EmployeeMainScreen> createState() => _EmployeeMainScreenState();
}

class _EmployeeMainScreenState extends State<EmployeeMainScreen> {
  int _selectedIndex = 0;
  late final String _name = ApiScope.of(context).user!.name;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PhoneWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSizes.page, 14, AppSizes.page, 8),
                child: Row(
                  children: [
                    const AppLogo(),
                    const SizedBox(width: 12),
                    Expanded(child: Text('$_name님', style: AppText.strong)),
                    AppIconButton(
                      AppIcons.profile,
                      label: '내 정보',
                      onPressed: () => showProfileSheet(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: switch (_selectedIndex) {
                  0 => const EmployeeHomeView(),
                  1 => const EmployeeHistoryView(),
                  2 => const EmployeeRequestView(),
                  _ => const NoticeView(),
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        labels: const ['홈', '기록', '신청', '공지사항'],
        index: _selectedIndex,
        onChanged: _onItemTapped,
        maxWidth: AppSizes.phoneWidth,
      ),
    );
  }
}
