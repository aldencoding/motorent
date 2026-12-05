import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/identity_document.dart';
import 'api_client.dart';

class DocumentService {
  DocumentService(this._api);
  final ApiClient _api;

  // --- penyewa (dokumen milik sendiri) ---
  Future<Verification> getMine() async => Verification.fromJson(await _api.get('/documents'));

  Future<Verification> upload(DocumentType type, Uint8List bytes) async =>
      Verification.fromJson(await _api.postForm(
        '/documents',
        FormData.fromMap({
          'type': type.name,
          'file': MultipartFile.fromBytes(bytes, filename: '${type.name}.jpg'),
        }),
      ));

  Future<Uint8List> myImage(DocumentType type) => _api.getBytes('/documents/${type.name}');

  Future<Verification> submit() async =>
      Verification.fromJson(await _api.post('/documents/submit', body: {'consent': true}));

  // --- admin ---
  String _customer(String email) => '/admin/customers/${Uri.encodeComponent(email)}';

  Future<Verification> getFor(String email) async =>
      Verification.fromJson(await _api.get('${_customer(email)}/documents'));

  Future<Uint8List> imageFor(String email, DocumentType type) =>
      _api.getBytes('${_customer(email)}/documents/${type.name}');

  Future<Verification> approve(String email) async =>
      Verification.fromJson(await _api.patch('${_customer(email)}/verify'));

  Future<Verification> reject(String email, String note) async => Verification.fromJson(
      await _api.request('PATCH', '${_customer(email)}/reject', body: {'note': note}));
}
