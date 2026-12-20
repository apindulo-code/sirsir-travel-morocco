import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/legal_document_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders legal markdown as selectable plain text', (tester) async {
    const markdown =
        '# Conditions\\n\\n**Important notice**\\n\\n> Keep your booking reference.';
    const expected =
        'Conditions\\n\\nImportant notice\\n\\nKeep your booking reference.';

    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (message) async => ByteData.sublistView(
        Uint8List.fromList(utf8.encode(markdown)),
      ),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: LegalDocumentScreen(
          title: 'Terms',
          assetPath: 'test/terms.md',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Terms'), findsOneWidget);
    final document = tester.widget<SelectableText>(
      find.byType(SelectableText),
    );
    expect(document.data, expected);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a localized fallback when the legal asset cannot load', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (message) async => null,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: LegalDocumentScreen(
          title: 'Privacy',
          assetPath: 'missing/privacy.md',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('تعذر تحميل المستند'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
