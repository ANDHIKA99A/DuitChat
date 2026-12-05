import 'package:material_ui/material_ui.dart';

import '../celengan/celengan_page.dart';
import '../data/model.dart';
import '../data/pesan_error.dart';
import '../data/toko_keuangan.dart';
import '../laporan/laporan_page.dart';
import '../theme.dart';
import '../transaksi/form_transaksi.dart';
import '../transaksi/periode.dart';
import '../transaksi/widget_transaksi.dart';
import '../util/format.dart';
import 'daftar_perintah.dart';
import 'jago.dart';
import 'parser.dart';
import 'pengendali_chat.dart';

/// Chat dengan Jago: tulis transaksi seperti ngobrol, lalu cek kartunya sebelum disimpan.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.chat});

  final PengendaliChat chat;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ketik = TextEditingController();
  final _fokus = FocusNode();

  PengendaliChat get _chat => widget.chat;
  TokoKeuangan get _toko => widget.chat.toko;

  @override
  void initState() {
    super.initState();
    _chat.muatSekaliSaja();
  }

  @override
  void dispose() {
    _ketik.dispose();
    _fokus.dispose();
    super.dispose();
  }

  void _galat(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesanErrorData(e))));
  }

  Future<void> _bukaPerintah() async {
    final pilih = await bukaDaftarPerintah(context);
    if (pilih == null || !mounted) return;
    _ketik.value = TextEditingValue(text: pilih, selection: TextSelection.collapsed(offset: pilih.length));
    _fokus.requestFocus();
  }

  Future<void> _kirim([String? teks]) async {
    final isi = teks ?? _ketik.text;
    if (isi.trim().isEmpty) return;
    if (teks == null) _ketik.clear();
    try {
      await _chat.kirim(isi);
    } catch (e) {
      // Pesan gagal tersimpan: kembalikan teksnya supaya tidak perlu mengetik ulang.
      if (teks == null && _ketik.text.isEmpty) _ketik.text = isi;
      _galat(e);
    }
  }

  Future<void> _aksi(Future<void> Function() kerja) async {
    try {
      await kerja();
    } catch (e) {
      _galat(e);
    }
  }

  void _edit(PesanChat p, DrafChat d) {
    bukaFormTransaksi(
      context,
      _toko,
      isiAwal: d.keDraftTransaksi(),
      onSimpan: (ubahan) => _chat.simpanDraf(p, d.id, ubahan: ubahan),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_chat, _toko]),
      builder: (context, _) {
        final Widget isi;
        if (_chat.status == StatusMuat.memuat && _chat.pesan.isEmpty) {
          isi = const Center(child: CircularProgressIndicator());
        } else if (_chat.status == StatusMuat.gagal && _chat.pesan.isEmpty) {
          isi = Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Riwayat chat belum bisa dimuat. Cek koneksi internet.', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _chat.muat, child: const Text('Coba lagi')),
                ],
              ),
            ),
          );
        } else if (_chat.pesan.isEmpty) {
          isi = _Sapaan(onPilih: _kirim, onDaftar: _bukaPerintah);
        } else {
          final daftar = _chat.pesan.reversed.toList();
          isi = ListView.builder(
            reverse: true,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            itemCount: daftar.length + (_chat.mengirim ? 1 : 0),
            itemBuilder: (context, i) {
              if (_chat.mengirim && i == 0) return const _BarisBot(child: _Mengetik());
              final p = daftar[i - (_chat.mengirim ? 1 : 0)];
              return p.peran == Peran.user ? _GelembungUser(p.isi) : _pesanBot(p);
            },
          );
        }
        return Column(
          children: [
            Expanded(child: isi),
            _Penulis(
              ketik: _ketik,
              fokus: _fokus,
              aktif: !_chat.mengirim && _chat.status == StatusMuat.siap,
              onKirim: () => _kirim(),
              onPerintah: _bukaPerintah,
            ),
          ],
        );
      },
    );
  }

  Widget _pesanBot(PesanChat p) {
    final payload = p.payload;
    switch (payload?['jenis']) {
      case JenisPayload.draf:
        final draf = PengendaliChat.drafDari(p);
        return _BarisBot(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GelembungBot(draf.any((d) => d.terbuka) ? p.isi : 'Aku menemukan ${draf.length} transaksi.',
                  dariAi: payload!['ai'] == true),
              for (final d in draf)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _KartuDraf(
                    toko: _toko,
                    draf: d,
                    sibuk: _chat.sedangDiproses.contains(d.id),
                    onSimpan: () => _aksi(() => _chat.simpanDraf(p, d.id)),
                    onEdit: () => _edit(p, d),
                    onBatal: () => _aksi(() => _chat.batalDraf(p, d.id)),
                  ),
                ),
            ],
          ),
        );
      case JenisPayload.transfer:
        return _BarisBot(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (payload!['status'] == 'draf') _GelembungBot(p.isi),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _KartuTransfer(
                  toko: _toko,
                  data: payload,
                  sibuk: _chat.sedangDiproses.contains(p.id),
                  onSimpan: () => _aksi(() => _chat.simpanTransfer(p)),
                  onBatal: () => _aksi(() => _chat.batalTransfer(p)),
                ),
              ),
            ],
          ),
        );
      case JenisPayload.laporan:
        final periode = Periode.values.asNameMap()[payload!['periode']] ?? Periode.bulanIni;
        final acuan = payload['acuan'] is String ? bacaTanggalISO(payload['acuan'] as String) : null;
        return _BarisBot(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GelembungBot(p.isi),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => bukaLaporan(context, _toko, periode: periode, acuan: acuan),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                icon: const Icon(Icons.pie_chart_outline),
                label: const Text('Buka laporan'),
              ),
            ],
          ),
        );
      case JenisPayload.celengan:
        final id = payload!['id'] as String?;
        final ada = id != null && _toko.celenganById(id) != null;
        return _BarisBot(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GelembungBot(p.isi),
              if (ada) ...[
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: () => bukaDetailCelengan(context, _toko, id),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text('Lihat kalender'),
                ),
              ],
            ],
          ),
        );
      default:
        final saran = (payload?['saran'] as List?)?.cast<String>() ?? const [];
        return _BarisBot(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GelembungBot(p.isi, dariAi: payload?['ai'] == true),
              if (saran.isNotEmpty) ...[
                const SizedBox(height: 8),
                _Saran(saran: saran, onPilih: _kirim),
              ],
            ],
          ),
        );
    }
  }
}

