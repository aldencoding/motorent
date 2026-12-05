import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/identity_document.dart';
import '../models/user.dart';

/// Penjelasan status verifikasi dalam satu kotak berwarna.
class VerificationBanner extends StatelessWidget {
  const VerificationBanner({super.key, required this.user, this.onTap});
  final User user;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (title, message, icon, color) = switch (user.verificationStatus) {
      'verified' => ('Akun terverifikasi', 'Anda sudah bisa menyewa motor.', Icons.verified_user, Colors.green),
      'pending' => ('Menunggu verifikasi', 'Admin sedang memeriksa dokumen Anda.', Icons.hourglass_top, Colors.orange),
      'rejected' => (
          'Verifikasi ditolak',
          '${user.verificationNote ?? 'Periksa kembali dokumen Anda.'} Unggah ulang lalu kirim lagi.',
          Icons.error_outline,
          Colors.red
        ),
      _ => (
          'Lengkapi dokumen identitas',
          'KTP, selfie dengan KTP, dan KK wajib sebelum menyewa. NPWP opsional.',
          Icons.badge_outlined,
          Colors.blue
        ),
    };
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(message, style: const TextStyle(fontSize: 12)),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      ),
    );
  }
}

class DocumentTile extends StatelessWidget {
  const DocumentTile({
    super.key,
    required this.type,
    required this.uploaded,
    this.preview,
    this.busy = false,
    this.onUpload,
  });
  final DocumentType type;
  final bool uploaded;
  final Uint8List? preview;
  final bool busy;

  /// Null berarti tidak bisa diunggah/diganti.
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            DocumentThumbnail(bytes: preview, uploaded: uploaded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${type.label}${type.isRequired ? ' *' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(type.hint, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                Text(uploaded ? 'Sudah diunggah' : 'Belum diunggah',
                    style: TextStyle(
                        fontSize: 12, color: uploaded ? Colors.green.shade700 : AppColors.muted)),
              ]),
            ),
            if (busy)
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            else if (onUpload != null)
              TextButton(onPressed: onUpload, child: Text(uploaded ? 'Ganti' : 'Unggah')),
          ]),
        ),
      );
}

/// Gambar kecil dokumen; ketuk untuk memperbesar.
class DocumentThumbnail extends StatelessWidget {
  const DocumentThumbnail({super.key, this.bytes, required this.uploaded});
  final Uint8List? bytes;
  final bool uploaded;

  @override
  Widget build(BuildContext context) {
    final data = bytes;
    final placeholder = Container(
      width: 64,
      height: 64,
      color: AppColors.background,
      child: Icon(uploaded ? Icons.image_outlined : Icons.add_photo_alternate_outlined,
          color: AppColors.muted),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: data == null
          ? placeholder
          : GestureDetector(
              onTap: () => showImageViewer(context, data),
              child: Image.memory(data,
                  width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
            ),
    );
  }
}

Future<void> showImageViewer(BuildContext context, Uint8List bytes) => showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(children: [
          Positioned.fill(child: InteractiveViewer(maxScale: 5, child: Image.memory(bytes))),
          Positioned(
            top: 8,
            right: 8,
            child: SafeArea(
              child: IconButton.filled(
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ]),
      ),
    );
