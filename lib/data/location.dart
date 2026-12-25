import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'api.dart';

/// 현재 위치와 오차(m)
typedef CurrentLocation = ({double latitude, double longitude, double accuracy});

/// 회사 위치와 출근할 수 있는 거리(m)
typedef Workplace = ({double latitude, double longitude, int radius});

ApiException _problem(String message) => ApiException('LOCATION', message);

/// 현재 위치를 한 번 확인한다. 실패하면 이유를 담은 [ApiException]을 던진다.
Future<CurrentLocation> findCurrentLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw _problem('휴대폰의 위치 기능을 켜고 다시 시도해주세요.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.deniedForever) {
      throw _problem('휴대폰 설정의 앱 권한에서 위치를 허용해주세요.');
    }
    if (permission == LocationPermission.denied) throw _problem('위치 권한을 허용해야 해요.');
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (position.isMocked) throw _problem('가짜 위치 앱을 끄고 다시 시도해주세요.');
    return (latitude: position.latitude, longitude: position.longitude, accuracy: position.accuracy);
  } on ApiException {
    rethrow;
  } catch (_) {
    throw _problem('현재 위치를 찾지 못했어요. 창가나 밖에서 다시 시도해주세요.');
  }
}

/// 앱에서 미리 보여주는 안내. 서버도 같은 기준으로 다시 확인한다.
({bool isNear, String message}) checkDistance(Workplace place, CurrentLocation me) {
  if (me.accuracy > max(place.radius, 100)) {
    return (isNear: false, message: "위치가 정확하지 않아요. 휴대폰에서 '정확한 위치'를 켜고 다시 확인해주세요.");
  }
  final distance = Geolocator.distanceBetween(place.latitude, place.longitude, me.latitude, me.longitude);
  final text = distance < 1000 ? '${distance.ceil()}m' : '${(distance / 1000).toStringAsFixed(1)}km';
  return distance <= place.radius
      ? (isNear: true, message: '회사에서 약 $text 거리예요. 출근할 수 있어요.')
      : (isNear: false, message: '회사에서 약 $text 떨어져 있어요. ${place.radius}m 안에서 출근할 수 있어요.');
}
