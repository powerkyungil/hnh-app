import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/location.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/workplace_map.dart';

/// 회사와의 거리를 보여주고, 범위 안이면 확인한 위치를 돌려준다. 최종 판단은 서버가 한다.
Future<CurrentLocation?> showCheckInSheet(BuildContext context, Workplace workplace) =>
    showModalBottomSheet<CurrentLocation>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CheckInSheet(workplace),
    );

class _CheckInSheet extends StatefulWidget {
  final Workplace workplace;
  const _CheckInSheet(this.workplace);

  @override
  State<_CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<_CheckInSheet> {
  CurrentLocation? _me;
  String? _problem;
  bool _isFinding = false;

  @override
  void initState() {
    super.initState();
    _find();
  }

  Future<void> _find() async {
    setState(() {
      _isFinding = true;
      _problem = null;
    });
    try {
      final me = await ApiScope.of(context).locate();
      if (mounted) setState(() => _me = me);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _me = null;
        _problem = errorText(error);
      });
    } finally {
      if (mounted) setState(() => _isFinding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    final check = me == null ? null : checkDistance(widget.workplace, me);
    final canCheckIn = !_isFinding && (check?.isNear ?? false);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('지금 출근할까요?', style: AppText.title.copyWith(fontSize: 22)),
            const SizedBox(height: 12),
            WorkplaceMap(workplace: widget.workplace, me: me),
            Semantics(
              liveRegion: true,
              child: Text(
                _isFinding ? '현재 위치를 확인하고 있어요…' : _problem ?? check!.message,
                style: AppText.strong,
              ),
            ),
            const SizedBox(height: 4),
            Text('위치는 거리를 확인할 때만 쓰고 저장하지 않아요.', style: AppText.caption),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: AppButton('취소', large: true, onPressed: () => Navigator.pop(context)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: canCheckIn
                      ? AppButton.primary('출근하기', onPressed: () => Navigator.pop(context, me))
                      : AppButton.primary(
                          _isFinding ? '확인 중…' : '다시 확인',
                          color: AppColors.select,
                          onPressed: _isFinding ? null : _find,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