// ---------------- Bagian-bagian chat ----------------

class _Sapaan extends StatelessWidget {
  const _Sapaan({required this.onPilih, required this.onDaftar});

  final ValueChanged<String> onPilih;
  final VoidCallback onDaftar;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
      children: [
        const Center(child: Jago(ukuran: 104)),
        const SizedBox(height: 12),
        const Text('Halo, aku Jago',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Warna.tinta)),
        const SizedBox(height: 6),
        const Text(
          'Tulis pengeluaran, pemasukan, atau transfer seperti ngobrol biasa. '
          'Aku tunjukkan dulu hasilnya, kamu yang memutuskan disimpan atau tidak.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Warna.tinta2),
        ),
        const SizedBox(height: 18),
        Center(child: _Saran(saran: contohKalimat, onPilih: onPilih, tengah: true)),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: onDaftar,
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Lihat semua perintah'),
          ),
        ),
      ],
    );
  }
}

class _Saran extends StatelessWidget {
  const _Saran({required this.saran, required this.onPilih, this.tengah = false});

  final List<String> saran;
  final ValueChanged<String> onPilih;
  final bool tengah;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: tengah ? WrapAlignment.center : WrapAlignment.start,
      children: [
        for (final s in saran)
          ActionChip(
            label: Text(s),
            onPressed: () => onPilih(s),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Warna.garisMint),
          ),
      ],
    );
  }
}

