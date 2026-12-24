import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import '../widgets/ubah_judul_dialog.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Latihan 3: pilihan pengurutan galeri.
enum UrutanFoto { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
///
/// Berupa StatefulWidget karena menyimpan state lokal: foto yang dipilih
/// (Latihan 2), kata kunci pencarian dan urutan (Latihan 3).
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final TextEditingController _cariController = TextEditingController();
  final Set<String> _terpilih = {}; // Latihan 2
  String _kataKunci = ''; // Latihan 3
  UrutanFoto _urutan = UrutanFoto.terbaru; // Latihan 3

  static const Map<UrutanFoto, String> _labelUrutan = {
    UrutanFoto.terbaru: 'Terbaru',
    UrutanFoto.terlama: 'Terlama',
    UrutanFoto.judulAZ: 'Judul A-Z',
    UrutanFoto.judulZA: 'Judul Z-A',
  };

  bool get _modeSeleksi => _terpilih.isNotEmpty;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  // Latihan 3: filter dan urutkan pada salinan daftar,
  // bukan pada daftar asli di provider.
  List<FotoDokumentasi> _siapkanDaftar(List<FotoDokumentasi> sumber) {
    final kunci = _kataKunci.trim().toLowerCase();
    final hasil = sumber
        .where(
          (foto) => kunci.isEmpty || foto.judul.toLowerCase().contains(kunci),
        )
        .toList();
    switch (_urutan) {
      case UrutanFoto.terbaru:
        hasil.sort((a, b) => b.waktuAmbil.compareTo(a.waktuAmbil));
      case UrutanFoto.terlama:
        hasil.sort((a, b) => a.waktuAmbil.compareTo(b.waktuAmbil));
      case UrutanFoto.judulAZ:
        hasil.sort(
          (a, b) => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()),
        );
      case UrutanFoto.judulZA:
        hasil.sort(
          (a, b) => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()),
        );
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<DokumentasiProvider>().sedangMemuat;
    return PopScope(
      // Tombol kembali menutup mode seleksi lebih dulu
      canPop: !_modeSeleksi,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _batalSeleksi();
      },
      child: Scaffold(
        appBar: _modeSeleksi ? _appBarSeleksi() : _appBarBiasa(),
        body: Column(
          children: [
            if (!_modeSeleksi) _kolomCari(),
            Expanded(child: _isiGaleri()),
          ],
        ),
        floatingActionButton: _modeSeleksi
            ? null
            : FloatingActionButton(
                onPressed: sedangMemuat ? null : _tampilkanPilihanSumber,
                tooltip: 'Tambah foto',
                child: sedangMemuat
                    ? const CircularProgressIndicator()
                    : const Icon(Icons.add_a_photo),
              ),
      ),
    );
  }

  PreferredSizeWidget _appBarBiasa() {
    return AppBar(
      title: const Text('Dokumentasi Lapangan'),
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      actions: [
        // Latihan 3: pilihan urutan
        PopupMenuButton<UrutanFoto>(
          icon: const Icon(Icons.sort),
          tooltip: 'Urutkan',
          initialValue: _urutan,
          onSelected: (nilai) {
            setState(() {
              _urutan = nilai;
            });
          },
          itemBuilder: (context) => UrutanFoto.values
              .map(
                (u) => PopupMenuItem<UrutanFoto>(
                  value: u,
                  child: Text(_labelUrutan[u]!),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  // Latihan 2: AppBar saat mode seleksi aktif (setelah long press)
  PreferredSizeWidget _appBarSeleksi() {
    return AppBar(
      backgroundColor: Colors.deepPurple.shade700,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Batal',
        onPressed: _batalSeleksi,
      ),
      title: Text('${_terpilih.length} dipilih'),
      actions: [
        // Latihan 1: ubah judul (muncul bila tepat satu foto terpilih)
        if (_terpilih.length == 1)
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Ubah judul',
            onPressed: _ubahJudulTerpilih,
          ),
        IconButton(
          icon: const Icon(Icons.delete),
          tooltip: 'Hapus terpilih',
          onPressed: _hapusTerpilih,
        ),
      ],
    );
  }

  // Latihan 3: kolom pencarian berdasarkan judul
  Widget _kolomCari() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: _cariController,
        decoration: InputDecoration(
          hintText: 'Cari judul foto',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _kataKunci.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _cariController.clear();
                    setState(() {
                      _kataKunci = '';
                    });
                  },
                ),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (nilai) {
          setState(() {
            _kataKunci = nilai;
          });
        },
      ),
    );
  }

  Widget _isiGaleri() {
    return Consumer<DokumentasiProvider>(
      builder: (context, provider, child) {
        if (provider.kosong) return const EmptyState();
        final daftar = _siapkanDaftar(provider.daftarFoto);
        if (daftar.isEmpty) {
          return Center(
            child: Text('Tidak ada foto dengan judul "$_kataKunci"'),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemCount: daftar.length,
          itemBuilder: (context, indeks) {
            return _itemGaleri(provider, daftar[indeks]);
          },
        );
      },
    );
  }

  Widget _itemGaleri(DokumentasiProvider provider, FotoDokumentasi foto) {
    return Dismissible(
      key: ValueKey(foto.id),
      // Swipe-to-delete dinonaktifkan saat mode seleksi
      direction: _modeSeleksi
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Foto "${foto.judul}" dihapus')));
      },
      child: FotoCard(
        foto: foto,
        terpilih: _terpilih.contains(foto.id),
        onTap: () {
          if (_modeSeleksi) {
            _alihPilih(foto.id);
          } else {
            _bukaDetail(foto);
          }
        },
        // Latihan 2: long press mengaktifkan mode seleksi
        onLongPress: () => _alihPilih(foto.id),
      ),
    );
  }

  void _bukaDetail(FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  // ---------- Latihan 2: seleksi banyak foto ----------

  void _alihPilih(String id) {
    setState(() {
      if (!_terpilih.add(id)) _terpilih.remove(id);
    });
  }

  void _batalSeleksi() {
    setState(_terpilih.clear);
  }

  Future<void> _hapusTerpilih() async {
    final jumlah = _terpilih.length;
    final yakin = await _konfirmasiHapusBanyak(jumlah);
    if (!yakin || !mounted) return;
    context.read<DokumentasiProvider>().hapusBanyak(Set.of(_terpilih));
    setState(_terpilih.clear);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$jumlah foto dihapus')));
  }

  // ---------- Latihan 1: ubah judul foto ----------

  Future<void> _ubahJudulTerpilih() async {
    final id = _terpilih.first;
    final provider = context.read<DokumentasiProvider>();
    final foto = provider.daftarFoto.firstWhere((f) => f.id == id);
    final judulBaru = await tampilkanUbahJudulDialog(context, foto.judul);
    if (judulBaru == null || !mounted) return;
    provider.ubahJudul(id, judulBaru);
    setState(_terpilih.clear);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Judul foto diubah')));
  }

  Future<bool> _konfirmasiHapus(FotoDokumentasi foto) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  Future<bool> _konfirmasiHapusBanyak(int jumlah) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
        content: Text('Hapus $jumlah foto dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  void _tampilkanPilihanSumber() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(dariKamera: false);
              },
            ),
            // Latihan 4: pratinjau kamera langsung
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Pratinjau Kamera (Live)'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto({required bool dariKamera}) async {
    final status = dariKamera ? await mintaIzinKamera() : StatusIzin.diizinkan;
    if (!mounted) return;
    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan();
      return;
    }
    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan() async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}
