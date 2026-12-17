import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../modules/manifest/module_manifest.dart';

/// Preprocesses an image according to a module's declared input spec.
///
/// This is used by real inference engines. The mock engine does not need it,
/// but the contract is implemented now so a future TFLite engine can plug in.
class PreprocessedImage {
  const PreprocessedImage({
    required this.tensor,
    required this.width,
    required this.height,
    required this.channels,
  });

  /// Flattened HWC float tensor.
  final Float32List tensor;
  final int width;
  final int height;
  final int channels;
}

class ImagePreprocessor {
  const ImagePreprocessor();

  PreprocessedImage preprocess(Uint8List bytes, ModuleInputSpec spec) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('Gambar tidak dapat didekode.');
    }
    final resized = img.copyResize(
      decoded,
      width: spec.width,
      height: spec.height,
      interpolation: img.Interpolation.linear,
    );

    final channels = spec.channels;
    final tensor = Float32List(spec.width * spec.height * channels);
    var i = 0;
    for (final pixel in resized) {
      final values = _ordered(pixel, spec.colorOrder);
      for (var c = 0; c < channels; c++) {
        var v = c < values.length ? values[c] : 0.0;
        v = _normalize(v, c, spec);
        tensor[i++] = v;
      }
    }
    return PreprocessedImage(
      tensor: tensor,
      width: spec.width,
      height: spec.height,
      channels: channels,
    );
  }

  List<double> _ordered(img.Pixel pixel, String colorOrder) {
    final r = pixel.r.toDouble();
    final g = pixel.g.toDouble();
    final b = pixel.b.toDouble();
    switch (colorOrder.toLowerCase()) {
      case 'bgr':
        return [b, g, r];
      case 'rgb':
      default:
        return [r, g, b];
    }
  }

  double _normalize(double value, int channel, ModuleInputSpec spec) {
    switch (spec.normalization.toLowerCase()) {
      case 'imagenet':
        final mean = channel < spec.mean.length ? spec.mean[channel] : 0.0;
        final std = channel < spec.std.length ? spec.std[channel] : 1.0;
        final denom = std == 0 ? 1.0 : std;
        return (value / 255.0 - mean) / denom;
      case 'none':
        return value;
      case 'unit':
      default:
        return value / 255.0;
    }
  }
}
