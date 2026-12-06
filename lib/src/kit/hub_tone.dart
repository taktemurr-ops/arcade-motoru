import 'package:flutter/painting.dart';
import 'package:studio_core/app/game_skin.dart';

/// Eski sahnelerin (sabit renkli gökyüzü/zemin) merkez temasına uyumu:
/// merkez teması tanımlıysa ([GameSkin.current]) renk merkezin zemin tonuna
/// %30 yaklaşır ([paintSky] ile aynı oran); sahnenin kendi rengi baskın
/// kalır. Tema yoksa renk aynen döner. Yalnız görünüm; oyun mantığı değişmez.
Color hubTone(Color c, {bool bottom = false}) {
  final hub = GameSkin.current?.felt;
  if (hub == null || hub.length < 3) return c;
  return Color.lerp(c, bottom ? hub.last : hub.first, 0.3)!;
}

/// [hubTone], ARGB tamsayı rengiyle.
Color hubToneInt(int c, {bool bottom = false}) => hubTone(Color(c), bottom: bottom);
