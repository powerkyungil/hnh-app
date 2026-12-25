import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/employee.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';

class CeoEmployeeView extends StatefulWidget {
  const CeoEmployeeView({super.key});

  @override
  State<CeoEmployeeView> createState() => _CeoEmployeeViewState();
}

class _CeoEmployeeViewState extends State<CeoEmployeeView> {
  final TextEditingController _searchController = TextEditingController();
  int? _expandedEmployeeId;

  void _deleteEmployee(EmployeeInfo employee, Future<void> Function() reload) => showDeleteDialog(
        context,
        title: '직원 삭제',
        message: '${employee.name} 직원을 정말 삭제하시겠습니까?\n바로 로그인할 수 없게 되며, 삭제 후에는 복구할 수 없습니다.',
        onDelete: () async {
          String message = '삭제되었습니다.';
          try {
            await ApiScope.of(context).removeEmployee(employee.id);
          } catch (error) {
            message = errorText(error);
          }
          await reload();
          if (mounted) showAppMessage(context, message);
        },
      );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppLoader<List<EmployeeInfo>>(
        load: (api) => api.employees(),
        builder: _content,
      );

  Widget _content(BuildContext context, List<EmployeeInfo> employees, Future<void> Function() reload) {
    final query = _searchController.text.toLowerCase();
    final filtered = employees.where((e) => e.name.toLowerCase().contains(query)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.page, 16, AppSizes.page, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text('직원 관리', style: AppText.title)),
              const SizedBox(height: 14),
              AppField(
                label: '직원 검색',
                hint: '직원명(닉네임) 검색',
                icon: AppIcons.search,
                controller: _searchController,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(employees.isEmpty ? '아직 가입한 직원이 없어요' : '검색 결과가 없습니다.', style: AppText.caption))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(AppSizes.page, 0, AppSizes.page, 28),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final emp = filtered[index];
                    final isExpanded = _expandedEmployeeId == emp.id;
                    return AppExpandable(
                      title: emp.name,
                      subtitle: emp.phone,
                      monoSubtitle: true,
                      expanded: isExpanded,
                      onToggle: () => setState(() {
                        _expandedEmployeeId = isExpanded ? null : emp.id;
                      }),
                      onDelete: () => _deleteEmployee(emp, reload),
                      details: [
                        AppInfoRow('이름', emp.name),
                        AppInfoRow('가입일', emp.joinedOn),
                        AppInfoRow('연락처', emp.phone),
                        AppInfoRow('이메일', emp.email ?? '-'),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}
