import 'package:flutter/material.dart';
import '../../data/attendance.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/profile_sheet.dart';
import 'employee_history_view.dart';
import 'employee_home_view.dart';
import 'employee_notice_view.dart';

class EmployeeMainScreen extends StatefulWidget {
  const EmployeeMainScreen({super.key});

  @override
  State<EmployeeMainScreen> createState() => _EmployeeMainScreenState();
}

class _EmployeeMainScreenState extends State<EmployeeMainScreen> {
  int _selectedIndex = 0;
  final Attendance _attendance = Attendance();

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
                    // Replace with actual logged-in user name
                    Expanded(child: Text('홍길동님', style: AppText.strong)),
                    AppIconButton(
                      AppIcons.profile,
                      label: '내 정보',
                      onPressed: () => showProfileSheet(
                        context,
                        name: '홍길동',
                        role: '사원',
                        joinDate: '2023.01.01',
                        phone: '010-1234-5678',
                        email: 'hong@hnhtech.com',
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: switch (_selectedIndex) {
                  0 => EmployeeHomeView(attendance: _attendance),
                  1 => EmployeeHistoryView(attendance: _attendance),
                  _ => const EmployeeNoticeView(),
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        labels: const ['홈', '기록', '공지사항'],
        index: _selectedIndex,
        onChanged: _onItemTapped,
        maxWidth: AppSizes.phoneWidth,
      ),
    );
  }
}
