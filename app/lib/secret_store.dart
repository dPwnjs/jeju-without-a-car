// 로그인 토큰 · 본인 Gemini 키를 폰 보안 저장소(iOS 키체인 · Android Keystore 로 암호화)에 두는 곳.
// 바깥 패키지(flutter_secure_storage)는 여기서만 부릅니다. 컨트롤러는 SecretStore 만 받으므로 테스트에서는 가짜를 넣습니다.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'controllers/auth_controller.dart';

// 이 기기에서만 읽힘(iCloud 키체인으로 다른 기기에 넘어가지 않게). 폰을 잠금 해제한 뒤 한 번이면 읽을 수 있음.
const _storage = FlutterSecureStorage(
  iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
);

final SecretStore deviceSecretStore = SecretStore(
  read: (key) => _storage.read(key: key),
  write: (key, value) => value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value),
);
