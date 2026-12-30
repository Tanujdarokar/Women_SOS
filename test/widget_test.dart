import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:women_sos/main.dart';
import 'package:women_sos/providers/language_provider.dart';

void main() {
  testWidgets('WomenSOSApp launches properly inside ProviderScope', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: WomenSOSApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);

    // Advance timers for splash screen transitions
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  test('AppTranslations localized string test', () {
    expect(AppTranslations.tr('app_title', AppLanguage.english), 'Women SOS');
    expect(AppTranslations.tr('app_title', AppLanguage.hindi), 'विमेन एसओएस');
    expect(AppTranslations.tr('app_title', AppLanguage.marathi), 'वुमन एसओएस');
    expect(AppTranslations.tr('app_title', AppLanguage.gujarati), 'વુમન એસઓએસ');
  });
}
