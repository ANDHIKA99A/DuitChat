import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/pesan_error.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/isi_tombol.dart';
import '../transaksi/form_transaksi.dart' show nominalMaksimal;
import '../util/format.dart';

/// Form buat/ubah target celengan dari bawah layar. Mengembalikan pesan berhasil, atau `null` kalau batal.
Future<String?> bukaFormCelengan(BuildContext context, TokoKeuangan toko, {Celengan? celengan}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => FormCelengan(toko: toko, celengan: celengan),
    );

class FormCelengan extends StatefulWidget {
  const FormCelengan({super.key, required this.toko, this.celengan});

  final TokoKeuangan toko;
  final Celengan? celengan;

  @override
  State<FormCelengan> createState() => _FormCelenganState();
}

class _FormCelenganState extends State<FormCelengan> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.celengan?.nama ?? '');
  late final _target = TextEditingController(text: widget.celengan == null ? '' : angkaRibuan(widget.celengan!.target));
  late final _harian = TextEditingController(text: widget.celengan == null ? '' : angkaRibuan(widget.celengan!.harian));
  late DateTime _mulai = widget.celengan?.mulai ?? hariIni();
  bool _memproses = false;
  bool _berhasil = false;
  String? _error;

  bool get _ubah => widget.celengan != null;

  @override
  void dispose() {
    _nama.dispose();
    _target.dispose();
    _harian.dispose();
    super.dispose();
  }

  /// "Selesai dalam 75 hari, Rabu, 18 Februari 2027" (kalau angkanya sudah lengkap).
  String? get _perkiraan {
    final t = bacaNominal(_target.text), h = bacaNominal(_harian.text);
    if (t == null || h == null || t <= 0 || h <= 0 || h > t) return null;
    final c = Celengan(id: '', nama: '', target: t, harian: h, mulai: _mulai, dibuat: _mulai);
    return 'Selesai dalam ${c.jumlahHari} hari, ${tanggalPanjang(c.sampai)}.';
  }

  Future<void> _pilihMulai() async {
    final awal = hariIni();
    final t = await showDatePicker(
      context: context,
      initialDate: _mulai,
      firstDate: DateTime(awal.year - 1),
      lastDate: DateTime(awal.year + 1, 12, 31),
      helpText: 'Mulai nabung',
    );
    if (t != null) setState(() => _mulai = tanggalSaja(t));
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _memproses = true);
    final sejak = Stopwatch()..start();
    final nama = _nama.text.trim();
    final target = bacaNominal(_target.text)!, harian = bacaNominal(_harian.text)!;
    try {
      if (_ubah) {
        await widget.toko.ubahCelengan(widget.celengan!.id, nama: nama, target: target, harian: harian, mulai: _mulai);
      } else {
        await widget.toko.tambahCelengan(nama: nama, target: target, harian: harian, mulai: _mulai);
      }
      await jedaSelesai(sejak, () {
        if (mounted) setState(() => _berhasil = true);
      });
      if (mounted) Navigator.of(context).pop(_ubah ? 'Target disimpan.' : 'Target "$nama" dibuat. Yuk mulai nabung!');
    } catch (e) {
      if (mounted) {
        setState(() {
          _memproses = false;
          _error = pesanErrorData(e);
        });
      }
    }
  }

  Future<void> _hapus() async {
    final c = widget.celengan!;
    final terkumpul = widget.toko.infoCelengan(c).total;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Hapus target ${c.nama}?'),
        content: Text(terkumpul > 0
            ? 'Uang ${rupiah(terkumpul)} di celengan ini kembali ke saldo dompet asalnya. '
                'Kalau uangnya sudah dipakai beli sesuatu, catat sebagai pengeluaran setelah ini. '
                'Tindakan ini tidak bisa dibatalkan.'
            : 'Target ini belum ada setorannya. Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            style: TextButton.styleFrom(foregroundColor: Warna.merah),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    setState(() {
      _memproses = true;
      _error = null;
    });
    try {
      await widget.toko.hapusCelengan(c.id);
      if (mounted) {
        Navigator.of(context).pop(
            terkumpul > 0 ? 'Target dihapus. ${rupiah(terkumpul)} kembali ke dompet.' : 'Target ${c.nama} dihapus.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _memproses = false;
          _error = pesanErrorData(e, aksi: 'menghapus');
        });
      }
    }
  }

  String? _cekNominal(String? v) {
    final n = bacaNominal(v ?? '');
    if (n == null || n <= 0) return 'Isi nominalnya dulu';
    if (n > nominalMaksimal) return 'Nominal terlalu besar. Cek lagi jumlah nolnya.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final perkiraan = _perkiraan;
    const nominal = [FormatRibuan()];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_ubah ? 'Edit target' : 'Target nabung baru',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
              const SizedBox(height: 4),
              const Text('Nabung sedikit tiap hari. Tiap tanggal yang sudah disetor akan dicoret di kalender.',
                  style: TextStyle(color: Warna.tinta2)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nama,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nama target', hintText: 'Contoh: HP baru'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Beri nama targetnya' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _target,
                keyboardType: TextInputType.number,
                inputFormatters: nominal,
                decoration: const InputDecoration(labelText: 'Total target', prefixText: 'Rp'),
                onChanged: (_) => setState(() {}),
                validator: _cekNominal,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _harian,
                keyboardType: TextInputType.number,
                inputFormatters: nominal,
                decoration: const InputDecoration(labelText: 'Nabung per hari', prefixText: 'Rp'),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final e = _cekNominal(v);
                  if (e != null) return e;
                  final t = bacaNominal(_target.text);
                  if (t != null && bacaNominal(v!)! > t) return 'Tidak boleh lebih dari total target';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _memproses ? null : _pilihMulai,
                icon: const Icon(Icons.event_outlined),
                label: Text('Mulai: ${tanggalPanjang(_mulai)}'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), alignment: Alignment.centerLeft),
              ),
              if (perkiraan != null) ...[
                const SizedBox(height: 10),
                Text(perkiraan, style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.utama)),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: Warna.merah)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _memproses ? null : _simpan,
                child: IsiTombol(_ubah ? 'Simpan' : 'Buat target', memproses: _memproses, berhasil: _berhasil),
              ),
              if (_ubah) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _memproses ? null : _hapus,
                  style: TextButton.styleFrom(foregroundColor: Warna.merah, minimumSize: const Size.fromHeight(48)),
                  child: const Text('Hapus target'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
