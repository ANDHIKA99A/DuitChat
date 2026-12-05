import 'package:duitchat/chat/parser.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/transaksi/periode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Kategori kat(String id, String nama, Jenis j, {String ikon = 'x'}) =>
    Kategori(id: id, nama: nama, jenis: j, ikon: ikon, warna: const Color(0xFF000000), urutan: 0);

final kategori = [
  kat('makan', 'Makan & Minum', Jenis.keluar),
  kat('jajan', 'Jajan', Jenis.keluar),
  kat('pokok', 'Kebutuhan Pokok', Jenis.keluar),
  kat('transport', 'Transport', Jenis.keluar),
  kat('tagihan', 'Tagihan & Pulsa', Jenis.keluar),
  kat('lain_k', 'Lainnya', Jenis.keluar, ikon: 'lain'),
  kat('gaji', 'Gaji', Jenis.masuk),
  kat('lain_m', 'Lainnya', Jenis.masuk, ikon: 'lain'),
];

KataKunci kk(String kata, String kategoriId, {bool pribadi = false}) =>
    KataKunci(kata: kata, kategoriId: kategoriId, pribadi: pribadi);

final kamusBawaan = [
  kk('makan', 'makan'), kk('makan siang', 'makan'), kk('bakso', 'makan'), kk('kopi', 'jajan'), kk('roti', 'jajan'),
  kk('beras', 'pokok'), kk('bensin', 'transport'), kk('parkir', 'transport'), kk('ojek', 'transport'),
  kk('listrik', 'tagihan'), kk('gaji', 'gaji'), kk('gajian', 'gaji'),
];

const cash = Dompet(id: 'cash', nama: 'Cash', tipe: 'tunai', saldoAwal: 0);
const bca = Dompet(id: 'bca', nama: 'BCA', tipe: 'bank', saldoAwal: 0);
const gopay = Dompet(id: 'gopay', nama: 'GoPay', tipe: 'ewallet', saldoAwal: 0);

/// Sabtu, 5 Desember 2026
final acuan = DateTime(2026, 12, 5, 14, 30);

ParserChat parser({List<Dompet> dompet = const [cash], List<KataKunci>? kamus}) => ParserChat(
      kategori: kategori,
      kataKunci: kamus ?? kamusBawaan,
      dompet: dompet,
      dompetDefaultId: 'cash',
      acuan: acuan,
    );

List<DrafChat> draf(String teks, {List<Dompet> dompet = const [cash], List<KataKunci>? kamus}) {
  final j = parser(dompet: dompet, kamus: kamus).jawab(teks);
  expect(j, isA<JawabanDraf>(), reason: teks);
  return (j as JawabanDraf).draf;
}

