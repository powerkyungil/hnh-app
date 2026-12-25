import 'dart:async';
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
