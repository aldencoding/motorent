import 'package:flutter/material.dart';

/// Gambar motor dari image_url; jika kosong/gagal tampil ikon placeholder.
class MotorcycleImage extends StatelessWidget {
  const MotorcycleImage({super.key, this.url, this.height = 120});
  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: double.infinity,
      color: Colors.blueGrey.shade50,
      child: const Icon(Icons.two_wheeler, size: 48, color: Colors.blueGrey),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return Image.network(
      url!,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

