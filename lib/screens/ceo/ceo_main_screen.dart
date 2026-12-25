import 'package:flutter/material.dart';
import '../../data/employee.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/profile_sheet.dart';
import 'ceo_employee_view.dart';
import 'ceo_history_view.dart';
import 'ceo_home_view.dart';
import 'ceo_notice_view.dart';

class CeoMainScreen extends StatefulWidget {
  const CeoMainScreen({super.key});

  @override
  State<CeoMainScreen> createState() => _CeoMainScreenState();
}

class _CeoMainScreenState extends State<CeoMainScreen> {
  static const _menu = ['오늘 현황', '직원 기록', '직원 관리', '공지사항'];

  int _selectedIndex = 0;
  final List<Employee> _employees = loadEmployees();

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _openProfile() => showProfileSheet(
        context,
        name: '김대표',
        role: '대표이사',
        joinDate: '2020.01.01',
        phone: '010-9999-9999',
        email: 'ceo@hnhtech.com',
      );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppSizes.wide;
    final profile = AppIconButton(AppIcons.profile, label: '내 정보', onPressed: _openProfile);
    // Replace with dynamic company name later if needed
    final company = Text('(주) HNH Tech', style: AppText.strong);
    final view = switch (_selectedIndex) {
      0 => CeoHomeView(employees: _employees, onNavigate: _onItemTapped),
      1 => const CeoHistoryView(),
      2 => CeoEmployeeView(
          employees: _employees,
          onDelete: (id) => setState(() => _employees.removeWhere((e) => e.id == id)),
        ),
      _ => const CeoNoticeView(),
    };

    return Scaffold(
      body: SafeArea(
        bottom: wide,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 220,
                    padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: AppColors.line)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(left: 12),
                          child: Align(alignment: Alignment.centerLeft, child: AppLogo(size: 24)),
                        ),
                        const SizedBox(height: 24),
                        for (var i = 0; i < _menu.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: AppNavItem(
                              _menu[i],
                              selected: i == _selectedIndex,
                              alignment: Alignment.centerLeft,
                              onPressed: () => _onItemTapped(i),
                            ),
                          ),
                        const Spacer(),
                        Row(children: [
                          const SizedBox(width: 12),
                          Expanded(child: company),
                          profile,
                        ]),
                      ],
                    ),
                  ),
                  Expanded(child: view),
                ],
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSizes.page, 14, AppSizes.page, 8),
                    child: Row(
                      children: [
                        const AppLogo(),
                        const SizedBox(width: 12),
                        Expanded(child: company),
                        profile,
                      ],
                    ),
                  ),
                  Expanded(child: view),
                ],
              ),
      ),
      bottomNavigationBar: wide
          ? null
          : AppBottomNav(labels: _menu, index: _selectedIndex, onChanged: _onItemTapped),
    );
  }
}
