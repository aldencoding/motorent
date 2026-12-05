import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../models/identity_document.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../services/document_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/verification_widgets.dart';

typedef PickImage = Future<Uint8List?> Function(DocumentType type, ImageSource source);

// Foto dikecilkan di perangkat agar muat di batas unggah server.
Future<Uint8List?> _pickWithDevice(DocumentType type, ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
    preferredCameraDevice: type == DocumentType.selfie ? CameraDevice.front : CameraDevice.rear,
  );
  return file?.readAsBytes();
}

/// Unggah dokumen identitas. Saat [signup] true, ini langkah kedua pendaftaran
/// dan penyewa belum bisa masuk aplikasi sebelum mengirimnya.
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, this.signup = false, this.pickImage = _pickWithDevice});
  final bool signup;
  final PickImage pickImage;

  static const maxBytes = 1900 * 1024;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  Verification? _data;
  String? _error;
  final Map<DocumentType, Uint8List> _previews = {};
  DocumentType? _uploading;
  bool _consent = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final service = context.read<DocumentService>();
    try {
      final data = await service.getMine();
      if (!mounted) return;
      setState(() => _data = data);
      context.read<AuthProvider>().updateUser(data.user);
      for (final type in data.uploaded) {
        final bytes = await service.myImage(type);
        if (!mounted) return;
        setState(() => _previews[type] = bytes);
      }
    } on ApiException catch (e) {
      // Pratinjau yang gagal tidak menghalangi layar yang datanya sudah ada.
      if (mounted && _data == null) setState(() => _error = e.message);
    }
  }

  Future<ImageSource?> _chooseSource(DocumentType type) async {
    if (kIsWeb) return ImageSource.gallery;
    // Selfie harus diambil langsung dari kamera.
    if (type == DocumentType.selfie) return ImageSource.camera;
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
  }

  Future<void> _upload(DocumentType type) async {
    final source = await _chooseSource(type);
    if (source == null || !mounted) return;

    Uint8List? bytes;
    try {
      bytes = await widget.pickImage(type, source);
    } catch (_) {
      if (mounted) showSnack(context, 'Tidak bisa membuka kamera atau galeri. Periksa izin aplikasi.', error: true);
      return;
    }
    if (bytes == null || !mounted) return;
    if (bytes.length > VerificationScreen.maxBytes) {
      showSnack(context, 'Ukuran foto terlalu besar (maksimal 1,9 MB).', error: true);
      return;
    }

    setState(() => _uploading = type);
    try {
      final data = await context.read<DocumentService>().upload(type, bytes);
      if (!mounted) return;
      setState(() {
        _data = data;
        _previews[type] = bytes!;
      });
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.detail, error: true);
    } finally {
      if (mounted) setState(() => _uploading = null);
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final auth = context.read<AuthProvider>();
    try {
      final data = await context.read<DocumentService>().submit();
      if (!mounted) return;
      setState(() => _data = data);
      showSnack(context, 'Dokumen terkirim. Tunggu verifikasi admin.');
      // Saat pendaftaran, perubahan status ini membuka halaman utama.
      await auth.updateUser(data.user);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.detail, error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Identitas'),
        actions: [
          IconButton(tooltip: 'Muat ulang', onPressed: _load, icon: const Icon(Icons.refresh)),
          if (widget.signup)
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout),
              onPressed: () => performLogout(context),
            ),
        ],
      ),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : data == null
              ? const LoadingView()
              : _content(data),
    );
  }

  Widget _content(Verification data) {
    final User user = data.user;
    final editable = user.canEditDocuments;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (widget.signup) ...[
        const Text('Langkah 2 dari 2', style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 8),
      ],
      VerificationBanner(user: user),
      const SizedBox(height: 12),
      for (final type in DocumentType.values) ...[
        DocumentTile(
          type: type,
          uploaded: data.uploaded.contains(type),
          preview: _previews[type],
          busy: _uploading == type,
          onUpload: editable && _uploading == null && !_submitting ? () => _upload(type) : null,
        ),
        const SizedBox(height: 10),
      ],
      const Text(
        'Dokumen disimpan terenkripsi, hanya dapat dilihat Anda dan admin, dan dipakai untuk '
        'verifikasi serta jaminan sewa.',
        style: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      if (editable) ...[
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _consent,
          onChanged: (v) => setState(() => _consent = v ?? false),
          title: const Text('Saya menyetujui dokumen ini digunakan untuk verifikasi dan jaminan sewa.',
              style: TextStyle(fontSize: 13)),
        ),
        FilledButton(
          onPressed: data.isComplete && _consent && _uploading == null && !_submitting ? _submit : null,
          child: Text(_submitting ? 'Mengirim...' : 'Kirim untuk Diverifikasi'),
        ),
      ],
    ]);
  }
}
