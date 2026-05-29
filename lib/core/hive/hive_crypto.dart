import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

/// Hive 暗号化キーを端末のセキュアストレージに保持
class HiveCrypto {
  HiveCrypto._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyName = 'nukkitok_hive_aes_key';

  static Future<List<int>> encryptionKey() async {
    final encoded = await _storage.read(key: _keyName);
    if (encoded != null && encoded.isNotEmpty) {
      return base64Decode(encoded);
    }

    final key = Hive.generateSecureKey();
    await _storage.write(key: _keyName, value: base64Encode(key));
    return key;
  }

  static Future<Box<T>> openEncryptedBox<T>(String name) async {
    final key = await encryptionKey();
    final cipher = HiveAesCipher(key);
    try {
      return await Hive.openBox<T>(name, encryptionCipher: cipher);
    } catch (_) {
      await Hive.deleteBoxFromDisk(name);
      return Hive.openBox<T>(name, encryptionCipher: cipher);
    }
  }
}
