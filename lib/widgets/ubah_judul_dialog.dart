import 'package:flutter/material.dart';

/// Latihan 1: menampilkan dialog untuk mengubah judul foto.
///
/// Mengembalikan judul baru, atau null bila pengguna membatalkan.
Future<String?> tampilkanUbahJudulDialog(
  BuildContext context,
  String judulAwal,
) {
  return showDialog<String>(
    context: context,
    builder: (_) => UbahJudulDialog(judulAwal: judulAwal),
  );
}

class UbahJudulDialog extends StatefulWidget {
  const UbahJudulDialog({super.key, required this.judulAwal});

  final String judulAwal;

  @override
  State<UbahJudulDialog> createState() => _UbahJudulDialogState();
}

class _UbahJudulDialogState extends State<UbahJudulDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.judulAwal);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Judul foto',
            border: OutlineInputBorder(),
          ),
          validator: (nilai) {
            if (nilai == null || nilai.trim().isEmpty) {
              return 'Judul tidak boleh kosong';
            }
            return null;
          },
          onFieldSubmitted: (_) => _simpan(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _simpan, child: const Text('Simpan')),
      ],
    );
  }
}
