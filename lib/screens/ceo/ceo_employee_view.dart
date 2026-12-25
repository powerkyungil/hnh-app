import 'package:flutter/material.dart';
import '../../data/employee.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_parts.dart';

class CeoEmployeeView extends StatefulWidget {
  final List<Employee> employees;
  final ValueChanged<String> onDelete;
  const CeoEmployeeView({super.key, required this.employees, required this.onDelete});

  @override
  State<CeoEmployeeView> createState() => _CeoEmployeeViewState();
}

class _CeoEmployeeViewState extends State<CeoEmployeeView> {
  final TextEditingController _searchController = TextEditingController();
  String? _expandedEmployeeId;

  void _deleteEmployee(String id) => showDeleteDialog(
        context,
        title: '직원 삭제',
        message: '해당 직원을 정말 삭제하시겠습니까?\n삭제 후에는 복구할 수 없습니다.',
        onDelete: () {
          widget.onDelete(id);
          showAppMessage(context, '삭제되었습니다.');
        },
      );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.toLowerCase();
    final filtered = widget.employees.where((e) => e.name.toLowerCase().contains(query)).toList();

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
              ? Center(child: Text('검색 결과가 없습니다.', style: AppText.caption))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(AppSizes.page, 0, AppSizes.page, 28),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final emp = filtered[index];
                    final isExpanded = _expandedEmployeeId == emp.id;
                    return AppExpandable(
                      title: emp.name,
                      subtitle: emp.team,
                      expanded: isExpanded,
                      onToggle: () => setState(() {
                        _expandedEmployeeId = isExpanded ? null : emp.id;
                      }),
                      onDelete: () => _deleteEmployee(emp.id),
                      details: [
                        AppInfoRow('이름', emp.name),
                        AppInfoRow('부서(포지션)', emp.team),
                        AppInfoRow('직급', emp.rank),
                        AppInfoRow('입사일', emp.joinDate),
                        AppInfoRow('연락처', emp.phone),
                        AppInfoRow('이메일', emp.email),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}
