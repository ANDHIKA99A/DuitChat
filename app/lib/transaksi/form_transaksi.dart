import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/isi_tombol.dart';
import '../util/format.dart';
import 'widget_transaksi.dart';

enum HasilForm { disimpan, dihapus }

/// Batas atas nominal supaya salah ketik (mis. kelebihan nol) tertangkap.
const nominalMaksimal = 999999999999;

/// Menyimpan isi form dengan cara lain (dipakai chat: simpan draf sebagai transaksi dari chat).
typedef SimpanTransaksi = Future<void> Function(DraftTransaksi d);

/// Membuka form dari bawah layar. [awal] diisi untuk mengubah transaksi yang sudah ada.
/// [isiAwal] + [onSimpan] dipakai chat untuk mengedit draf sebelum disimpan.
Future<HasilForm?> bukaFormTransaksi(
  BuildContext context,
  TokoKeuangan toko, {
  Transaksi? awal,
  Jenis jenis = Jenis.keluar,
  DraftTransaksi? isiAwal,
  SimpanTransaksi? onSimpan,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final hasil = await showModalBottomSheet<HasilForm>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => FormTransaksi(
      toko: toko,
      awal: awal,
      jenisAwal: awal?.jenis ?? isiAwal?.jenis ?? jenis,
      isiAwal: isiAwal,
      onSimpan: onSimpan,
    ),
  );
  if (hasil == HasilForm.disimpan) {
    messenger.showSnackBar(SnackBar(content: Text(awal == null ? 'Transaksi dicatat.' : 'Perubahan disimpan.')));
  } else if (hasil == HasilForm.dihapus && awal != null) {
    messenger.showSnackBar(SnackBar(
      content: const Text('Transaksi dihapus.'),
      // Sejak Flutter 3.35, SnackBar yang punya tombol tidak hilang sendiri kecuali persist: false.
      // Tanpa ini, pesannya menutupi kotak ketik chat terus-menerus.
      persist: false,
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'Batalkan',
        onPressed: () async {
          try {
            await toko.batalHapus(awal.id);
          } catch (_) {
            messenger.showSnackBar(const SnackBar(content: Text('Gagal membatalkan. Cek koneksi internet.')));
          }
        },
      ),
    ));
  }
  return hasil;
}

class FormTransaksi extends StatefulWidget {
  const FormTransaksi({super.key, required this.toko, required this.jenisAwal, this.awal, this.isiAwal, this.onSimpan});

  final TokoKeuangan toko;
  final Jenis jenisAwal;
  final Transaksi? awal;
  final DraftTransaksi? isiAwal;
  final SimpanTransaksi? onSimpan;

  @override
  State<FormTransaksi> createState() => _FormTransaksiState();
}

class _FormTransaksiState extends State<FormTransaksi> {
  final _form = GlobalKey<FormState>();
  late final _nominal = TextEditingController(text: _nominalAwal == null ? '' : angkaRibuan(_nominalAwal!));
  late final _catatan = TextEditingController(text: widget.awal?.deskripsi ?? widget.isiAwal?.deskripsi ?? '');
  late Jenis _jenis = widget.jenisAwal;
  late String? _kategoriId = widget.awal?.kategoriId ?? widget.isiAwal?.kategoriId;
  late String? _dompetId = _dompetValid(widget.awal?.dompetId ?? widget.isiAwal?.dompetId) ?? widget.toko.dompetDefault();
  late DateTime _tanggal = widget.awal?.tanggal ?? widget.isiAwal?.tanggal ?? hariIni();

  int? get _nominalAwal => widget.awal?.nominal ?? widget.isiAwal?.nominal;

  /// Dompet yang sudah dihapus tidak bisa dipilih di dropdown.
  String? _dompetValid(String? id) => id != null && widget.toko.dompetById(id) != null ? id : null;
  bool _memproses = false;
  bool _berhasil = false;
  String? _error;

  bool get _ubah => widget.awal != null;

  @override
  void dispose() {
    _nominal.dispose();
    _catatan.dispose();
    super.dispose();
  }

