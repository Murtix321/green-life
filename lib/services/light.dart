import 'package:flutter/services.dart';

/// Telefonun ortam ışığı sensörü (Android tarafı: tool/patch_android.py içindeki MainActivity).
class LightMeter {
  /// Testler için sahte ölçüm akışı.
  static Stream<double> Function()? debugOverride;

  static const _channel = EventChannel('green_life/light');

  /// Lüks değerleri. Sensör yoksa hata verir.
  static Stream<double> lux() =>
      debugOverride?.call() ?? _channel.receiveBroadcastStream().map((e) => (e as num).toDouble());
}

enum LightLevel {
  low('Loş', 'az ışık'),
  medium('Orta', 'aydınlık, dolaylı ışık'),
  high('Güneş', 'bol güneş');

  final String label;
  final String text;
  const LightLevel(this.label, this.text);

  static LightLevel of(double lux) => lux < 500 ? low : (lux < 5000 ? medium : high);

  /// Bakım rehberindeki ışık ifadesi bu düzeye uyuyor mu?
  bool suits(String need) {
    final n = need.toLowerCase();
    return switch (this) {
      low => n.contains('az ') || n.startsWith('az') || n.contains('yarı gölge'),
      medium => n.contains('dolaylı') || n.contains('orta') || n.contains('yarı gölge') || n.contains('parlak'),
      high => n.contains('güneş') && !n.contains('yok') || n.contains('bol ışık'),
    };
  }
}
