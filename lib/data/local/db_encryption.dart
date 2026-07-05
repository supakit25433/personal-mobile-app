import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _keyStorageKey = 'db_encryption_key';

Future<String> getOrCreateDbEncryptionKey() async {
  const storage = FlutterSecureStorage();
  String? key = await storage.read(key: _keyStorageKey);
  if (key == null) {
    key = _generateRandomHexKey(32);
    await storage.write(key: _keyStorageKey, value: key);
  }
  return key;
}

String _generateRandomHexKey(int byteLength) {
  final random = Random.secure();
  final bytes = List<int>.generate(byteLength, (_) => random.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
