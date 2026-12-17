import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Result of a lightweight on-device image quality check.
///
/// This is not a medical/diagnostic guarantee; it only catches obvious capture
/// problems (too dark/bright, very low contrast, very blurry).
class ImageQualityReport {
  const ImageQualityReport({
    required this.isAcceptable,
    required this.issues,
    required this.warnings,
    required this.width,
    required this.height,
    required this.brightness,
    required this.contrast,
    required this.blurVariance,
  });

  final bool isAcceptable;
  final List<String> issues;
  final List<String> warnings;
  final int width;
  final int height;
  final double brightness; // 0-255
  final double contrast; // stddev-ish 0-255
  final double blurVariance; // Laplacian variance proxy

  String get summary {
    if (issues.isNotEmpty) return issues.first;
    if (warnings.isNotEmpty) return warnings.first;
    return 'Kualitas foto cukup untuk dianalisis.';
  }
}

class ImageQualityAnalyzer {
  const ImageQualityAnalyzer();

  static const double minBrightness = 35;
  static const double maxBrightness = 220;
  static const double minContrast = 18;
  static const double minBlurVariance = 60;

  ImageQualityReport analyzeBytes(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return const ImageQualityReport(
        isAcceptable: false,
        issues: ['Foto tidak dapat dibaca. Coba ambil ulang gambar.'],
        warnings: [],
        width: 0,
        height: 0,
        brightness: 0,
        contrast: 0,
        blurVariance: 0,
      );
    }

    final width = decoded.width;
    final height = decoded.height;
    final issues = <String>[];
    final warnings = <String>[];

    // Downsample for cheap statistics.
    final sample = img.copyResize(
      decoded,
      width: decoded.width > 256 ? 256 : decoded.width,
      interpolation: img.Interpolation.average,
    );

    final lumas = <double>[];
    for (final pixel in sample) {
      final luma = pixel.r * 0.299 + pixel.g * 0.587 + pixel.b * 0.114;
      lumas.add(luma.toDouble());
    }

    final brightness = lumas.isEmpty
        ? 0.0
        : lumas.reduce((a, b) => a + b) / lumas.length;
    var variance = 0.0;
    for (final l in lumas) {
      final d = l - brightness;
      variance += d * d;
    }
    variance = lumas.isEmpty ? 0.0 : variance / lumas.length;
    final contrast = variance <= 0 ? 0.0 : _sqrt(variance);

    final blurVariance = _laplacianVariance(sample);

    if (brightness < minBrightness) {
      issues.add('Foto terlalu gelap. Ambil foto di tempat yang lebih terang.');
    } else if (brightness > maxBrightness) {
      issues.add('Foto terlalu terang/silau. Hindari cahaya berlebih.');
    } else if (brightness < 55 || brightness > 200) {
      warnings.add('Pencahayaan foto kurang ideal; hasil bisa kurang akurat.');
    }

    if (contrast < minContrast) {
      issues.add(
        'Kontras foto rendah. Pastikan daun terlihat jelas dan fokus.',
      );
    } else if (contrast < 28) {
      warnings.add('Kontras foto agak rendah.');
    }

    if (blurVariance < minBlurVariance) {
      issues.add(
        'Foto tampak buram. Pegang kamera stabil dan fokuskan pada daun/gejala.',
      );
    } else if (blurVariance < 120) {
      warnings.add('Foto mungkin agak buram.');
    }

    // Simple green-presence hint (not a plant detector).
    var greenish = 0;
    for (final pixel in sample) {
      if (pixel.g > pixel.r + 8 && pixel.g > pixel.b + 8) greenish++;
    }
    final greenRatio = lumas.isEmpty ? 0.0 : greenish / lumas.length;
    if (greenRatio < 0.05 && brightness > 20 && brightness < 235) {
      warnings.add(
        'Area tanaman/daun tidak jelas terdeteksi. Pastikan objek tanaman memenuhi frame.',
      );
    }

    return ImageQualityReport(
      isAcceptable: issues.isEmpty,
      issues: issues,
      warnings: warnings,
      width: width,
      height: height,
      brightness: brightness,
      contrast: contrast,
      blurVariance: blurVariance,
    );
  }

  // Cheap Laplacian variance on grayscale sample.
  double _laplacianVariance(img.Image image) {
    final gray = img.grayscale(image);
    final w = gray.width;
    final h = gray.height;
    if (w < 3 || h < 3) return 0;
    final values = <double>[];
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final c = gray.getPixel(x, y).r.toDouble();
        final lap =
            (gray.getPixel(x - 1, y).r.toDouble() +
                    gray.getPixel(x + 1, y).r.toDouble() +
                    gray.getPixel(x, y - 1).r.toDouble() +
                    gray.getPixel(x, y + 1).r.toDouble() -
                    4 * c)
                .abs();
        values.add(lap);
      }
    }
    if (values.isEmpty) return 0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    var v = 0.0;
    for (final n in values) {
      final d = n - mean;
      v += d * d;
    }
    return v / values.length;
  }

  double _sqrt(double value) {
    if (value <= 0) return 0;
    var x = value;
    for (var i = 0; i < 12; i++) {
      x = 0.5 * (x + value / x);
    }
    return x;
  }
}
