import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../errors/app_exception.dart';

/// Publisher key trusted by this app build.
///
/// Keys are stored as base64-encoded big-endian integers to avoid ASN.1
/// parsing complexity. This is a deliberately small, auditable format.
class TrustedPublisher {
  const TrustedPublisher({
    required this.id,
    required this.name,
    required this.keyId,
    required this.modulusBase64,
    required this.exponentBase64,
  });

  final String id;
  final String name;
  final String keyId;
  final String modulusBase64;
  final String exponentBase64;

  factory TrustedPublisher.fromJson(Map<String, dynamic> json) {
    return TrustedPublisher(
      id: json['id'] as String,
      name: json['name'] as String,
      keyId: json['key_id'] as String,
      modulusBase64: json['modulus'] as String,
      exponentBase64: json['exponent'] as String,
    );
  }
}

/// Signature metadata shipped with a module package (`signature.json`).
class SignatureEnvelope {
  const SignatureEnvelope({
    required this.publisherId,
    required this.keyId,
    required this.algorithm,
    required this.signatureBase64,
    required this.signedFile,
  });

  final String publisherId;
  final String keyId;
  final String algorithm;
  final String signatureBase64;
  final String signedFile;

  factory SignatureEnvelope.fromJson(Map<String, dynamic> json) {
    String require(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw AppException(AppErrorCodes.validation, 'signature.json: "$key" wajib diisi');
      }
      return value;
    }

    return SignatureEnvelope(
      publisherId: require('publisher_id'),
      keyId: require('key_id'),
      algorithm: require('algorithm'),
      signatureBase64: require('signature'),
      signedFile: require('signed_file'),
    );
  }
}

class SignatureResult {
  const SignatureResult({
    required this.verified,
    required this.publisherName,
    this.reason,
  });

  final bool verified;
  final String publisherName;
  final String? reason;

  static const SignatureResult unsigned = SignatureResult(
    verified: false,
    publisherName: 'Tidak ditandatangani',
    reason: 'Paket tidak memiliki signature.json',
  );
}

/// Verifies RSA-SHA256 signatures over the raw `manifest.json` bytes.
class ModuleSignatureVerifier {
  ModuleSignatureVerifier(this.trustedPublishers);

  final Map<String, TrustedPublisher> trustedPublishers;

  static ModuleSignatureVerifier fromJsonString(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! List) {
      throw AppException(AppErrorCodes.validation, 'trusted_publishers harus berupa array');
    }
    final map = <String, TrustedPublisher>{};
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      final publisher = TrustedPublisher.fromJson(entry);
      map[publisher.id] = publisher;
    }
    return ModuleSignatureVerifier(map);
  }

  SignatureResult verify({
    required Uint8List manifestBytes,
    required SignatureEnvelope? envelope,
  }) {
    if (envelope == null) return SignatureResult.unsigned;
    if (envelope.algorithm.toUpperCase() != 'RSA-SHA256') {
      return SignatureResult(
        verified: false,
        publisherName: envelope.publisherId,
        reason: 'Algoritma tidak didukung: ${envelope.algorithm}',
      );
    }
    if (envelope.signedFile != 'manifest.json') {
      return SignatureResult(
        verified: false,
        publisherName: envelope.publisherId,
        reason: 'Signature tidak menandatangani manifest.json',
      );
    }
    final publisher = trustedPublishers[envelope.publisherId];
    if (publisher == null) {
      return SignatureResult(
        verified: false,
        publisherName: envelope.publisherId,
        reason: 'Penerbit tidak ada di daftar tepercaya',
      );
    }
    if (publisher.keyId != envelope.keyId) {
      return SignatureResult(
        verified: false,
        publisherName: publisher.name,
        reason: 'Key ID tidak cocok',
      );
    }

    try {
      final modulus = _bigIntFromBase64(publisher.modulusBase64);
      final exponent = _bigIntFromBase64(publisher.exponentBase64);
      final publicKey = RSAPublicKey(modulus, exponent);
      final signatureBytes = base64Decode(envelope.signatureBase64);
      final signer = RSASigner(SHA256Digest(), '0609608648016503040201');
      signer.init(false, PublicKeyParameter<RSAPublicKey>(publicKey));
      final ok = signer.verifySignature(manifestBytes, RSASignature(signatureBytes));
      return SignatureResult(
        verified: ok,
        publisherName: publisher.name,
        reason: ok ? null : 'Tanda tangan tidak cocok dengan isi manifest',
      );
    } catch (error) {
      return SignatureResult(
        verified: false,
        publisherName: publisher.name,
        reason: 'Gagal memverifikasi tanda tangan: $error',
      );
    }
  }

  static BigInt _bigIntFromBase64(String value) {
    final bytes = base64Decode(value);
    var result = BigInt.zero;
    for (final byte in bytes) {
      result = (result << 8) | BigInt.from(byte);
    }
    return result;
  }
}

/// Helper for tooling/tests: encode a BigInt as base64 big-endian bytes.
String base64BigInt(BigInt value) {
  var hex = value.toRadixString(16);
  if (hex.length.isOdd) hex = '0$hex';
  final bytes = <int>[];
  for (var i = 0; i < hex.length; i += 2) {
    bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
  }
  return base64Encode(bytes);
}
