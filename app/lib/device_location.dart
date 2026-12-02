// 실제 폰의 위치를 받는 곳. 바깥 패키지(geolocator)는 여기서만 부릅니다.
// 컨트롤러는 Locator 함수만 받으므로 테스트에서는 이 파일 대신 가짜 함수를 넣습니다.
import 'package:geolocator/geolocator.dart';

import 'controllers/location_controller.dart';
import 'models/place.dart';

Future<LatLng> deviceLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) throw const LocationError(LocationProblem.failed);
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    throw const LocationError(LocationProblem.blocked);
  }
  if (permission == LocationPermission.unableToDetermine) throw const LocationError(LocationProblem.unsupported);
  try {
    // web 과 같은 조건: 정확하게, 12초 안에.
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 12)),
    );
    return LatLng(pos.latitude, pos.longitude);
  } catch (_) {
    throw const LocationError(LocationProblem.failed);
  }
}
