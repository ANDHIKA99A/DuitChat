import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/pesan_error.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/isi_tombol.dart';
import '../util/format.dart';
import '../util/ikon3d.dart';

/// Lembar setor untuk satu tanggal: setoran yang sudah ada (bisa dihapus) dan form setor baru.
Future<String?> bukaSetor(BuildContext context, TokoKeuangan toko, Celengan c, DateTime tanggal) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => SetorCelengan(toko: toko, celengan: c, tanggal: tanggal),
    );

class SetorCelengan extends StatefulWidget {
  const SetorCelengan({super.key, required this.toko, required this.celengan, required this.tanggal});

  final TokoKeuangan toko;
  final Celengan celengan;
  final DateTime tanggal;

  @override
  State<SetorCelengan> createState() => _SetorCelenganState();
}

class _SetorCelenganState extends State<SetorCelengan> {
  final _nominal = TextEditingController();
  late String? _dompetId = widget.toko.dompetDefault();
  bool _memproses = false;
  bool _berhasil = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final info = widget.toko.infoCelengan(widget.celengan);
    final kurang = widget.celengan.harian - info.setoranPada(widget.tanggal);
    final usul = kurang.clamp(0, info.sisaUang);
    if (usul > 0) _nominal.text = angkaRibuan(usul);
  }

  @override
  void dispose() {
    _nominal.dispose();
    super.dispose();
  }

  Future<void> _setor() async {
    FocusScope.of(context).unfocus();
    final n = bacaNominal(_nominal.text) ?? 0;
    final dompet = _dompetId;
    final tolak = dompet == null
        ? 'Pilih dompet asal uangnya.'
        : widget.toko.alasanTolakSetoran(widget.celengan, dompet, n);
    if (tolak != null) {
      setState(() => _error = tolak);
      return;
    }
    setState(() {
      _memproses = true;
      _error = null;
    });
    final sejak = Stopwatch()..start();
    try {
      await widget.toko.tambahSetoran(
        celenganId: widget.celengan.id,
        dompetId: dompet!,
        nominal: n,
        tanggal: widget.tanggal,
      );
      await jedaSelesai(sejak, () {
        if (mounted) setState(() => _berhasil = true);
      });
      final info = widget.toko.infoCelengan(widget.celengan);
      final tercoret = info.setoranPada(widget.tanggal) >= widget.celengan.harian;
      if (mounted) {
        Navigator.of(context).pop(info.tercapai
            ? 'Target ${widget.celengan.nama} tercapai!'
            : 'Masuk ${rupiah(n)}${tercoret ? ', tanggal ${widget.tanggal.day} tercoret' : ''}. Progres ${info.persen}%.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _memproses = false;
          _error = pesanErrorData(e);
        });
      }
    }
  }

  Future<void> _hapus(Setoran s) async {
    setState(() {
      _memproses = true;
      _error = null;
    });
    try {
      await widget.toko.hapusSetoran(s.id);
    } catch (e) {
      if (mounted) setState(() => _error = pesanErrorData(e, aksi: 'menghapus'));
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toko = widget.toko;
    final c = widget.celengan;
    return ListenableBuilder(
      listenable: toko,
      builder: (context, _) {
        final info = toko.infoCelengan(c);
        final ada = toko.setoran.where((s) => s.celenganId == c.id && s.tanggal == widget.tanggal).toList();
        final terisi = info.setoranPada(widget.tanggal);
        final judul = widget.tanggal == info.hariIni ? 'Setor hari ini' : 'Setor ${tanggalPanjang(widget.tanggal)}';
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(judul, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
                const SizedBox(height: 4),
                Text(
                  '${c.nama} · terisi ${rupiah(terisi)} dari ${rupiah(c.harian)} untuk tanggal ini',
                  style: const TextStyle(color: Warna.tinta2),
                ),
                if (ada.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final s in ada)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: KotakIkon3D(ikon3dDompet(toko.dompetById(s.dompetId)?.tipe ?? '', toko.dompetById(s.dompetId)?.nama ?? ''), ukuran: 40),
                      title: Text(rupiah(s.nominal), style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('dari ${toko.dompetById(s.dompetId)?.nama ?? 'dompet'}'),
                      trailing: IconButton(
                        tooltip: 'Hapus setoran ini (uang kembali ke dompet)',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _memproses ? null : () => _hapus(s),
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                if (info.tercapai)
                  const Text('Target ini sudah tercapai, jadi tidak perlu setor lagi.',
                      style: TextStyle(fontWeight: FontWeight.w700, color: Warna.utama))
                else ...[
                  TextField(
                    controller: _nominal,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [FormatRibuan()],
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Warna.tinta),
                    decoration: const InputDecoration(labelText: 'Nominal', prefixText: 'Rp ', hintText: '0'),
                  ),
                  const SizedBox(height: 14),
                  const Text('Ambil dari dompet', style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta2)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final d in toko.dompet)
                        ChoiceChip(
                          avatar: Ikon3D(ikon3dDompet(d.tipe, d.nama), ukuran: 20),
                          label: Text('${d.nama} · ${rupiah(toko.saldoDompet(d.id))}'),
                          selected: _dompetId == d.id,
                          onSelected: _memproses ? null : (_) => setState(() => _dompetId = d.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Saldo dompet berkurang, tapi tidak dihitung sebagai pengeluaran.',
                      style: TextStyle(fontSize: 13, color: Warna.tinta2)),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: Warna.merah)),
                ],
                if (!info.tercapai) ...[
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _memproses ? null : _setor, child: IsiTombol('Setor', memproses: _memproses, berhasil: _berhasil)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
