import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plantcare_ai/ai/quality/image_quality_analyzer.dart';

void main() {
  test(
    'accepts a visually clear image below the former minimum dimensions',
    () {
      final image = img.Image(width: 96, height: 96);
      final random = Random(42);

      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          image.setPixelRgba(
            x,
            y,
            12 + random.nextInt(45),
            100 + random.nextInt(120),
            4 + random.nextInt(30),
            255,
          );
        }
      }

      final report = const ImageQualityAnalyzer().analyzeBytes(
        img.encodePng(image),
      );

      expect(report.width, 96);
      expect(report.height, 96);
      expect(report.isAcceptable, isTrue);
    },
  );
}
