import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/format.dart';
import 'common.dart';

/// Pemilih gambar dengan pratinjau (gambar lama dari URL atau file baru).
class ImagePickField extends StatelessWidget {
  final String? currentUrl;
  final String? pickedPath;
  final ValueChanged<String> onPicked;
  final String label;
  const ImagePickField({super.key, this.currentUrl, this.pickedPath, required this.onPicked, this.label = 'Foto'});

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75, maxWidth: 1600);
    if (x != null) onPicked(x.path);
  }

  @override
  Widget build(BuildContext context) {
    Widget preview;
    if (pickedPath != null) {
      preview = Image.file(File(pickedPath!), height: 170, width: double.infinity, fit: BoxFit.cover);
    } else {
      preview = NetImage(currentUrl, height: 170, width: double.infinity, placeholder: Icons.add_photo_alternate_outlined);
    }
    return InkWell(
      onTap: _pick,
      borderRadius: BorderRadius.circular(12),
      child: Stack(children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: preview),
        Positioned(
          right: 8,
          bottom: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.photo_camera, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text('Pilih $label', style: const TextStyle(color: Colors.white, fontSize: 12)),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Kolom tanggal (format kirim ke server YYYY-MM-DD).
class DateField extends StatelessWidget {
  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool clearable;
  const DateField({super.key, required this.label, this.value, required this.onChanged, this.clearable = true});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final d = await showDatePicker(
          context: context,
          initialDate: parseDate(value) ?? now,
          firstDate: DateTime(1990),
          lastDate: DateTime(now.year + 10),
        );
        if (d != null) onChanged(tglIso(d));
      },
      child: InputDecorator(
        decoration: deco(label, prefix: const Icon(Icons.event)).copyWith(
          suffixIcon: clearable && value != null
              ? IconButton(icon: const Icon(Icons.clear), onPressed: () => onChanged(null))
              : null,
        ),
        child: Text(value == null ? '-' : tanggal(value)),
      ),
    );
  }
}
