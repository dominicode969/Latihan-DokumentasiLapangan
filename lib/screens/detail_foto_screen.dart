import 'dart:io';

import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';

/// Layar detail satu foto dokumentasi.
class DetailFotoScreen extends StatefulWidget {
  const DetailFotoScreen({
    super.key,
    required this.foto,
    required this.pathFoto,
  });

  final FotoDokumentasi foto;
  final String pathFoto;

  @override
  State<DetailFotoScreen> createState() => _DetailFotoScreenState();
}

class _DetailFotoScreenState extends State<DetailFotoScreen> {
  final TransformationController _controller = TransformationController();
  bool _sudahDiperbesar = false;
  bool _tampilOverlay = true; // Latihan 5

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _alihZoom() {
    setState(() {
      _sudahDiperbesar = !_sudahDiperbesar;
      _controller.value = _sudahDiperbesar
          ? Matrix4.identity().scaled(2.5)
          : Matrix4.identity();
    });
  }

  String _formatWaktu(DateTime waktu) {
    String dua(int nilai) => nilai.toString().padLeft(2, '0');
    return '${dua(waktu.day)}-${dua(waktu.month)}-${waktu.year} '
        '${dua(waktu.hour)}:${dua(waktu.minute)}';
  }

  // Latihan 5: overlay judul dan waktu pengambilan di atas foto.
  // Latar hitam semi-transparan membuat teks putih tetap terbaca
  // pada foto terang maupun gelap.
  Widget _overlayInfo(FotoDokumentasi foto) {
    return IgnorePointer(
      child: Container(
        width: double.infinity,
        color: Colors.black54,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              foto.judul,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _formatWaktu(foto.waktuAmbil),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final foto = widget.foto;
    final pathFoto = widget.pathFoto;
    return Scaffold(
      appBar: AppBar(
        title: Text(foto.judul),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          // Latihan 5: tombol tampilkan/sembunyikan overlay
          IconButton(
            icon: Icon(
              _tampilOverlay ? Icons.visibility_off : Icons.visibility,
            ),
            tooltip: _tampilOverlay ? 'Sembunyikan info' : 'Tampilkan info',
            onPressed: () {
              setState(() {
                _tampilOverlay = !_tampilOverlay;
              });
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onDoubleTap: _alihZoom,
                    child: InteractiveViewer(
                      transformationController: _controller,
                      minScale: 1,
                      maxScale: 4,
                      child: Image.file(
                        File(pathFoto),
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Icon(Icons.broken_image, size: 64),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (_tampilOverlay)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _overlayInfo(foto),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  foto.judul,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text('Diambil pada ${_formatWaktu(foto.waktuAmbil)}'),
                const SizedBox(height: 4),
                const Text(
                  'Cubit (pinch) atau ketuk dua kali untuk '
                  'memperbesar foto.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
