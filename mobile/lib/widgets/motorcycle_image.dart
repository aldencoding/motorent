import 'package:flutter/material.dart';

/// Gambar motor dari image_url; jika kosong/gagal tampil ikon placeholder.
class MotorcycleImage extends StatelessWidget {
  const MotorcycleImage({super.key, this.url, this.height = 120, this.width = double.infinity});
  final String? url;
  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: width,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE8F0FB), Color(0xFFD3E0F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(Icons.two_wheeler, size: height * 0.45, color: const Color(0xFF5F7BA6)),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return Image.network(
      url!,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
