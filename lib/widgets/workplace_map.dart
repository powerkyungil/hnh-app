import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' as kakao;
import '../data/location.dart';
import '../theme/tokens.dart';

/// 카카오 네이티브 앱 키. `tool/build-apk.sh`가 넣어 준다. 없으면 지도를 보여주지 않는다.
const _key = String.fromEnvironment('KAKAO_KEY');

final bool _isSupported =
    _key.isNotEmpty &&
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

/// 회사 위치, 출근할 수 있는 범위, 내 위치를 보여주는 지도
///
/// 지도를 쓸 수 없으면 자리를 차지하지 않는다. 거리 같은 중요한 정보는 지도 밖에 글로도 보여줘야 한다.
class WorkplaceMap extends StatefulWidget {
  final Workplace workplace;
  final CurrentLocation? me;

  /// 있으면 지도를 움직여 회사 위치를 고칠 수 있다. 화면 가운데가 회사 위치가 된다.
  final void Function(double latitude, double longitude)? onMoved;

  const WorkplaceMap({super.key, required this.workplace, this.me, this.onMoved});

  @override
  State<WorkplaceMap> createState() => _WorkplaceMapState();
}

class _WorkplaceMapState extends State<WorkplaceMap> {
  static final Future<void> _ready = kakao.KakaoMapSdk.instance.initialize(_key);

  kakao.KakaoMapController? _controller;
  kakao.Polygon? _area;
  kakao.Poi? _company;
  kakao.Poi? _me;
  bool _failed = false;

  /// 그리기 요청이 겹치지 않도록 차례대로 처리한다.
  Future<void> _drawing = Future.value();

  /// 사용자가 지도를 움직여 정한 위치. 이때는 거리가 바뀔 때만 지도를 다시 맞춘다.
  (double, double)? _movedTo;
  int? _shownRadius;

  /// 인터넷이 안 되면 지도가 오류 없이 빈 채로 남아서, 기다릴 시간을 정해 둔다.
  Timer? _timeout;

  @override
  void initState() {
    super.initState();
    if (_isSupported) _timeout = Timer(const Duration(seconds: 10), () => _fail('시간 초과'));
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(WorkplaceMap old) {
    super.didUpdateWidget(old);
    if (old.workplace != widget.workplace || old.me != widget.me) _draw();
  }

  void _fail(Object error) {
    debugPrint('지도를 보여주지 못했습니다: $error');
    if (mounted) setState(() => _failed = true);
  }

  void _draw() => _drawing = _drawing.then((_) => _drawNow()).catchError(_fail);

  Future<void> _drawNow() async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final place = widget.workplace;
    final me = widget.me;
    final center = kakao.LatLng(place.latitude, place.longitude);
    final edge = _circle(place);

    await _area?.remove();
    _area = await controller.shapeLayer.addPolygonShape(
      kakao.MapPoint(edge),
      kakao.PolygonStyle(
        AppColors.work.withValues(alpha: 0.45),
        strokeWidth: 2,
        strokeColor: AppColors.ink,
      ),
    );
    if (widget.onMoved == null) {
      await _company?.remove();
      _company = await controller.labelLayer.addPoi(center, style: await _markerStyle(AppColors.work, 26));
    }
    await _me?.remove();
    _me = me == null
        ? null
        : await controller.labelLayer.addPoi(
            kakao.LatLng(me.latitude, me.longitude),
            style: await _markerStyle(AppColors.select, 20),
          );

    if (_movedTo == (place.latitude, place.longitude) && _shownRadius == place.radius) return;
    _shownRadius = place.radius;
    await controller.moveCamera(
      kakao.CameraUpdate.fitMapPoints(
        // 회사 위치를 고칠 때는 회사가 가운데 있어야 한다.
        [...edge, if (me != null && widget.onMoved == null) kakao.LatLng(me.latitude, me.longitude)],
        padding: 40,
      ),
    );
  }

  /// 반지름이 미터 단위인 원
  static List<kakao.LatLng> _circle(Workplace place) {
    const metersPerDegree = 111195;
    final latitude = place.radius / metersPerDegree;
    final longitude = latitude / cos(place.latitude * pi / 180);
    return [
      for (var i = 0; i <= 72; i++)
        kakao.LatLng(
          place.latitude + latitude * sin(i * pi / 36),
          place.longitude + longitude * cos(i * pi / 36),
        ),
    ];
  }

  static Future<kakao.PoiStyle> _markerStyle(Color color, double size) async => kakao.PoiStyle(
    anchor: const kakao.KPoint(0.5, 0.5),
    icon: await kakao.KImage.fromWidget(MapMarker(color: color, size: size), Size.square(size)),
  );

  @override
  Widget build(BuildContext context) {
    if (!_isSupported || _failed) return const SizedBox.shrink();
    final place = widget.workplace;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 260,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppSizes.panelRadius),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.panelRadius),
              border: Border.all(color: AppColors.line),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                FutureBuilder(
                  future: _ready,
                  builder: (context, snapshot) => snapshot.connectionState != ConnectionState.done
                      ? const SizedBox.shrink()
                      : kakao.KakaoMap(
                          option: kakao.KakaoMapOption(
                            position: kakao.LatLng(place.latitude, place.longitude),
                            zoomLevel: 16,
                          ),
                          onMapError: _fail,
                          onMapReady: (controller) {
                            _timeout?.cancel();
                            _controller = controller;
                            controller.setGesture(kakao.GestureType.rotate, false);
                            controller.setGesture(kakao.GestureType.tilt, false);
                            _draw();
                          },
                          onCameraMoveEnd: (position, gesture) {
                            if (gesture == kakao.GestureType.unknown || !mounted) return;
                            final to = position.position;
                            _movedTo = (to.latitude, to.longitude);
                            widget.onMoved?.call(to.latitude, to.longitude);
                          },
                        ),
                ),
                if (widget.onMoved != null)
                  const IgnorePointer(child: MapMarker(color: AppColors.work, size: 26)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const MapMarker(color: AppColors.work, size: 14),
              const SizedBox(width: 6),
              Text('회사', style: AppText.caption),
              if (widget.me != null) ...[
                const SizedBox(width: 16),
                const MapMarker(color: AppColors.select, size: 14),
                const SizedBox(width: 6),
                Text('내 위치', style: AppText.caption),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class MapMarker extends StatelessWidget {
  final Color color;
  final double size;
  const MapMarker({super.key, required this.color, required this.size});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.ink, width: size / 8),
    ),
  );
}
