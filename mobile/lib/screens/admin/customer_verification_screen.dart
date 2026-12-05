import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../models/identity_document.dart';
import '../../services/document_service.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/verification_widgets.dart';

/// Admin memeriksa dokumen seorang penyewa lalu menyetujui atau menolak.
class CustomerVerificationScreen extends StatefulWidget {
  const CustomerVerificationScreen({super.key, required this.email});
  final String email;

  @override
  State<CustomerVerificationScreen> createState() => _CustomerVerificationScreenState();
}

class _CustomerVerificationScreenState extends State<CustomerVerificationScreen> {
  Verification? _data;
  String? _error;
  final Map<DocumentType, Uint8List> _images = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final service = context.read<DocumentService>();
    try {
      final data = await service.getFor(widget.email);
      if (!mounted) return;
      setState(() => _data = data);
      for (final type in data.uploaded) {
        final bytes = await service.imageFor(widget.email, type);
        if (!mounted) return;
        setState(() => _images[type] = bytes);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_data == null) {
        setState(() => _error = e.message);
      } else {
        showSnack(context, 'Sebagian foto gagal dimuat: ${e.message}', error: true);
      }
    }
  }

  Future<void> _act(Future<Verification> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      final data = await action();
      if (!mounted) return;
      setState(() => _data = data);
      showSnack(context, success);
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, e.detail, error: true);
      _load(); // status mungkin sudah berubah
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve() async {
    if (!await confirmDialog(context, 'Setujui verifikasi?', 'Pastikan foto jelas dan wajah cocok dengan KTP.')) {
      return;
    }
    if (!mounted) return;
    final service = context.read<DocumentService>();
    await _act(() => service.approve(widget.email), 'Akun terverifikasi.');
  }

  Future<void> _reject(String title) async {
    final note = await showDialog<String>(context: context, builder: (_) => _NoteDialog(title: title));
    if (note == null || !mounted) return;
    final service = context.read<DocumentService>();
    await _act(() => service.reject(widget.email, note), 'Verifikasi ditolak.');
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      appBar: AppBar(title: const Text('Periksa Dokumen')),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : data == null
              ? const LoadingView()
              : ListView(padding: const EdgeInsets.all(16), children: [
                  SectionCard(title: data.user.name, children: [
                    DetailRow('Email', data.user.email),
                    DetailRow('No. HP', data.user.phone ?? '-'),
                    DetailRow('Alamat', data.user.address ?? '-'),
                    const SizedBox(height: 6),
                    Align(alignment: Alignment.centerLeft, child: StatusChip(data.user.verificationStatus)),
                    if (data.user.verificationNote != null) ...[
                      const SizedBox(height: 6),
                      Text('Alasan ditolak: ${data.user.verificationNote}',
                          style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                  ]),
                  const SizedBox(height: 12),
                  for (final type in DocumentType.values) ...[
                    _document(type, data.uploaded.contains(type)),
                    const SizedBox(height: 12),
                  ],
                  if (data.user.verificationStatus == 'pending') ...[
                    FilledButton(onPressed: _busy ? null : _approve, child: const Text('Setujui')),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red, minimumSize: const Size.fromHeight(48)),
                      onPressed: _busy ? null : () => _reject('Tolak verifikasi'),
                      child: const Text('Tolak'),
                    ),
                  ],
                  if (data.user.isVerified)
                    TextButton(
                      onPressed: _busy ? null : () => _reject('Cabut verifikasi'),
                      child: const Text('Cabut verifikasi', style: TextStyle(color: Colors.red)),
                    ),
                ]),
    );
  }

  Widget _document(DocumentType type, bool uploaded) {
    final bytes = _images[type];
    return SectionCard(title: type.label, children: [
      if (!uploaded)
        const Text('Tidak diunggah.', style: TextStyle(color: AppColors.muted))
      else if (bytes == null)
        const SizedBox(height: 120, child: LoadingView())
      else
        GestureDetector(
          onTap: () => showImageViewer(context, bytes),
          child: Image.memory(
            bytes,
            height: 200,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Text('Gambar tidak dapat ditampilkan.'),
          ),
        ),
    ]);
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.title});
  final String title;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _note,
          autofocus: true,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Alasan (dilihat penyewa)'),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          TextButton(
            onPressed: _note.text.trim().isEmpty ? null : () => Navigator.pop(context, _note.text.trim()),
            child: const Text('Kirim'),
          ),
        ],
      );
}
