import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/profile_sheet.dart';
import '../notice_view.dart';
import 'ceo_employee_view.dart';
import 'ceo_history_view.dart';
import 'ceo_home_view.dart';
import 'ceo_request_view.dart';

class CeoMainScreen extends StatefulWidget {
  const CeoMainScreen({super.key});

  @override
  State<CeoMainScreen> createState() => _CeoMainScreenState();
}

class _CeoMainScreenState extends State<CeoMainScreen> {
  static const _menu = ['오늘 현황', '직원 기록', '직원 관리', '직원 신청', '공지사항'];

  /// 휴대폰 아래쪽 메뉴는 좁아서 짧게 쓴다.
  static const _shortMenu = ['현황', '기록', '직원', '신청', '공지'];

  int _selectedIndex = 0;
  late final String _companyName = ApiScope.of(context).user!.company;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppSizes.wide;
    final profile = AppIconButton(
      AppIcons.profile,
      label: '내 정보',
      onPressed: () => showProfileSheet(context),
    );
    final company = Text(_companyName, style: AppText.strong);
    final view = switch (_selectedIndex) {
      0 => CeoHomeView(onNavigate: _onItemTapped),
      1 => const CeoHistoryView(),
      2 => const CeoEmployeeView(),
      3 => const CeoRequestView(),
      _ => const NoticeView(canEdit: true),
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
          : AppBottomNav(labels: _shortMenu, index: _selectedIndex, onChanged: _onItemTapped),
    );
  }
}
