import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/legal_document_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders legal markdown as selectable plain text', (tester) async {
    const markdown = '# Conditions\n\n**Important notice**\n\n> Keep your booking reference.';
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _TestAssetBundle(markdown),
        child: const MaterialApp(
          home: LegalDocumentScreen(
            title: 'Terms',
            assetPath: 'test/terms.md',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Terms'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            widget.data ==
                'Conditions\n\nImportant notice\n\nKeep your booking reference.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a localized fallback when the legal asset cannot load', (
    tester,
  ) async {
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _FailingAssetBundle(),
        child: const MaterialApp(
          home: LegalDocumentScreen(
            title: 'Privacy',
            assetPath: 'missing/privacy.md',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('تعذر تحميل المستند'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _TestAssetBundle extends CachingAssetBundle {
  _TestAssetBundle(this.content);

  final String content;

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    return ByteData.view(bytes.buffer);
  }
}

class _FailingAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('Test asset is unavailable: $key');
  }
}
