import 'package:material_ui/material_ui.dart';

import '../aset/form_aset.dart';
import '../celengan/celengan_page.dart' show KartuTarget;
import '../chat/jago.dart';
import '../data/model.dart';
import '../data/pengaturan.dart';
import '../data/toko_keuangan.dart';
import '../dompet/form_dompet.dart';
import '../laporan/laporan_page.dart';
import '../theme.dart';
import '../transaksi/form_transaksi.dart';
import '../transaksi/widget_transaksi.dart';
import '../util/format.dart';
import '../util/ikon3d.dart';
import 'arus_uang.dart';

export '../util/format.dart' show rupiah;
export 'arus_uang.dart' show bandingPengeluaran;

/// Beranda: header hijau dengan kartu saldo pilihan, kartu ringkas ber-ikon 3D,
/// grafik arus uang, lalu dompet, aset, transaksi terakhir, dan celengan.
class BerandaPage extends StatefulWidget {
  const BerandaPage({
    super.key,
    required this.toko,
    required this.pengaturan,
    required this.onLihatSemua,
    this.onBukaTransaksi,
    this.onBukaCelengan,
  });

  final TokoKeuangan toko;
  final Pengaturan pengaturan;
  final VoidCallback onLihatSemua;

  /// Buka tab Transaksi pada jenis tertentu (dari kartu Masuk/Keluar bulan ini).
  final ValueChanged<Jenis>? onBukaTransaksi;

  /// Buka tab Celengan.
  final VoidCallback? onBukaCelengan;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  final _kunciDompet = GlobalKey();
  final _kunciAset = GlobalKey();

