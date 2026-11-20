import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  final iconFile = File('assets/icons/app_icon.png');
  if (!iconFile.existsSync()) {
    print('Icon file not found');
    return;
  }

  final iconBytes = iconFile.readAsBytesSync();
  final image = img.decodeImage(iconBytes);
  if (image == null) {
    print('Failed to decode icon');
    return;
  }

  // 1. Gerar Ícone 512x512
  final icon512 = img.copyResize(image, width: 512, height: 512, interpolation: img.Interpolation.linear);
  File('play_store_assets/icon_512x512.png').writeAsBytesSync(img.encodePng(icon512));
  print('icon_512x512.png created');

  // 2. Gerar Imagem de Destaque 1024x500 (Feature Graphic)
  // Fundo moderno com gradiente e o logo centralizado
  final feature = img.Image(width: 1024, height: 500);
  
  // Preencher com um fundo escuro elegante condizente com o app (#1E1E1E a #2D2D2D)
  for (int y = 0; y < 500; y++) {
    final v = 28 + (y * 18 ~/ 500);
    final color = img.ColorRgba8(v, v + 2, v + 6, 255);
    for (int x = 0; x < 1024; x++) {
      feature.setPixel(x, y, color);
    }
  }

  // Redimensionar logo para 300x300 e centralizar
  final logo300 = img.copyResize(image, width: 300, height: 300, interpolation: img.Interpolation.linear);
  final startX = (1024 - 300) ~/ 2;
  final startY = (500 - 300) ~/ 2;
  img.compositeImage(feature, logo300, dstX: startX, dstY: startY);

  File('play_store_assets/feature_graphic_1024x500.png').writeAsBytesSync(img.encodePng(feature));
  print('feature_graphic_1024x500.png created');
}
