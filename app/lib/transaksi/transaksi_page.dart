import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/format.dart';
import 'form_transaksi.dart';
import 'periode.dart';
import 'widget_transaksi.dart';

/// Daftar pemasukan dan pengeluaran, terpisah per tab, dengan filter dan pencarian.
class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key, required this.toko, required this.jenis, required this.onGantiJenis});

  final TokoKeuangan toko;

  /// Tab yang aktif. Disimpan di luar halaman supaya tombol Catat tahu jenis yang sedang dilihat.
  final Jenis jenis;
  final ValueChanged<Jenis> onGantiJenis;

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  final _cari = TextEditingController();
  Periode _periode = Periode.bulanIni;
  String? _kategoriId;
  String? _dompetId;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  bool get _adaFilter => _periode != Periode.bulanIni || _kategoriId != null || _dompetId != null || _cari.text.isNotEmpty;

  void _hapusFilter() {
    setState(() {
      _periode = Periode.bulanIni;
      _kategoriId = null;
      _dompetId = null;
      _cari.clear();
    });
  }

  void _gantiJenis(Jenis j) {
    // Kategori pengeluaran tidak berlaku di tab pemasukan, dan sebaliknya.
    setState(() => _kategoriId = null);
    widget.onGantiJenis(j);
  }

  List<Transaksi> _tersaring(TokoKeuangan toko) {
    final acuan = hariIni();
    final q = _cari.text.trim().toLowerCase();
    return toko.transaksi.where((t) {
      if (t.jenis != widget.jenis) return false;
      if (!_periode.memuat(t.tanggal, acuan)) return false;
      if (_kategoriId != null && t.kategoriId != _kategoriId) return false;
      if (_dompetId != null && t.dompetId != _dompetId) return false;
      if (q.isNotEmpty) {
        final namaKategori = toko.kategoriById(t.kategoriId)?.nama.toLowerCase() ?? '';
        if (!t.deskripsi.toLowerCase().contains(q) && !namaKategori.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.toko,
      builder: (context, _) {
        final toko = widget.toko;
        final j = widget.jenis;
        final kata = j == Jenis.keluar ? 'pengeluaran' : 'pemasukan';
        final adaJenisIni = toko.transaksi.any((t) => t.jenis == j);
        final list = _tersaring(toko);
        final total = list.fold<int>(0, (a, t) => a + t.nominal);

        // Kelompokkan per tanggal (list sudah urut terbaru dulu).
        final grup = <DateTime, List<Transaksi>>{};
        for (final t in list) {
          grup.putIfAbsent(t.tanggal, () => []).add(t);
        }

        final hari = grup.entries.toList();
        final kepala = <Widget>[
              SegmentedButton<Jenis>(
                segments: const [
                  ButtonSegment(value: Jenis.keluar, label: Text('Pengeluaran')),
                  ButtonSegment(value: Jenis.masuk, label: Text('Pemasukan')),
                ],
                selected: {j},
                showSelectedIcon: false,
                onSelectionChanged: (s) => _gantiJenis(s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _cari,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari catatan atau kategori',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _cari.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(_cari.clear),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _PilihFilter<Periode>(
                      label: _periode.label,
                      aktif: _periode != Periode.bulanIni,
                      pilihan: {for (final p in Periode.values) p: p.label},
                      terpilih: _periode,
                      onPilih: (p) => setState(() => _periode = p),
                    ),
                    const SizedBox(width: 8),
                    _PilihFilter<String?>(
                      label: toko.kategoriById(_kategoriId ?? '')?.nama ?? 'Semua kategori',
                      aktif: _kategoriId != null,
                      pilihan: {null: 'Semua kategori', for (final k in toko.kategoriJenis(j)) k.id: k.nama},
                      terpilih: _kategoriId,
                      onPilih: (v) => setState(() => _kategoriId = v),
                    ),
                    const SizedBox(width: 8),
                    _PilihFilter<String?>(
                      label: toko.dompetById(_dompetId ?? '')?.nama ?? 'Semua dompet',
                      aktif: _dompetId != null,
                      pilihan: {null: 'Semua dompet', for (final d in toko.dompet) d.id: d.nama},
                      terpilih: _dompetId,
                      onPilih: (v) => setState(() => _dompetId = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _KartuTotal(
                jenis: j,
                judul: 'Total $kata\n${_periode.label.toLowerCase()}',
                total: total,
              ),
              const SizedBox(height: 14),
              if (!adaJenisIni)
                KotakKosong(
                  judul: 'Belum ada $kata',
                  teks: 'Tekan tombol Catat di tengah bawah, atau tombol di bawah ini.',
                  aksi: FilledButton.tonal(
                    onPressed: () => bukaFormTransaksi(context, toko, jenis: j),
                    child: Text('Catat $kata'),
                  ),
                )
              else if (list.isEmpty)
                KotakKosong(
                  judul: 'Tidak ada yang cocok',
                  teks: 'Tidak ada $kata untuk periode, kategori, dompet, atau kata pencarian ini.',
                  aksi: _adaFilter
                      ? OutlinedButton(onPressed: _hapusFilter, child: const Text('Hapus filter'))
                      : null,
                ),
        ];

        return RefreshIndicator(
          onRefresh: toko.muat,
          // ListView.builder: hanya kelompok hari yang terlihat di layar yang dibuat,
          // jadi tetap lancar walaupun transaksinya ribuan (filter "Semua waktu").
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: kepala.length + hari.length,
            itemBuilder: (context, i) =>
                i < kepala.length ? kepala[i] : _GrupHari(toko: toko, tanggal: hari[i - kepala.length].key, list: hari[i - kepala.length].value),
          ),
        );
      },
    );
  }
}

/// Satu kelompok tanggal: judul tanggal + total, lalu kartu berisi transaksinya.
class _GrupHari extends StatelessWidget {
  const _GrupHari({required this.toko, required this.tanggal, required this.list});

  final TokoKeuangan toko;
  final DateTime tanggal;
  final List<Transaksi> list;

  @override
  Widget build(BuildContext context) {
    const gaya = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Warna.tinta2);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tanggalRelatif(tanggal), style: gaya),
                Text(rupiah(list.fold<int>(0, (a, t) => a + t.nominal)), style: gaya),
              ],
            ),
          ),
          KartuDaftar(children: [
            for (final t in list)
              BarisTransaksi(toko: toko, transaksi: t, onTap: () => bukaFormTransaksi(context, toko, awal: t)),
          ]),
        ],
      ),
    );
  }
}

