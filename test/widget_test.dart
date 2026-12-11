import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sorubotu/api_servisi.dart';
import 'package:sorubotu/arayuz.dart';

ApiServisi sahteApi() {
  final client = MockClient((istek) async {
    if (istek.url.path == '/saglik') {
      return http.Response(jsonEncode({'durum': 'ok'}), 200);
    }
    final soru = jsonDecode(istek.body)['soru'];
    return http.Response.bytes(
      utf8.encode(jsonEncode({'cevap': 'Cevap: $soru'})),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
  return ApiServisi(client: client, baseUrl: 'http://test');
}

void main() {
  testWidgets('Karşılama mesajı görünür', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Arayuz(api: sahteApi())));
    await tester.pumpAndSettle();

    expect(find.textContaining('Merhaba!'), findsOneWidget);
    expect(find.textContaining('bağlanılamadı'), findsNothing);
  });

  testWidgets('Soru gönderilince kullanıcı mesajı ve cevap listelenir', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Arayuz(api: sahteApi())));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Yığın nedir?');
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();

    expect(find.text('Yığın nedir?'), findsOneWidget);
    expect(find.text('Cevap: Yığın nedir?'), findsOneWidget);
  });

  testWidgets('Boş mesaj gönderilmez', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Arayuz(api: sahteApi())));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cevap:'), findsNothing);
  });
}
