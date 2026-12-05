import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/pesan_error.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/isi_tombol.dart';
import '../transaksi/form_transaksi.dart' show nominalMaksimal;
import '../util/format.dart';
import '../util/ikon3d.dart';

/// Form tambah/ubah aset dari bawah layar. [aset] diisi untuk mengubah.
Future<void> bukaFormAset(BuildContext context, TokoKeuangan toko, {Aset? aset}) async {
  final messenger = ScaffoldMessenger.of(context);
  final pesan = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => FormAset(toko: toko, aset: aset),
  );
  if (pesan != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }
}

class FormAset extends StatefulWidget {
  const FormAset({super.key, required this.toko, this.aset});

  final TokoKeuangan toko;
  final Aset? aset;

  @override
  State<FormAset> createState() => _FormAsetState();
}

class _FormAsetState extends State<FormAset> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.aset?.nama ?? '');
  late final _nilai = TextEditingController(text: widget.aset == null ? '' : angkaRibuan(widget.aset!.nilai));
  late String _jenis = widget.aset?.jenis ?? 'emas';
  bool _memproses = false;
  bool _berhasil = false;
  String? _error;

  bool get _ubah => widget.aset != null;

  @override
  void dispose() {
    _nama.dispose();
    _nilai.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _memproses = true);
    final sejak = Stopwatch()..start();
    final nama = _nama.text.trim(), nilai = bacaNominal(_nilai.text)!;
    try {
      if (_ubah) {
        await widget.toko.ubahAset(widget.aset!.id, nama: nama, jenis: _jenis, nilai: nilai);
      } else {
        await widget.toko.tambahAset(nama: nama, jenis: _jenis, nilai: nilai);
      }
      await jedaSelesai(sejak, () {
        if (mounted) setState(() => _berhasil = true);
      });
      if (mounted) Navigator.of(context).pop(_ubah ? 'Aset disimpan.' : 'Aset $nama ditambahkan.');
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
    final a = widget.aset!;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Hapus aset ${a.nama}?'),
        content: const Text('Kekayaan bersihmu akan berkurang sebesar nilai aset ini. Tindakan ini tidak bisa dibatalkan.'),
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
      await widget.toko.hapusAset(a.id);
      if (mounted) Navigator.of(context).pop('Aset ${a.nama} dihapus.');
    } catch (e) {
      if (mounted) {
        setState(() {
          _memproses = false;
          _error = pesanErrorData(e, aksi: 'menghapus');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_ubah ? 'Edit aset' : 'Tambah aset',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
              const SizedBox(height: 4),
              const Text('Isi dengan nilai perkiraan kalau dijual hari ini. Aset ikut dihitung di kekayaan bersih.',
                  style: TextStyle(color: Warna.tinta2)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nama,
                maxLength: 30,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nama aset', hintText: 'Contoh: Emas 2 gram'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Beri nama asetnya' : null,
              ),
              const SizedBox(height: 8),
              const Text('Jenis', style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta2)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in Aset.jenisLabel.entries)
                    ChoiceChip(
                      avatar: Ikon3D(ikon3dAset(e.key), ukuran: 20),
                      label: Text(e.value),
                      selected: _jenis == e.key,
                      showCheckmark: false,
                      onSelected: _memproses ? null : (_) => setState(() => _jenis = e.key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nilai,
                keyboardType: TextInputType.number,
                inputFormatters: const [FormatRibuan()],
                decoration: const InputDecoration(labelText: 'Nilai perkiraan', prefixText: 'Rp '),
                validator: (v) {
                  final n = bacaNominal(v ?? '');
                  if (n == null || n <= 0) return 'Isi nilai lebih dari 0.';
                  if (n > nominalMaksimal) return 'Nilai terlalu besar. Cek lagi jumlah nolnya.';
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: Warna.merah)),
              ],
              const SizedBox(height: 16),
              FilledButton(onPressed: _memproses ? null : _simpan, child: IsiTombol('Simpan aset', memproses: _memproses, berhasil: _berhasil)),
              if (_ubah) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _memproses ? null : _hapus,
                  style: TextButton.styleFrom(foregroundColor: Warna.merah, minimumSize: const Size.fromHeight(48)),
                  child: const Text('Hapus aset'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