void main() {
  group('Nominal', () {
    final p = parser();
    int? n(String t) => p.bacaNominal(t)?.nilai;

    test('satuan k, rb, ribu, jt, juta', () {
      expect(n('kopi 18k'), 18000);
      expect(n('bakso 15rb'), 15000);
      expect(n('beras 25 ribu'), 25000);
      expect(n('gajian 4,5jt'), 4500000);
      expect(n('bonus 2 juta'), 2000000);
    });

    test('titik ribuan dan angka polos', () {
      expect(n('beras 15.000'), 15000);
      expect(n('beras 1.250.000'), 1250000);
      expect(n('beli sepatu 250000'), 250000);
    });

    test('angka kecil tanpa satuan dianggap ribuan', () {
      final h = p.bacaNominal('bakso 15')!;
      expect(h.nilai, 15000);
      expect(h.diasumsikan, isTrue);
    });

    test('bahasa gaul', () {
      expect(n('parkir goceng'), 5000);
      expect(n('jajan ceban'), 10000);
      expect(n('setengah juta buat kos'), 500000);
    });

    test('tanpa angka', () {
      expect(n('halo jago'), isNull);
    });
  });

  group('Tanggal', () {
    final p = parser();
    DateTime? tgl(String t) => p.bacaTanggal(t)?.tanggal;

    test('relatif', () {
      expect(tgl('kemarin makan 20k'), DateTime(2026, 12, 4));
      expect(tgl('kemarin lusa bensin 20k'), DateTime(2026, 12, 3));
      expect(tgl('3 hari lalu parkir 5k'), DateTime(2026, 12, 2));
      expect(tgl('tadi kopi 18k'), DateTime(2026, 12, 5));
    });

    test('tanggal yang belum lewat bulan ini dianggap bulan lalu', () {
      expect(tgl('tgl 3 listrik 200rb'), DateTime(2026, 12, 3));
      expect(tgl('tgl 10 listrik 200rb'), DateTime(2026, 11, 10));
      expect(tgl('bayar 25/12 50k'), DateTime(2025, 12, 25));
    });

    test('tanggal tidak valid diabaikan', () {
      expect(tgl('tgl 31/2 makan 10k'), isNull);
    });
  });

  group('Transaksi', () {
    test('satu kalimat dua transaksi', () {
      final d = draf('hari ini keluar 25k buat beras, bensin 50k');
      expect(d, hasLength(2));
      expect((d[0].nominal, d[0].kategoriId, d[0].deskripsi, d[0].jenis), (25000, 'pokok', 'Beras', Jenis.keluar));
      expect((d[1].nominal, d[1].kategoriId, d[1].deskripsi), (50000, 'transport', 'Bensin'));
      expect(d[0].tanggal, DateTime(2026, 12, 5));
    });

    test('pemasukan dengan koma desimal', () {
      final d = draf('gajian 4,5jt').single;
      expect((d.jenis, d.nominal, d.kategoriId), (Jenis.masuk, 4500000, 'gaji'));
    });

    test('kata kunci terpanjang menang', () {
      final d = draf('kemarin makan siang 32rb').single;
      expect((d.kategoriId, d.kata, d.tanggal), ('makan', 'makan siang', DateTime(2026, 12, 4)));
    });

    test('kata tak dikenal masuk Lainnya dan ditandai', () {
      final d = draf('beli sepatu 250000').single;
      expect((d.kategoriId, d.takDikenal, d.deskripsi, d.kata), ('lain_k', true, 'Sepatu', 'sepatu'));
    });

    test('potongan tanpa nominal digabung ke potongan berikutnya', () {
      final d = draf('kopi sama roti 20k').single;
      expect((d.nominal, d.deskripsi), (20000, 'Kopi roti'));
    });

    test('dompet disebut di kalimat', () {
      final d = draf('kopi 18k pakai gopay', dompet: const [cash, gopay]).single;
      expect((d.dompetId, d.deskripsi, d.dompetAsing), ('gopay', 'Kopi', null));
    });

    test('dompet populer yang belum dibuat diberi catatan', () {
      final d = draf('kopi 18k pakai gopay').single;
      expect((d.dompetId, d.dompetAsing, d.deskripsi), ('cash', 'gopay', 'Kopi'));
    });

    test('kamus pribadi menang dari kamus bawaan', () {
      final d = draf('kopi 18k', kamus: [...kamusBawaan, kk('kopi', 'makan', pribadi: true)]).single;
      expect((d.kategoriId, d.dariKamusPribadi), ('makan', true));
    });

    test('draf bisa disimpan ke JSON dan dibaca lagi', () {
      final d = draf('kemarin bensin 50k').single..status = 'tersimpan';
      final lagi = DrafChat.dariJson(d.keJson());
      expect(lagi.keJson(), d.keJson());
    });
  });

  group('Maksud pesan', () {
    test('transfer dari bank ke e-wallet', () {
      final j = parser(dompet: const [cash, bca, gopay]).jawab('transfer 100k dari bca ke gopay');
      expect(j, isA<JawabanTransfer>());
      final t = j as JawabanTransfer;
      expect((t.dariId, t.keId, t.nominal), ('bca', 'gopay', 100000));
    });

    test('tarik tunai: dari bank ke dompet tunai, bukan dari Cash', () {
      final j = parser(dompet: const [cash, bca]).jawab('tarik tunai 200k dari bca') as JawabanTransfer;
      expect((j.dariId, j.keId), ('bca', 'cash'));
    });

    test('transfer ke dompet yang belum ada dijelaskan', () {
      final j = parser().jawab('transfer 100k dari bca ke gopay');
      expect(j, isA<JawabanTeks>());
      expect(j.intent, 'transfer');
      expect((j as JawabanTeks).teks, contains('Dompetmu sekarang: Cash'));
    });

    test('laporan membaca periodenya', () {
      expect((parser().jawab('laporan minggu ini') as JawabanLaporan).periode, Periode.mingguIni);
      expect((parser().jawab('rekap bulan lalu dong') as JawabanLaporan).periode, Periode.bulanLalu);
      expect((parser().jawab('laporan') as JawabanLaporan).periode, Periode.bulanIni);
    });

    test('nabung dan pertanyaan punya maksud masing-masing', () {
      expect(parser().jawab('nabung 10k').intent, 'nabung');
      expect(parser().jawab('berapa pengeluaran minggu ini?').intent, 'tanya');
    });

    test('sapaan dan kalimat tanpa nominal memberi contoh', () {
      final halo = parser().jawab('halo') as JawabanTeks;
      expect(halo.saran, isNotEmpty);
      final bingung = parser().jawab('blablabla') as JawabanTeks;
      expect(bingung.teks, contains('belum menangkap'));
    });
  });

  group('Isi saldo', () {
    final p = parser(dompet: const [cash, bca, gopay]);

    test('berbagai cara menulis isi saldo ke dompet yang ada', () {
      for (final kalimat in ['tambah 100k ke gopay', 'isi gopay 100k', 'top up gopay 100rb', 'topup saldo gopay 100k',
          'isi saldo ke gopay 100.000', 'tambah goban ke gopay']) {
        final j = p.jawab(kalimat);
        expect(j, isA<JawabanTransfer>(), reason: kalimat);
        final t = j as JawabanTransfer;
        expect((t.dariId, t.keId), (null, 'gopay'), reason: kalimat);
      }
      expect((p.jawab('tambah 100k ke gopay') as JawabanTransfer).nominal, 100000);
      expect((p.jawab('tambah saldo cash 50k') as JawabanTransfer).keId, 'cash');
    });

    test('kalau disebut asalnya, jadi transfer antardompet', () {
      final t = p.jawab('top up gopay 100k dari bca') as JawabanTransfer;
      expect((t.dariId, t.keId, t.nominal), ('bca', 'gopay', 100000));
    });

    test('pengeluaran yang memakai kata isi tetap pengeluaran', () {
      for (final kalimat in ['isi bensin 50k pakai gopay', 'isi pulsa 20k', 'tambah kopi 10k', 'isi bensin di gopay 50k']) {
        expect(p.jawab(kalimat), isA<JawabanDraf>(), reason: kalimat);
      }
    });

    test('dompet populer yang belum dibuat diberi tahu', () {
      final j = parser().jawab('top up ovo 50k') as JawabanTeks;
      expect(j.teks, contains('Dompet "ovo" belum ada'));
    });
  });
}
