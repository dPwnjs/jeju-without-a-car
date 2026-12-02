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
    // 정확하게, 30초 안에. (web 은 12초)
    // 안드로이드는 이 시간 안에 "위치 정확도를 켜 주세요" 구글 창을 띄우는데, 그 창을 읽는 시간도 여기에 들어갑니다.
    // 에뮬레이터에서 12초로 두었더니 창을 읽는 사이 시간이 다 되어 "Couldn't get your location" 이 떴습니다.
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 30)),
    );
    return LatLng(pos.latitude, pos.longitude);
  } catch (_) {
    throw const LocationError(LocationProblem.failed);
  }
}
