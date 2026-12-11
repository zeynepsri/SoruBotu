import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Flask API ile konuşan sınıf.
///
/// Adres, uygulama çalıştırılırken değiştirilebilir:
///   flutter run --dart-define=API_URL=http://192.168.1.20:5001
class ApiServisi {
  ApiServisi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? varsayilanAdres();

  final http.Client _client;
  final String baseUrl;

  static const _zamanAsimi = Duration(seconds: 10);

  /// --dart-define ile verilmediyse platforma göre makul bir adres seçer.
  /// Android emülatöründe bilgisayarın kendisine 10.0.2.2 adresiyle ulaşılır.
  static String varsayilanAdres() {
    const tanimli = String.fromEnvironment('API_URL');
    if (tanimli.isNotEmpty) return tanimli;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5001';
    }
    return 'http://127.0.0.1:5001';
  }

  /// Sunucu ayakta mı?
  Future<bool> baglantiVarMi() async {
    try {
      final yanit =
          await _client.get(Uri.parse('$baseUrl/saglik')).timeout(_zamanAsimi);
      return yanit.statusCode == 200;
    } catch (e) {
      debugPrint('API bağlantı testi başarısız: $e');
      return false;
    }
  }

  /// Soruyu gönderir, cevabı döndürür. Hata durumunda kullanıcıya gösterilecek bir mesaj döner.
  Future<String> sor(String soru) async {
    try {
      final yanit = await _client
          .post(
            Uri.parse('$baseUrl/soru'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'soru': soru}),
          )
          .timeout(_zamanAsimi);

      final veri = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
      if (yanit.statusCode == 200) return veri['cevap'] as String;
      return veri['hata'] as String? ?? 'Sunucu hatası: ${yanit.statusCode}';
    } catch (e) {
      debugPrint('Soru gönderilemedi: $e');
      return 'Sunucuya ulaşılamadı. API\'nin çalıştığından emin olun.';
    }
  }
}
