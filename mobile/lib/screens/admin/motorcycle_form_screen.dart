import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/motorcycle.dart';
import '../../models/motorcycle_category.dart';
import '../../providers/motorcycle_provider.dart';
import '../../widgets/common_widgets.dart';

/// Dipakai untuk tambah (motorcycle == null) dan edit.
class MotorcycleFormScreen extends StatefulWidget {
  const MotorcycleFormScreen({super.key, this.motorcycle});
  final Motorcycle? motorcycle;

  @override
  State<MotorcycleFormScreen> createState() => _MotorcycleFormScreenState();
}

class _MotorcycleFormScreenState extends State<MotorcycleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _brand;
  late final TextEditingController _model;
  late final TextEditingController _year;
  late final TextEditingController _plate;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _imageUrl;
  late String _status;
  MotorcycleCategory? _category; // motor baru: admin wajib memilih
  late bool _isActive;
  bool _saving = false;

  bool get _isEdit => widget.motorcycle != null;

  @override
  void initState() {
    super.initState();
    final m = widget.motorcycle;
    _name = TextEditingController(text: m?.name);
    _brand = TextEditingController(text: m?.brand);
    _model = TextEditingController(text: m?.model);
    _year = TextEditingController(text: m?.year.toString());
    _plate = TextEditingController(text: m?.plateNumber);
    _price = TextEditingController(text: m == null ? null : m.pricePerDay.toStringAsFixed(0));
    _description = TextEditingController(text: m?.description);
    _imageUrl = TextEditingController(text: m?.imageUrl);
    _status = m?.status ?? 'available';
    _category = m?.category;
    _isActive = m?.isActive ?? true;
  }

  @override
  void dispose() {
    for (final c in [_name, _brand, _model, _year, _plate, _price, _description, _imageUrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final error = await context.read<MotorcycleProvider>().save({
      'name': _name.text.trim(),
      'brand': _brand.text.trim(),
      'model': _model.text.trim(),
      'category': _category!.name,
      'year': int.parse(_year.text.trim()),
      'plate_number': _plate.text.trim(),
      'price_per_day': num.parse(_price.text.trim()),
      'description': _description.text.trim().isEmpty ? null : _description.text.trim(),
      'image_url': _imageUrl.text.trim().isEmpty ? null : _imageUrl.text.trim(),
      'status': _status,
      'is_active': _isActive,
    }, plateNumber: widget.motorcycle?.plateNumber);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      showSnack(context, error, error: true);
    } else {
      showSnack(context, 'Motor berhasil disimpan.');
      Navigator.pop(context);
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Motor' : 'Tambah Motor')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(children: [
            TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Nama'), validator: _required),
            const SizedBox(height: 12),
            TextFormField(controller: _brand, decoration: const InputDecoration(labelText: 'Merek'), validator: _required),
            const SizedBox(height: 12),
            TextFormField(controller: _model, decoration: const InputDecoration(labelText: 'Model'), validator: _required),
            const SizedBox(height: 12),
            DropdownButtonFormField<MotorcycleCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                  labelText: 'Kategori', helperText: '250 cc ke atas masuk Moge'),
              items: [
                for (final c in MotorcycleCategory.values) DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (v) => setState(() => _category = v),
              validator: (v) => v == null ? 'Pilih kategori' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Tahun'),
              validator: (v) => int.tryParse(v ?? '') == null ? 'Tahun tidak valid' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
                controller: _plate,
                readOnly: _isEdit, // plat nomor = primary key, tidak bisa diubah
                decoration: InputDecoration(labelText: 'Plat nomor', helperText: _isEdit ? 'Tidak dapat diubah' : null),
                validator: _required),
            const SizedBox(height: 12),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Harga per hari (Rp)'),
              validator: (v) => (num.tryParse(v ?? '') ?? 0) <= 0 ? 'Harga harus lebih dari 0' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _imageUrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'URL gambar (opsional)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem(value: 'available', child: Text('available')),
                DropdownMenuItem(value: 'unavailable', child: Text('unavailable')),
                DropdownMenuItem(value: 'maintenance', child: Text('maintenance')),
              ],
              onChanged: (v) => setState(() => _status = v!),
            ),
            SwitchListTile(
              title: const Text('Aktif (tampil untuk customer)'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan'),
            ),
          ]),
        ),
      ),
    );
  }
}
