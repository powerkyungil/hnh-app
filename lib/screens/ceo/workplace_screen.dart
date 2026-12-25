import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/location.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/workplace_map.dart';

/// 직원이 출근할 수 있는 위치와 거리 설정
class WorkplaceScreen extends StatefulWidget {
  const WorkplaceScreen({super.key});

  @override
  State<WorkplaceScreen> createState() => _WorkplaceScreenState();
}

class _WorkplaceScreenState extends State<WorkplaceScreen> {
  static const _distances = [50, 100, 200, 300, 500, 1000];

  /// 아직 저장하지 않은 값
  ({double latitude, double longitude})? _place;
  String? _hint;
  int? _radius;
  bool _isBusy = false;

  Future<void> _run(Future<void> Function(Api api) action) async {
    setState(() => _isBusy = true);
    try {
      await action(ApiScope.of(context));
    } catch (error) {
      if (mounted) showAppMessage(context, errorText(error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _find() => _run((api) async {
        final found = await api.locate();
        if (!mounted) return;
        if (found.accuracy > 100) {
          return showAppMessage(context, "위치가 정확하지 않아요. '정확한 위치'를 켜고 다시 시도해주세요.");
        }
        setState(() {
          _place = (latitude: found.latitude, longitude: found.longitude);
          _hint = '현재 위치를 찾았어요. 오차는 약 ${found.accuracy.ceil()}m예요.';
        });
      });

  Future<void> _save(Workplace? workplace) => _run((api) async {
        await api.setWorkplace(workplace);
        if (!mounted) return;
        showAppMessage(context, workplace == null ? '위치 제한을 껐어요.' : '출근 위치를 저장했어요.');
        Navigator.pop(context);
      });

  @override
  Widget build(BuildContext context) => FormScaffold(
        title: '출근 위치',
        body: AppLoader<Workplace?>(
          load: (api) async => (await api.company()).workplace,
          builder: (context, saved, _) => _content(saved),
        ),
      );

  Widget _content(Workplace? saved) {
    final place = _place;
    final radius = _radius ?? saved?.radius ?? 100;
    final Workplace? next = place != null
        ? (latitude: place.latitude, longitude: place.longitude, radius: radius)
        : saved == null
            ? null
            : (latitude: saved.latitude, longitude: saved.longitude, radius: radius);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSizes.page, 12, AppSizes.page, 24),
      children: [
        Text('직원이 회사 근처에 있을 때만 출근할 수 있게 해요. 퇴근은 어디서나 할 수 있어요.', style: AppText.body),
        const SizedBox(height: 24),
        Text('회사 위치', style: AppText.heading),
        const SizedBox(height: 6),
        Text(
          _hint ??
              (saved != null
                  ? '회사 위치가 정해져 있어요.'
                  : '아직 정하지 않아서 어디서나 출근할 수 있어요.'),
          style: AppText.body,
        ),
        const SizedBox(height: 12),
        if (next != null)
          WorkplaceMap(
            workplace: next,
            onMoved: (latitude, longitude) => setState(() {
              _place = (latitude: latitude, longitude: longitude);
              _hint = '지도 가운데를 회사로 정했어요. 저장하면 적용돼요.';
            }),
          ),
        AppButton(next == null ? '현재 위치를 회사로 지정' : '현재 위치로 옮기기', large: true, onPressed: _isBusy ? null : _find),
        const SizedBox(height: 8),
        Text('회사 안에서 누르거나, 지도를 움직여 동그라미를 회사에 맞춰주세요.', style: AppText.caption),
        const SizedBox(height: 24),
        Text('출근할 수 있는 거리', style: AppText.heading),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final distance in {..._distances, radius}.toList()..sort())
              AppPressable(
                onPressed: _isBusy ? null : () => setState(() => _radius = distance),
                selected: distance == radius,
                strong: distance == radius,
                shadow: distance == radius,
                color: distance == radius ? AppColors.select : AppColors.panel,
                child: Text('${distance}m', style: AppText.button),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text('건물 안에서는 위치가 수십 m 어긋날 수 있어서 100m 이상을 권해요.', style: AppText.caption),
        const SizedBox(height: 28),
        AppButton.primary(
          _isBusy ? '처리 중…' : '저장하기',
          onPressed: _isBusy || next == null || next == saved ? null : () => _save(next),
        ),
        if (saved != null) ...[
          const SizedBox(height: 12),
          AppButton(
            '위치 제한 끄기',
            large: true,
            color: AppColors.absent,
            onPressed: _isBusy ? null : () => _save(null),
          ),
        ],
      ],
    );
  }
}
