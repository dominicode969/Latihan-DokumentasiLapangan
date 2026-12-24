import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Latihan 4: pratinjau kamera langsung (live preview) dengan
/// package camera, lengkap dengan tombol shutter.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _siap = false;
  bool _sedangMengambil = false;
  String? _pesanError;
  bool _perluPengaturan = false;

  @override
  void initState() {
    super.initState();
    _siapkanKamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _siapkanKamera() async {
    setState(() {
      _pesanError = null;
      _perluPengaturan = false;
    });

    // Minta izin kamera hanya saat layar ini dibuka
    final status = await mintaIzinKamera();
    if (!mounted) return;
    if (status != StatusIzin.diizinkan) {
      setState(() {
        _perluPengaturan = status == StatusIzin.ditolakPermanen;
        _pesanError = _perluPengaturan
            ? 'Izin kamera ditolak permanen. '
                  'Aktifkan melalui Pengaturan aplikasi.'
            : 'Izin kamera ditolak. Izinkan kamera untuk memakai pratinjau.';
      });
      return;
    }

    try {
      final daftarKamera = await availableCameras();
      if (!mounted) return;
      if (daftarKamera.isEmpty) {
        setState(() {
          _pesanError = 'Tidak ada kamera pada perangkat ini.';
        });
        return;
      }
      final kamera = daftarKamera.firstWhere(
        (k) => k.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );
      final controller = CameraController(
        kamera,
        ResolutionPreset.high,
        enableAudio: false, // tidak membutuhkan izin mikrofon
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _siap = true;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Kamera tidak dapat dibuka (${e.code}).';
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _sedangMengambil) {
      return;
    }
    setState(() {
      _sedangMengambil = true;
    });
    try {
      final hasil = await controller.takePicture();
      if (!mounted) return;
      context.read<DokumentasiProvider>().tambahFoto(
        FotoDokumentasi.dariPath(hasil.path),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto ditambahkan ke galeri')),
      );
      Navigator.of(context).pop();
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto (${e.code})')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMengambil = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_pesanError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography, size: 64, color: Colors.white70),
              const SizedBox(height: 16),
              Text(
                _pesanError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              if (_perluPengaturan)
                ElevatedButton(
                  onPressed: bukaPengaturanAplikasi,
                  child: const Text('Buka Pengaturan'),
                )
              else
                ElevatedButton(
                  onPressed: _siapkanKamera,
                  child: const Text('Coba Lagi'),
                ),
            ],
          ),
        ),
      );
    }

    if (!_siap || _controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Expanded(child: Center(child: CameraPreview(_controller!))),
        Padding(
          padding: const EdgeInsets.all(24),
          child: FloatingActionButton(
            onPressed: _sedangMengambil ? null : _ambilFoto,
            tooltip: 'Ambil foto',
            child: _sedangMengambil
                ? const CircularProgressIndicator()
                : const Icon(Icons.camera),
          ),
        ),
      ],
    );
  }
}
