import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karen_san/bulk_import.dart';
import 'package:karen_san/l10n/app_localizations.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ja'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('写真を選んだだけでは読み取らず、書いてからボタンで始める', (tester) async {
    final hint = TextEditingController();
    final reads = <String>[];
    await tester.pumpWidget(
      _app(
        PickedSchedulePanel(
          bytes: Uint8List.fromList(_png),
          mime: 'image/png',
          name: 'a.png',
          hint: hint,
          busy: false,
          onRead: () => reads.add(hint.text),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(reads, isEmpty);
    await tester.enterText(find.byType(TextField), '2年1組だけ');
    expect(reads, isEmpty);
    await tester.tap(find.text('読み取る'));
    expect(reads, ['2年1組だけ']);
  });

  testWidgets('PDF はファイル名を出す。回数切れなら押せない', (tester) async {
    await tester.pumpWidget(
      _app(
        PickedSchedulePanel(
          bytes: Uint8List(0),
          mime: 'application/pdf',
          name: 'yotei.pdf',
          hint: TextEditingController(),
          busy: false,
          onRead: null,
        ),
      ),
    );
    expect(find.text('yotei.pdf'), findsOneWidget);
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('読み取る'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(button.enabled, isFalse);
  });
}
