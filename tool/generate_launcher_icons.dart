import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

const _canvasSize = 512;
const _densities = {
  'mipmap-mdpi': 48,
  'mipmap-hdpi': 72,
  'mipmap-xhdpi': 96,
  'mipmap-xxhdpi': 144,
  'mipmap-xxxhdpi': 192,
};

void main() {
  final master = _drawPlantCareMark();
  for (final entry in _densities.entries) {
    final size = entry.value;
    final icon = img.copyResize(
      master,
      width: size,
      height: size,
      interpolation: img.Interpolation.cubic,
    );
    final output = File(
      p.join(
        'android',
        'app',
        'src',
        'main',
        'res',
        entry.key,
        'ic_launcher.png',
      ),
    );
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(img.encodePng(icon));
    stdout.writeln('Generated ${output.path} (${size}x$size).');
  }
}

img.Image _drawPlantCareMark() {
  final image = img.Image(width: _canvasSize, height: _canvasSize);
  img.fill(image, color: img.ColorRgba8(239, 247, 232, 255));
  img.fillCircle(
    image,
    x: 256,
    y: 256,
    radius: 204,
    color: img.ColorRgba8(30, 83, 61, 255),
  );

  img.drawLine(
    image,
    x1: 256,
    y1: 355,
    x2: 256,
    y2: 236,
    color: img.ColorRgba8(242, 248, 224, 255),
    thickness: 18,
    antialias: true,
  );
  img.fillPolygon(
    image,
    vertices: [
      img.Point(250, 276),
      img.Point(178, 215),
      img.Point(148, 157),
      img.Point(207, 171),
      img.Point(264, 237),
    ],
    color: img.ColorRgba8(167, 220, 111, 255),
  );
  img.fillPolygon(
    image,
    vertices: [
      img.Point(259, 259),
      img.Point(305, 186),
      img.Point(365, 157),
      img.Point(359, 216),
      img.Point(275, 283),
    ],
    color: img.ColorRgba8(119, 205, 143, 255),
  );
  img.drawLine(
    image,
    x1: 250,
    y1: 273,
    x2: 181,
    y2: 211,
    color: img.ColorRgba8(64, 130, 77, 255),
    thickness: 7,
    antialias: true,
  );
  img.drawLine(
    image,
    x1: 263,
    y1: 259,
    x2: 356,
    y2: 177,
    color: img.ColorRgba8(49, 133, 87, 255),
    thickness: 7,
    antialias: true,
  );
  img.drawLine(
    image,
    x1: 190,
    y1: 352,
    x2: 322,
    y2: 352,
    color: img.ColorRgba8(250, 239, 194, 255),
    thickness: 18,
    antialias: true,
  );
  img.fillPolygon(
    image,
    vertices: [
      img.Point(198, 364),
      img.Point(314, 364),
      img.Point(296, 419),
      img.Point(216, 419),
    ],
    color: img.ColorRgba8(250, 239, 194, 255),
  );
  return image;
}