class _GelembungUser extends StatelessWidget {
  const _GelembungUser(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        margin: const EdgeInsets.only(left: 48, top: 6, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: const BoxDecoration(
          color: Warna.utama,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(6),
          ),
        ),
        child: Text(teks, style: const TextStyle(color: Colors.white, fontSize: 15)),
      ),
    );
  }
}

/// Baris pesan bot: foto Jago di kiri, isi di kanan.
class _BarisBot extends StatelessWidget {
  const _BarisBot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 6, right: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Jago(ukuran: 34),
          const SizedBox(width: 8),
          Expanded(child: Align(alignment: Alignment.centerLeft, child: child)),
        ],
      ),
    );
  }
}

class _GelembungBot extends StatelessWidget {
  const _GelembungBot(this.teks, {this.dariAi = false});

  final String teks;

  /// Jawaban dibuat AI: diberi label supaya pengguna tahu angkanya perlu dicek.
  final bool dariAi;

  @override
  Widget build(BuildContext context) {
    final gelembung = _isi();
    if (!dariAi) return gelembung;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        gelembung,
        const Padding(
          padding: EdgeInsets.only(top: 4, left: 4),
          child: Text('Dibantu AI, cek lagi angkanya.', style: TextStyle(fontSize: 12, color: Warna.tinta2)),
        ),
      ],
    );
  }

  Widget _isi() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Warna.garis),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
      ),
      child: Text(teks, style: const TextStyle(color: Warna.tinta, fontSize: 15)),
    );
  }
}

class _Mengetik extends StatelessWidget {
  const _Mengetik();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Jago sedang membalas',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Warna.garis),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2.2, color: Warna.utama),
        ),
      ),
    );
  }
}

/// Kotak putih bergaris untuk kartu draf dan transfer.
class _Kartu extends StatelessWidget {
  const _Kartu({required this.child, this.redup = false});

  final Widget child;
  final bool redup;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: redup ? Warna.mint2 : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: redup ? Warna.garis : Warna.garisMint, width: 1.5),
      ),
      child: child,
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Warna.peach2, borderRadius: BorderRadius.circular(12)),
      child: Text(teks, style: const TextStyle(fontSize: 13, color: Color(0xFF7A3410))),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.isi);

  final String label;
  final Widget isi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(width: 72, child: Text(label, style: const TextStyle(color: Warna.tinta2, fontSize: 13))),
          Expanded(child: isi),
        ],
      ),
    );
  }
}

/// Status akhir kartu: "Tercatat" atau "Batal".
class _KartuSelesai extends StatelessWidget {
  const _KartuSelesai({required this.judul, required this.nominal, required this.sub, required this.batal, this.warna});

  final String judul;
  final String nominal;
  final String sub;
  final bool batal;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    final coret = batal ? TextDecoration.lineThrough : null;
    return _Kartu(
      redup: true,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta, decoration: coret)),
                    ),
                    Text(nominal,
                        style: TextStyle(
                            fontWeight: FontWeight.w800, color: batal ? Warna.tinta2 : warna, decoration: coret)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(fontSize: 13, color: Warna.tinta2)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: batal ? Warna.tinta2 : Warna.utama, width: 1.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(batal ? 'Batal' : 'Tercatat',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w800, color: batal ? Warna.tinta2 : Warna.utama)),
          ),
        ],
      ),
    );
  }
}

class _Tombol extends StatelessWidget {
  const _Tombol({required this.sibuk, required this.onSimpan, required this.onBatal, this.onEdit});

  final bool sibuk;
  final VoidCallback onSimpan;
  final VoidCallback? onEdit;
  final VoidCallback onBatal;

