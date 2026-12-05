import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:motorent/models/identity_document.dart';
import 'package:motorent/models/user.dart';
import 'package:motorent/providers/auth_provider.dart';
import 'package:motorent/screens/customer/verification_screen.dart';
import 'package:motorent/services/auth_service.dart';
import 'package:motorent/services/document_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// PNG 1x1 yang sah.
final pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

User user(String status, [String? note]) => User(
    name: 'Budi', email: 'budi@test.com', role: 'customer', verificationStatus: status, verificationNote: note);

class FakeDocumentService implements DocumentService {
  FakeDocumentService(this.current);
  Verification current;

  @override
  Future<Verification> getMine() async => current;

  @override
  Future<Uint8List> myImage(DocumentType type) async => pixel;

  @override
  Future<Verification> upload(DocumentType type, Uint8List bytes) async =>
      current = Verification(user: current.user, uploaded: {...current.uploaded, type});

  @override
  Future<Verification> submit() async =>
      current = Verification(user: user('pending'), uploaded: current.uploaded);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<AuthProvider> open(WidgetTester tester, FakeDocumentService service, {Uint8List? picked}) async {
    tester.view.physicalSize = const Size(320, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = AuthProvider(FakeAuthService())..user = service.current.user;
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<DocumentService>.value(value: service),
        ChangeNotifierProvider.value(value: auth),
      ],
      child: MaterialApp(
        home: VerificationScreen(signup: true, pickImage: (_, ImageSource _) async => picked ?? pixel),
      ),
    ));
    await tester.pumpAndSettle();
    return auth;
  }

  FilledButton sendButton(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Kirim untuk Diverifikasi'));

  // Pilih galeri jika sheet sumber foto muncul (selfie langsung ke kamera).
  Future<void> uploadAt(WidgetTester tester) async {
    await tester.tap(find.text('Unggah').first);
    await tester.pumpAndSettle();
    if (find.text('Pilih dari galeri').evaluate().isNotEmpty) {
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('Kirim hanya aktif setelah 3 dokumen wajib dan persetujuan; NPWP opsional', (tester) async {
    final service = FakeDocumentService(Verification(user: user('incomplete'), uploaded: {}));
    final auth = await open(tester, service);

    for (var i = 0; i < 3; i++) {
      expect(sendButton(tester).onPressed, isNull);
      await uploadAt(tester);
    }
    expect(sendButton(tester).onPressed, isNull); // belum dicentang

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Kirim untuk Diverifikasi'));
    await tester.pumpAndSettle();

    expect(auth.user!.verificationStatus, 'pending');
    expect(auth.user!.mustCompleteDocuments, isFalse);
    expect(find.text('Menunggu verifikasi'), findsOneWidget);
    expect(find.text('Ganti'), findsNothing); // terkunci saat diperiksa
  });

  testWidgets('Foto terlalu besar tidak diunggah', (tester) async {
    final service = FakeDocumentService(Verification(user: user('incomplete'), uploaded: {}));
    await open(tester, service, picked: Uint8List(VerificationScreen.maxBytes + 1));

    await uploadAt(tester);

    expect(service.current.uploaded, isEmpty);
    expect(find.textContaining('terlalu besar'), findsOneWidget);
  });

  testWidgets('Alasan penolakan ditampilkan dan dokumen bisa diganti', (tester) async {
    final service = FakeDocumentService(Verification(
        user: user('rejected', 'Foto KTP buram.'), uploaded: {DocumentType.ktp, DocumentType.selfie, DocumentType.kk}));
    await open(tester, service);

    expect(find.textContaining('Foto KTP buram.'), findsOneWidget);
    expect(find.text('Ganti'), findsNWidgets(3));
  });

  test('Hanya pendaftar baru yang ditahan di langkah dokumen', () {
    expect(user('incomplete').mustCompleteDocuments, isTrue);
    expect(user('unverified').mustCompleteDocuments, isFalse);
    expect(User.fromJson(user('verified').toJson()).isVerified, isTrue);
  });
}
