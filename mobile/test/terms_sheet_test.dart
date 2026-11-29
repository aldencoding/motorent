import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motorent/core/api_exception.dart';
import 'package:motorent/models/terms.dart';
import 'package:motorent/services/terms_service.dart';
import 'package:motorent/widgets/terms_sheet.dart';
import 'package:provider/provider.dart';

class FakeTermsService implements TermsService {
  bool fail = false;

  @override
  Future<Terms> getLatest() async {
    if (fail) throw ApiException('Server mati');
    return Terms.fromJson({
      'version': '1.0',
      'sections': [
        {'title': 'Persyaratan', 'body': 'Punya SIM C.'},
      ],
    });
  }
}

void main() {
  String? result;
  var closed = false;

  Future<void> openSheet(WidgetTester tester, FakeTermsService service) async {
    result = null;
    closed = false;
    await tester.pumpWidget(Provider<TermsService>.value(
      value: service,
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showTermsSheet(context);
              closed = true;
            },
            child: const Text('buka'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  FilledButton agreeButton(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Setuju & Pesan'));

  testWidgets('Tombol pesan baru aktif setelah dicentang', (tester) async {
    await openSheet(tester, FakeTermsService());
    expect(find.text('1. Persyaratan'), findsOneWidget);
    expect(agreeButton(tester).onPressed, isNull);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Setuju & Pesan'));
    await tester.pumpAndSettle();

    expect(result, '1.0');
  });

  testWidgets('Menutup lembar berarti tidak setuju', (tester) async {
    await openSheet(tester, FakeTermsService());
    await tester.tap(find.byType(Checkbox));
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('S&K gagal dimuat: tidak bisa menyetujui, bisa coba lagi', (tester) async {
    final service = FakeTermsService()..fail = true;
    await openSheet(tester, service);
    expect(find.text('Server mati'), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged, isNull);
    expect(agreeButton(tester).onPressed, isNull);

    service.fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('1. Persyaratan'), findsOneWidget);
  });
}
