import 'package:material_ui/material_ui.dart';

import '../aset/form_aset.dart';
import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../dompet/form_dompet.dart';
import '../laporan/laporan_page.dart';
import '../theme.dart';
import '../transaksi/form_transaksi.dart';
import '../transaksi/widget_transaksi.dart';
import '../util/format.dart';

export '../util/format.dart' show rupiah;

/// Beranda: total saldo, kekayaan bersih, pemasukan/pengeluaran bulan ini, dompet, aset, dan transaksi terakhir.
/// Versi lengkap seperti prototipe (header hijau, pill, Mode AI) menyusul di Minggu 4.
class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key, required this.toko, required this.onLihatSemua});

  final TokoKeuangan toko;
  final VoidCallback onLihatSemua;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: toko,
      builder: (context, _) {
        final bulan = toko.ringkasBulan(hariIni());
        final terakhir = toko.transaksi.take(5).toList();
        return RefreshIndicator(
          onRefresh: toko.muat,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(toko.nama.isEmpty ? 'Halo!' : 'Halo, ${toko.nama}!',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Warna.tinta)),
              Text(tanggalPanjang(hariIni()), style: const TextStyle(color: Warna.tinta2)),
              const SizedBox(height: 16),
              _KartuSaldo(
                total: toko.totalSaldo,
                diCelengan: toko.totalDiCelengan,
                aset: toko.totalAset,
                masuk: bulan.masuk,
                keluar: bulan.keluar,
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => bukaLaporan(context, toko),
                icon: const Icon(Icons.pie_chart_outline),
                label: const Text('Lihat laporan & diagram'),
              ),
              const SizedBox(height: 24),
              _Judul('Dompet',
                  aksi: TextButton.icon(
                    onPressed: () => bukaFormDompet(context, toko),
                    icon: const Icon(Icons.add),
                    label: const Text('Dompet'),
                  )),
              KartuDaftar(children: [
                for (final d in toko.dompet)
                  ListTile(
                    minTileHeight: 64,
                    onTap: () => bukaFormDompet(context, toko, dompet: d),
                    leading: CircleAvatar(
                      backgroundColor: Warna.mint,
                      child: Icon(ikonDompet(d.tipe), color: Warna.utama),
                    ),
                    title: Text(d.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${d.labelTipe} · saldo awal ${rupiah(d.saldoAwal)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(rupiah(toko.saldoDompet(d.id)),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const Icon(Icons.chevron_right, color: Warna.tinta2),
                      ],
                    ),
                  ),
              ]),
              const SizedBox(height: 24),
              _Judul('Aset',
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
                KartuDaftar(children: [
                  for (final a in toko.aset)
                    ListTile(
                      minTileHeight: 64,
                      onTap: () => bukaFormAset(context, toko, aset: a),
                      leading: CircleAvatar(
                        backgroundColor: Warna.mint,
                        child: Icon(ikonAset(a.jenis), color: Warna.utama),
                      ),
                      title: Text(a.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${a.labelJenis} · perkiraan'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(rupiah(a.nilai), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          const Icon(Icons.chevron_right, color: Warna.tinta2),
                        ],
                      ),
                    ),
                ]),
              const SizedBox(height: 24),
              _Judul('Transaksi terakhir',
                  aksi: terakhir.isEmpty ? null : TextButton(onPressed: onLihatSemua, child: const Text('Lihat semua'))),
              if (terakhir.isEmpty)
                KotakKosong(
                  judul: 'Belum ada transaksi',
                  teks: 'Catat pengeluaran atau pemasukan pertamamu. Saldo dompet ikut terhitung otomatis.',
                  aksi: FilledButton.tonal(
                    onPressed: () => bukaFormTransaksi(context, toko),
                    child: const Text('Catat transaksi'),
                  ),
                )
              else
                KartuDaftar(children: [
                  for (final t in terakhir)
                    BarisTransaksi(
                      toko: toko,
                      transaksi: t,
                      tampilkanTanggal: true,
                      onTap: () => bukaFormTransaksi(context, toko, awal: t),
                    ),
                ]),
            ],
          ),
        );
      },
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks, {this.aksi});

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

/// Kartu hijau sage: total saldo semua dompet, plus masuk/keluar bulan ini.
class _KartuSaldo extends StatelessWidget {
  const _KartuSaldo({
    required this.total,
    required this.diCelengan,
    required this.aset,
    required this.masuk,
    required this.keluar,
  });

  final int total;

  /// Uang di celengan sudah keluar dari saldo dompet, jadi ditampilkan terpisah.
  final int diCelengan;
  final int aset;
  final int masuk;
  final int keluar;

  @override
  Widget build(BuildContext context) {
    const terang = Color(0xFFF0F6EC);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(color: Warna.utama, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total saldo dompet', style: TextStyle(color: terang)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(rupiah(total),
                style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
          ),
          if (diCelengan > 0 || aset > 0) ...[
            const SizedBox(height: 6),
            Text('Kekayaan bersih ${rupiah(total + diCelengan + aset)}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            Text(
              ['dompet', if (diCelengan > 0) 'celengan ${rupiah(diCelengan)}', if (aset > 0) 'aset ${rupiah(aset)}'].join(' + '),
              style: const TextStyle(color: terang, fontSize: 13),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _Mini(label: 'Masuk ${namaBulan(hariIni()).split(' ').first}', nilai: masuk, jenis: Jenis.masuk)),
              const SizedBox(width: 10),
              Expanded(child: _Mini(label: 'Keluar ${namaBulan(hariIni()).split(' ').first}', nilai: keluar, jenis: Jenis.keluar)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.nilai, required this.jenis});

  final String label;
  final int nilai;
  final Jenis jenis;

  @override
  Widget build(BuildContext context) {
    final masuk = jenis == Jenis.masuk;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(masuk ? Icons.south_west : Icons.north_east, size: 18, color: masuk ? Warna.utama : Warna.merah),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Warna.tinta2)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(rupiah(nilai),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