  @override
  Widget build(BuildContext context) {
    const ukuran = Size(0, 44);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton(
            onPressed: sibuk ? null : onSimpan,
            style: FilledButton.styleFrom(minimumSize: ukuran, padding: const EdgeInsets.symmetric(horizontal: 18)),
            child: sibuk
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Text('Simpan'),
          ),
          if (onEdit != null)
            OutlinedButton(
              onPressed: sibuk ? null : onEdit,
              style: OutlinedButton.styleFrom(minimumSize: ukuran),
              child: const Text('Edit'),
            ),
          TextButton(
            onPressed: sibuk ? null : onBatal,
            style: TextButton.styleFrom(minimumSize: ukuran),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }
}

class _KartuDraf extends StatelessWidget {
  const _KartuDraf({
    required this.toko,
    required this.draf,
    required this.sibuk,
    required this.onSimpan,
    required this.onEdit,
    required this.onBatal,
  });

  final TokoKeuangan toko;
  final DrafChat draf;
  final bool sibuk;
  final VoidCallback onSimpan;
  final VoidCallback onEdit;
  final VoidCallback onBatal;

  @override
  Widget build(BuildContext context) {
    final d = draf;
    final k = toko.kategoriById(d.kategoriId);
    final dompet = toko.dompetById(d.dompetId);
    final masuk = d.jenis == Jenis.masuk;
    final warna = masuk ? Warna.utama : Warna.merah;
    final nominal = '${masuk ? '+' : '−'}${rupiah(d.nominal)}';

    if (!d.terbuka) {
      return _KartuSelesai(
        judul: d.deskripsi,
        nominal: nominal,
        warna: warna,
        batal: d.status == 'batal',
        sub: d.status == 'batal'
            ? 'Tidak dicatat'
            : '${k?.nama ?? '-'} · ${dompet?.nama ?? '-'} · ${tanggalRelatif(d.tanggal)}',
      );
    }

    final catatan = <String>[
      if (d.tebakanAi)
        'Kategori ditebak AI dari "${d.kata}". Kalau kurang pas, ganti lewat Edit. Setelah disimpan, aku ingat.'
      else if (d.takDikenal)
        '"${d.kata}" belum ada di kamus, jadi masuk Lainnya. Ketuk Edit untuk memilih kategori, nanti aku ingat.',
      if (d.dompetAsing != null)
        'Dompet "${d.dompetAsing}" belum ada, jadi dicatat ke ${dompet?.nama ?? 'dompet utama'}. '
            'Tambah dompetnya di Beranda, bagian Dompet.',
      if (d.diasumsikan) 'Nominal ditulis tanpa satuan, aku anggap ${rupiah(d.nominal)}.',
      if (d.dompetId.isNotEmpty && dompet == null) 'Dompetnya sudah dihapus. Ketuk Edit untuk memilih dompet lain.',
    ];

    return _Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(masuk ? Icons.south_west : Icons.north_east, size: 16, color: warna),
              const SizedBox(width: 4),
              Text(d.jenis.label, style: TextStyle(fontWeight: FontWeight.w700, color: warna, fontSize: 13)),
              const Spacer(),
              Text(tanggalRelatif(d.tanggal), style: const TextStyle(color: Warna.tinta2, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 4),
          Text(nominal, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: warna)),
          _Baris(
            'Kategori',
            Row(children: [
              IkonKategori(kategori: k, ukuran: 24),
              const SizedBox(width: 6),
              Flexible(child: Text(k?.nama ?? '-', style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
          _Baris('Dompet', Text(dompet?.nama ?? '-', style: const TextStyle(fontWeight: FontWeight.w600))),
          _Baris('Catatan', Text(d.deskripsi, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (d.dariKamusPribadi)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Kategori diambil dari kamus pribadimu.', style: TextStyle(fontSize: 12, color: Warna.tinta2)),
            ),
          for (final c in catatan) _Catatan(c),
          _Tombol(
            sibuk: sibuk,
            onSimpan: dompet == null ? onEdit : onSimpan,
            onEdit: onEdit,
            onBatal: onBatal,
          ),
        ],
      ),
    );
  }
}

class _KartuTransfer extends StatelessWidget {
  const _KartuTransfer({
    required this.toko,
    required this.data,
    required this.sibuk,
    required this.onSimpan,
    required this.onBatal,
  });

  final TokoKeuangan toko;
  final Map<String, dynamic> data;
  final bool sibuk;
  final VoidCallback onSimpan;
  final VoidCallback onBatal;

  @override
  Widget build(BuildContext context) {
    final dariId = data['dari'] as String?;
    final isiSaldo = dariId == null;
    final dari = isiSaldo ? null : toko.dompetById(dariId);
    final ke = toko.dompetById(data['ke'] as String);
    final nominal = (data['nominal'] as num).toInt();
    final tanggal = bacaTanggalISO(data['tanggal'] as String);
    final status = data['status'] as String;
    final judul = isiSaldo ? 'Isi saldo ${ke?.nama ?? '-'}' : '${dari?.nama ?? '-'} ke ${ke?.nama ?? '-'}';

    if (status != 'draf') {
      return _KartuSelesai(
        judul: judul,
        nominal: rupiah(nominal),
        batal: status == 'batal',
        sub: status == 'batal'
            ? 'Tidak dicatat'
            : '${isiSaldo ? 'Isi saldo' : 'Transfer'} · ${tanggalRelatif(tanggal)}',
      );
    }
    final dompetHilang = ke == null || (!isiSaldo && dari == null);
    const tebal = TextStyle(fontWeight: FontWeight.w600);
    return _Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isiSaldo ? Icons.add_card_outlined : Icons.swap_horiz, size: 18, color: Warna.tinta),
              const SizedBox(width: 4),
              Text(isiSaldo ? 'Isi saldo' : 'Transfer antardompet',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta, fontSize: 13)),
              const Spacer(),
              Text(tanggalRelatif(tanggal), style: const TextStyle(color: Warna.tinta2, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 4),
          Text(rupiah(nominal),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Warna.tinta)),
          if (isiSaldo)
            _Baris('Ke', Text('${ke?.nama ?? '-'}  (saldo ${rupiah(toko.saldoDompet(ke?.id ?? ''))})', style: tebal))
          else ...[
            _Baris('Dari', Text('${dari?.nama ?? '-'}  (saldo ${rupiah(toko.saldoDompet(dari?.id ?? ''))})',
                style: tebal)),
            _Baris('Ke', Text(ke?.nama ?? '-', style: tebal)),
          ],
          _Catatan(dompetHilang
              ? 'Dompetnya sudah dihapus, jadi ini tidak bisa disimpan.'
              : isiSaldo
                  ? 'Uang dari luar DuitChat. Saldo bertambah, tapi tidak dihitung sebagai pemasukan. '
                      'Kalau dari dompet lain, tulis "dari bca" di kalimatnya.'
                  : 'Transfer tidak dihitung sebagai pemasukan atau pengeluaran.'),
          _Tombol(sibuk: sibuk, onSimpan: dompetHilang ? onBatal : onSimpan, onBatal: onBatal),
        ],
      ),
    );
  }
}

class _Penulis extends StatelessWidget {
  const _Penulis({required this.ketik, required this.fokus, required this.aktif, required this.onKirim, required this.onPerintah});

  final TextEditingController ketik;
  final FocusNode fokus;
  final bool aktif;
  final VoidCallback onPerintah;
  final VoidCallback onKirim;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB( 4, 8, 8, 8),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Daftar perintah',
              onPressed: onPerintah,
              style: IconButton.styleFrom(minimumSize: const Size(44, 48)),
              icon: const Icon(Icons.menu_book_outlined, color: Warna.utama),
            ),
            Expanded(
              child: TextField(
                controller: ketik,
                focusNode: fokus,
                minLines: 1,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => aktif ? onKirim() : null,
                decoration: const InputDecoration(
                  hintText: 'mis. kopi 18k, bensin 50k',
                  counterText: '',
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Kirim',
              onPressed: aktif ? onKirim : null,
              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
