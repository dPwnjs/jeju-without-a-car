import 'package:flutter/foundation.dart';

/// 화면이 닫힌 뒤(dispose)에 늦게 도착한 서버 응답이 알림을 보내도 오류가 나지 않게 하는 믹스인.
/// 컨트롤러는 서버 응답을 `await` 한 뒤 값을 바꾸는데, 그 사이 사용자가 화면을 떠났을 수 있기 때문입니다.
mixin SafeNotifier on ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