  void _gantiJenis(Jenis j) {
    setState(() {
      _jenis = j;
      if (widget.toko.kategoriById(_kategoriId ?? '')?.jenis != j) _kategoriId = null;
    });
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: hariIni(),
      helpText: 'Pilih tanggal transaksi',
    );
    if (dipilih != null) setState(() => _tanggal = dipilih);
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final draft = DraftTransaksi(
      jenis: _jenis,
      nominal: bacaNominal(_nominal.text)!,
      kategoriId: _kategoriId!,
      dompetId: _dompetId!,
      deskripsi: _catatan.text,
      tanggal: _tanggal,
    );
    setState(() => _memproses = true);
    final sejak = Stopwatch()..start();
    try {
      if (widget.onSimpan != null) {
        await widget.onSimpan!(draft);
      } else if (_ubah) {
        await widget.toko.ubah(widget.awal!.id, draft);
      } else {
        await widget.toko.tambah(draft);
      }
      await jedaSelesai(sejak, () {
        if (mounted) setState(() => _berhasil = true);
      });
      if (mounted) Navigator.of(context).pop(HasilForm.disimpan);
    } catch (_) {
      if (mounted) {
        setState(() {
          _memproses = false;
          _error = 'Gagal menyimpan. Cek koneksi internet, lalu coba lagi.';
        });
      }
    }
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus transaksi ini?'),
        content: const Text('Saldo dompet akan dihitung ulang. Setelah dihapus, kamu masih bisa menekan "Batalkan".'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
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
      await widget.toko.hapus(widget.awal!.id);
      if (mounted) Navigator.of(context).pop(HasilForm.dihapus);
    } catch (_) {
      if (mounted) {
        setState(() {
          _memproses = false;
          _error = 'Gagal menghapus. Cek koneksi internet, lalu coba lagi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final toko = widget.toko;
    final kategori = toko.kategoriFavorit(_jenis);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_ubah ? 'Detail transaksi' : widget.isiAwal != null ? 'Cek sebelum disimpan' : 'Catat transaksi',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
              const SizedBox(height: 14),
              SegmentedButton<Jenis>(
                segments: const [
                  ButtonSegment(value: Jenis.keluar, label: Text('Pengeluaran')),
                  ButtonSegment(value: Jenis.masuk, label: Text('Pemasukan')),
                ],
                selected: {_jenis},
                showSelectedIcon: false,
                onSelectionChanged: _memproses ? null : (s) => _gantiJenis(s.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nominal,
                autofocus: !_ubah,
                keyboardType: TextInputType.number,
                inputFormatters: const [FormatRibuan()],
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Warna.tinta),
                decoration: const InputDecoration(labelText: 'Nominal', prefixText: 'Rp ', hintText: '0'),
                validator: (v) {
                  final n = bacaNominal(v ?? '');
                  if (n == null || n <= 0) return 'Isi nominal lebih dari 0.';
                  if (n > nominalMaksimal) return 'Nominal terlalu besar. Cek lagi jumlah nolnya.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              FormField<String>(
                key: ValueKey(_jenis),
                initialValue: _kategoriId,
                validator: (_) => _kategoriId == null ? 'Pilih kategori.' : null,
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kategori', style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta2)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in kategori)
                          ChoiceChip(
                            avatar: Icon(ikonKategori(k.ikon), color: k.warna, size: 18),
                            label: Text(k.nama),
                            selected: _kategoriId == k.id,
                            showCheckmark: false,
                            selectedColor: Warna.mint,
                            side: BorderSide(color: _kategoriId == k.id ? Warna.utama : Warna.garis),
                            onSelected: _memproses
                                ? null
                                : (_) {
                                    setState(() => _kategoriId = k.id);
                                    field.didChange(k.id);
                                  },
                          ),
                      ],
                    ),
                    if (field.hasError)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(field.errorText!, style: const TextStyle(color: Warna.merah, fontSize: 13)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _dompetId,
                decoration: const InputDecoration(labelText: 'Dompet'),
                items: [
                  for (final d in toko.dompet) DropdownMenuItem(value: d.id, child: Text(d.nama)),
                ],
                onChanged: _memproses ? null : (v) => setState(() => _dompetId = v),
                validator: (v) => v == null ? 'Pilih dompet.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _catatan,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Catatan (opsional)', hintText: 'mis. Beras 5 kg'),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _memproses ? null : _pilihTanggal,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal',
                    suffixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(tanggalPanjang(_tanggal)),
                ),
              ),
              if (_ubah) ...[
                const SizedBox(height: 10),
                Text('Dicatat lewat: ${widget.awal!.labelSumber}', style: const TextStyle(color: Warna.tinta2)),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Warna.merahLembut, borderRadius: BorderRadius.circular(12)),
                    child: Text(_error!, style: const TextStyle(color: Color(0xFF7A1A12))),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _memproses ? null : _simpan,
                child: IsiTombol(_ubah ? 'Simpan perubahan' : 'Simpan transaksi', memproses: _memproses, berhasil: _berhasil),
              ),
              if (_ubah) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _memproses ? null : _hapus,
                  style: TextButton.styleFrom(foregroundColor: Warna.merah, minimumSize: const Size.fromHeight(48)),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus transaksi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
