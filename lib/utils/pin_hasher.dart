import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// PIN 哈希版本。后续如需升级算法，递增版本并在迁移逻辑中处理。
const int pinHashVersion = 1;

/// PBKDF2-HMAC-SHA256 迭代次数。
const int pinHashIterations = 100000;

/// 生成随机盐（默认 16 字节）。
List<int> generatePinSalt({int length = 16}) {
  final random = Random.secure();
  return List<int>.generate(length, (_) => random.nextInt(256));
}

/// 同步派生 32 字节哈希，便于测试与隔离区调用。
List<int> derivePinHashSync(
  String pin,
  List<int> salt, {
  int iterations = pinHashIterations,
}) {
  if (iterations < 1) {
    throw ArgumentError.value(iterations, 'iterations', '必须大于 0');
  }
  final hmac = Hmac(sha256, utf8.encode(pin));
  // PBKDF2 单块：salt || INT_32_BE(1)
  final blockSalt = Uint8List(salt.length + 4)
    ..setRange(0, salt.length, salt)
    ..[salt.length] = 0
    ..[salt.length + 1] = 0
    ..[salt.length + 2] = 0
    ..[salt.length + 3] = 1;

  var u = hmac.convert(blockSalt).bytes;
  final result = List<int>.from(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= u[j];
    }
  }
  return result;
}

/// 在隔离区派生哈希，避免 10 万次 HMAC 阻塞 UI。
Future<List<int>> derivePinHash(
  String pin,
  List<int> salt, {
  int iterations = pinHashIterations,
}) {
  return compute(_derivePinHashEntry, <String, Object?>{
    'pin': pin,
    'salt': salt,
    'iterations': iterations,
  });
}

List<int> _derivePinHashEntry(Map<String, Object?> args) {
  return derivePinHashSync(
    args['pin'] as String,
    (args['salt'] as List).cast<int>(),
    iterations: args['iterations'] as int,
  );
}

/// 常量时间比较，避免逐字节短路带来的时间侧信道。
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}