  void _gulirKe(GlobalKey k) {
    final c = k.currentContext;
    if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final toko = widget.toko;
    final atur = widget.pengaturan;
    return ListenableBuilder(
      listenable: Listenable.merge([toko, atur]),
      builder: (context, _) {
        final h = hariIni();
        final bulan = toko.ringkasBulan(h);
        final terakhir = toko.transaksi.take(5).toList();
        final target = _targetUtama(toko);
        final opsi = opsiSaldo(toko, atur);
        final saldo = opsi.firstWhere((o) => o.kunci == atur.saldoBeranda, orElse: () => opsi.first);
        return RefreshIndicator(
          onRefresh: toko.muat,
          child: ListView(
            // Ruang bawah supaya tombol Catat tidak menutupi baris terakhir.
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              _Kepala(
                sapaan: _sapaan(toko.nama),
                saldo: saldo,
                angka: atur.uang(saldo.nilai),
                sembunyikan: atur.sembunyikan,
                onMata: () => atur.aturSembunyikan(!atur.sembunyikan),
                onPilih: () => _pilihSaldo(context, opsi, atur),
                jagoSenang: toko.transaksi.any((t) => t.tanggal == h),
                kartu: [
                  _Mini(
                    ikon: 'tunai',
                    label: 'Dompet',
                    nilai: atur.uang(toko.totalSaldo),
                    onTap: () => _gulirKe(_kunciDompet),
                  ),
                  _Mini(
                    ikon: 'emas',
                    label: 'Aset',
                    nilai: atur.uang(toko.totalAset),
                    onTap: () => _gulirKe(_kunciAset),
                  ),
                  _Mini(
                    ikon: 'naik',
                    label: 'Masuk bulan ini',
                    nilai: atur.uang(bulan.masuk),
                    onTap: () => widget.onBukaTransaksi?.call(Jenis.masuk),
                  ),
                  _Mini(
                    ikon: 'turun',
                    label: 'Keluar bulan ini',
                    nilai: atur.uang(bulan.keluar),
                    onTap: () => widget.onBukaTransaksi?.call(Jenis.keluar),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KartuArusUang(
                      toko: toko,
                      sembunyikan: atur.sembunyikan,
                      onLaporan: () => bukaLaporan(context, toko),
                    ),
                    const SizedBox(height: 28),
                    _Judul('Dompet',
                        key: _kunciDompet,
                        aksi: TextButton.icon(
                          onPressed: () => bukaFormDompet(context, toko),
                          icon: const Icon(Icons.add),
                          label: const Text('Dompet'),
                        )),
                    _Kartu(children: [
                      for (final d in toko.dompet)
                        _Baris(
                          ikon: ikon3dDompet(d.tipe, d.nama),
                          judul: d.nama,
                          sub: '${d.labelTipe} · saldo awal ${atur.uang(d.saldoAwal)}',
                          nilai: atur.uang(toko.saldoDompet(d.id)),
                          minus: toko.saldoDompet(d.id) < 0 && !atur.sembunyikan,
                          onTap: () => bukaFormDompet(context, toko, dompet: d),
                        ),
                    ]),
                    const SizedBox(height: 28),
                    _Judul('Aset',
                        key: _kunciAset,
                        aksi: toko.aset.isEmpty
                            ? null
                            : TextButton.icon(
                                onPressed: () => bukaFormAset(context, toko),
                                icon: const Icon(Icons.add),
                                label: const Text('Aset'),
                              )),
                    if (toko.aset.isEmpty)
                      KotakKosong(
                        judul: 'Belum ada aset',
                        teks: 'Catat barang berharga seperti emas, motor, atau tabungan berjangka '
                            'supaya kekayaan bersihmu terlihat utuh.',
                        aksi: FilledButton.tonal(
                          onPressed: () => bukaFormAset(context, toko),
                          child: const Text('Tambah aset'),
                        ),
                      )
                    else
                      _Kartu(children: [
                        for (final a in toko.aset)
                          _Baris(
                            ikon: ikon3dAset(a.jenis),
                            judul: a.nama,
                            sub: '${a.labelJenis} · perkiraan',
                            nilai: atur.uang(a.nilai),
                            onTap: () => bukaFormAset(context, toko, aset: a),
                          ),
                      ]),
                    const SizedBox(height: 28),
                    _Judul('Transaksi terakhir',
                        aksi: terakhir.isEmpty
                            ? null
                            : TextButton(onPressed: widget.onLihatSemua, child: const Text('Lihat semua'))),
                    if (terakhir.isEmpty)
                      KotakKosong(
                        judul: 'Belum ada transaksi',
                        teks: 'Cara tercepat: buka Chat dan ketik "beli kopi 18k". Bisa juga lewat tombol Catat.',
                        aksi: FilledButton.tonal(
                          onPressed: () => bukaFormTransaksi(context, toko),
                          child: const Text('Catat transaksi'),
                        ),
                      )
                    else
                      _Kartu(children: [
                        for (final t in terakhir)
                          BarisTransaksi(
                            toko: toko,
                            transaksi: t,
                            tampilkanTanggal: true,
                            onTap: () => bukaFormTransaksi(context, toko, awal: t),
                          ),
                      ]),
                    const SizedBox(height: 28),
                    _Judul('Celengan',
                        aksi: target == null || widget.onBukaCelengan == null
                            ? null
                            : TextButton(onPressed: widget.onBukaCelengan, child: const Text('Semua target'))),
                    if (target == null)
                      KotakKosong(
                        judul: 'Celengan masih kosong',
                        teks: 'Buat target dengan nominal harian, lalu coret tanggalnya tiap kali setor.',
                        aksi: widget.onBukaCelengan == null
                            ? null
                            : FilledButton.tonal(
                                onPressed: widget.onBukaCelengan,
                                child: const Text('Buat target celengan'),
                              ),
                      )
                    else
                      KartuTarget(toko: toko, info: toko.infoCelengan(target)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Target yang ditampilkan di Beranda: yang pertama belum tercapai, atau yang pertama.
  static Celengan? _targetUtama(TokoKeuangan toko) {
    for (final c in toko.celengan) {
      if (!toko.infoCelengan(c).tercapai) return c;
    }
    return toko.celengan.isEmpty ? null : toko.celengan.first;
  }

  static String _sapaan(String nama) {
    final jam = DateTime.now().hour;
    final waktu = jam < 11 ? 'pagi' : (jam < 15 ? 'siang' : (jam < 18 ? 'sore' : 'malam'));
    return nama.isEmpty ? 'Selamat $waktu' : 'Selamat $waktu, $nama';
  }

  Future<void> _pilihSaldo(BuildContext context, List<OpsiSaldo> opsi, Pengaturan atur) async {
    final awal = opsi.any((o) => o.kunci == atur.saldoBeranda) ? atur.saldoBeranda : opsi.first.kunci;
    final dipilih = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _LembarPilihSaldo(opsi: opsi, awal: awal, uang: atur.uang),
    );
    if (dipilih != null) await atur.aturSaldoBeranda(dipilih);
  }
}

/// Satu pilihan saldo untuk kartu besar di Beranda.
class OpsiSaldo {
  const OpsiSaldo(this.kunci, this.ikon, this.judul, this.nilai, this.sub, {this.grup = 'Ringkasan'});

  /// Disimpan di Pengaturan: `kekayaan`, `dompet`, `dompet:<id>`, `celengan:<id>`.
  final String kunci;
  final String ikon;
  final String judul;
  final int nilai;
  final String sub;
  final String grup;
}

/// Semua saldo yang bisa dipilih: ringkasan, tiap dompet, dan tiap celengan.
List<OpsiSaldo> opsiSaldo(TokoKeuangan toko, Pengaturan atur) {
  final bagian = [
    'Dompet ${atur.uang(toko.totalSaldo)}',
    if (toko.totalDiCelengan > 0) 'celengan ${atur.uang(toko.totalDiCelengan)}',
    'aset ${atur.uang(toko.totalAset)}',
  ];
  return [
    OpsiSaldo('kekayaan', 'kekayaan', 'Total kekayaan bersih', toko.kekayaanBersih, bagian.join(' + ')),
    OpsiSaldo('dompet', 'tunai', 'Total saldo dompet', toko.totalSaldo, 'Gabungan ${toko.dompet.length} dompet'),
    for (final d in toko.dompet)
      OpsiSaldo('dompet:${d.id}', ikon3dDompet(d.tipe, d.nama), d.nama, toko.saldoDompet(d.id), 'Saldo ${d.labelTipe}',
          grup: 'Dompet'),
    for (final c in toko.celengan)
      () {
        final i = toko.infoCelengan(c);
        return OpsiSaldo('celengan:${c.id}', 'emas', 'Celengan ${c.nama}', i.total,
            '${i.persen}% dari target ${atur.uang(c.target)}',
            grup: 'Celengan');
      }(),
  ];
}

const _terang = Color(0xFFF0F6EC);

/// Latar kartu kecil di atas hijau: hijau gelap transparan (kontras teks putih 7,3:1).
const _gelapTransparan = Color(0x3D14280F);

/// Header hijau: sapaan, kartu saldo putih, dan empat kartu ringkas.
class _Kepala extends StatelessWidget {
  const _Kepala({
    required this.sapaan,
    required this.saldo,
    required this.angka,
    required this.sembunyikan,
    required this.onMata,
    required this.onPilih,
    required this.jagoSenang,
    required this.kartu,
  });

  final String sapaan;
  final OpsiSaldo saldo;
  final String angka;
  final bool sembunyikan;
  final VoidCallback onMata;
  final VoidCallback onPilih;
  final bool jagoSenang;
  final List<Widget> kartu;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      decoration: const BoxDecoration(
        color: Warna.utama,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Text(sapaan,
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
              Jago(ukuran: 52, senang: jagoSenang),
            ],
          ),
          const SizedBox(height: 10),
          // Kartu saldo putih: angka utama yang dipilih sendiri lewat tombol titik tiga.
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 6, 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    KotakIkon3D(saldo.ikon, ukuran: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(saldo.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Warna.tinta2, fontWeight: FontWeight.w700)),
                    ),
                    IconButton(
                      tooltip: sembunyikan ? 'Tampilkan nominal' : 'Sembunyikan nominal',
                      onPressed: onMata,
                      color: Warna.tinta2,
                      icon: Icon(sembunyikan ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                    IconButton(
                      tooltip: 'Pilih saldo yang ditampilkan',
                      onPressed: onPilih,
                      color: Warna.tinta2,
                      icon: const Icon(Icons.more_vert),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(angka,
                        style: TextStyle(
                            color: saldo.nilai < 0 && !sembunyikan ? Warna.merah : Warna.tinta,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5)),
                  ),
                ),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text(saldo.sub, style: const TextStyle(color: Warna.tinta2, fontSize: 13)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < kartu.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: kartu[i]),
                const SizedBox(width: 10),
                Expanded(child: i + 1 < kartu.length ? kartu[i + 1] : const SizedBox()),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu kecil di header: bisa diketuk untuk melompat ke bagian terkait.
class _Mini extends StatelessWidget {
  const _Mini({required this.ikon, required this.label, required this.nilai, required this.onTap});

  final String ikon;
  final String label;
  final String nilai;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _gelapTransparan,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Row(
            children: [
              Ikon3D(ikon, ukuran: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _terang, fontWeight: FontWeight.w600)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(nilai, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lembar "Pilih saldo yang ditampilkan": kartu pilihan berikon 3D, lalu Simpan.
class _LembarPilihSaldo extends StatefulWidget {
  const _LembarPilihSaldo({required this.opsi, required this.awal, required this.uang});

  final List<OpsiSaldo> opsi;
  final String awal;
  final String Function(num) uang;

  @override
  State<_LembarPilihSaldo> createState() => _LembarPilihSaldoState();
}

class _LembarPilihSaldoState extends State<_LembarPilihSaldo> {
  late String _pilih = widget.awal;

  @override
  Widget build(BuildContext context) {
    final isi = <Widget>[];
    String? grup;
    for (final o in widget.opsi) {
      if (o.grup != grup) {
        grup = o.grup;
        isi.add(Padding(
          padding: EdgeInsets.fromLTRB(4, isi.isEmpty ? 0 : 14, 4, 8),
          child: Text(grup, style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta2)),
        ));
      }
      isi.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _KartuOpsi(
          opsi: o,
          nilai: widget.uang(o.nilai),
          terpilih: o.kunci == _pilih,
          onTap: () => setState(() => _pilih = o.kunci),
        ),
      ));
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Pilih saldo yang ditampilkan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
            const SizedBox(height: 4),
            const Text('Angka ini yang muncul paling besar di Beranda. Pilihan disimpan di HP ini.',
                style: TextStyle(color: Warna.tinta2)),
            const SizedBox(height: 14),
            Flexible(child: ListView(shrinkWrap: true, children: isi)),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => Navigator.pop(context, _pilih), child: const Text('Simpan')),
          ],
        ),
      ),
    );
  }
}

class _KartuOpsi extends StatelessWidget {
  const _KartuOpsi({required this.opsi, required this.nilai, required this.terpilih, required this.onTap});

  final OpsiSaldo opsi;
  final String nilai;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bentuk = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: terpilih ? Warna.utama : Warna.garis, width: terpilih ? 2 : 1),
    );
    return Semantics(
      selected: terpilih,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: terpilih ? Warna.mint2 : Colors.white,
        shape: bentuk,
        child: InkWell(
          customBorder: bentuk,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                KotakIkon3D(opsi.ikon, ukuran: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(opsi.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
                      Text(nilai, style: const TextStyle(color: Warna.tinta2)),
                    ],
                  ),
                ),
                Icon(terpilih ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: terpilih ? Warna.utama : Warna.tinta2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks, {super.key, this.aksi});

  final String teks;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(teks, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Warna.tinta)),
          ),
          ?aksi,
        ],
      ),
    );
  }
}

/// Kartu putih bersudut lebar berisi baris-baris daftar, dipisah garis tipis.
class _Kartu extends StatelessWidget {
  const _Kartu({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Warna.garis),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 72, color: Warna.garis),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.ikon,
    required this.judul,
    required this.sub,
    required this.nilai,
    required this.onTap,
    this.minus = false,
  });

  final String ikon;
  final String judul;
  final String sub;
  final String nilai;
  final bool minus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 68,
      contentPadding: const EdgeInsets.only(left: 14, right: 8),
      onTap: onTap,
      leading: KotakIkon3D(ikon, ukuran: 44),
      title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(sub),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(nilai,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: minus ? Warna.merah : Warna.tinta)),
          const Icon(Icons.chevron_right, color: Warna.tinta2),
        ],
      ),
    );
  }
}