class _KartuTotal extends StatelessWidget {
  const _KartuTotal({required this.jenis, required this.judul, required this.total});

  final Jenis jenis;
  final String judul;
  final int total;

  @override
  Widget build(BuildContext context) {
    final masuk = jenis == Jenis.masuk;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: masuk ? Warna.mint2 : Warna.peach2,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: masuk ? Warna.garisMint : Warna.garisPeach),
      ),
      child: Row(
        children: [
          Expanded(child: Text(judul, style: const TextStyle(color: Warna.tinta2))),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rupiah(total),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: masuk ? Warna.utama : Warna.merah,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol filter kecil yang membuka daftar pilihan.
class _PilihFilter<T> extends StatelessWidget {
  const _PilihFilter({
    required this.label,
    required this.aktif,
    required this.pilihan,
    required this.terpilih,
    required this.onPilih,
  });

  final String label;
  final bool aktif;
  final Map<T, String> pilihan;
  final T terpilih;
  final ValueChanged<T> onPilih;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: 'Ubah filter',
      initialValue: terpilih,
      onSelected: onPilih,
      itemBuilder: (_) => [
        for (final e in pilihan.entries) PopupMenuItem<T>(value: e.key, child: Text(e.value)),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.only(left: 14, right: 8),
        decoration: BoxDecoration(
          color: aktif ? Warna.mint : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: aktif ? Warna.utama : const Color(0xFF8A918C)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Warna.tinta)),
            const Icon(Icons.arrow_drop_down, color: Warna.tinta2),
          ],
        ),
      ),
    );
  }
}
