import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/pesan_error.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/format.dart';

const tipeDompet = {'tunai': 'Tunai', 'bank': 'Bank', 'ewallet': 'E-wallet'};

IconData ikonDompet(String tipe) => switch (tipe) {
      'bank' => Icons.account_balance_outlined,
      'ewallet' => Icons.phone_android_outlined,
      _ => Icons.payments_outlined,
    };

/// Membuka form dompet dari bawah layar. [dompet] diisi untuk mengubah dompet yang sudah ada.
Future<void> bukaFormDompet(BuildContext context, TokoKeuangan toko, {Dompet? dompet}) async {
  final messenger = ScaffoldMessenger.of(context);
  final pesan = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => FormDompet(toko: toko, dompet: dompet),
  );
  if (pesan != null) messenger.showSnackBar(SnackBar(content: Text(pesan)));
}

class FormDompet extends StatefulWidget {
  const FormDompet({super.key, required this.toko, this.dompet});

  final TokoKeuangan toko;
  final Dompet? dompet;

  @override
  State<FormDompet> createState() => _FormDompetState();
}

class _FormDompetState extends State<FormDompet> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.dompet?.nama ?? '');
  late final _saldoAwal = TextEditingController(
    text: widget.dompet == null || widget.dompet!.saldoAwal == 0 ? '' : angkaRibuan(widget.dompet!.saldoAwal),
  );
  late String _tipe = widget.dompet?.tipe ?? 'bank';
  bool _memproses = false;
  String? _error;

  /// Pesan berhasil yang tampil di dalam form (SnackBar tertutup oleh lembar form).
  String? _info;

  bool get _ubah => widget.dompet != null;

  @override
  void dispose() {
    _nama.dispose();
    _saldoAwal.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _memproses = true);
    final saldo = bacaNominal(_saldoAwal.text) ?? 0;
    try {
      if (_ubah) {
        await widget.toko.ubahDompet(widget.dompet!.id, nama: _nama.text, tipe: _tipe, saldoAwal: saldo);
      } else {
        await widget.toko.tambahDompet(nama: _nama.text, tipe: _tipe, saldoAwal: saldo);
      }
      if (mounted) Navigator.of(context).pop(_ubah ? 'Dompet disimpan.' : 'Dompet ${_nama.text.trim()} ditambahkan.');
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
    final d = widget.dompet!;
    final yakin = await _konfirmasi(
      judul: 'Hapus dompet ${d.nama}?',
      isi: 'Dompet ini belum pernah dipakai, jadi aman dihapus. Tindakan ini tidak bisa dibatalkan.',
    );
    if (yakin != true || !mounted) return;
    setState(() {
      _memproses = true;
      _error = null;
    });
    try {
      await widget.toko.hapusDompet(d.id);
      if (mounted) Navigator.of(context).pop('Dompet ${d.nama} dihapus.');
    } catch (e) {
      if (mounted) {
        setState(() {
          _memproses = false;
          _error = pesanErrorData(e, aksi: 'menghapus');
        });
      }
    }
  }

  Future<void> _isiSaldo() async {
    final d = widget.dompet!;
    final nominal = await showDialog<int>(context: context, builder: (_) => _DialogIsiSaldo(dompet: d));
    if (nominal == null || !mounted) return;
    setState(() {
      _memproses = true;
      _error = null;
      _info = null;
    });
    try {
      await widget.toko.tambahTransfer(dariId: null, keId: d.id, nominal: nominal, tanggal: hariIni());
      if (mounted) setState(() => _info = 'Saldo ${d.nama} bertambah ${rupiah(nominal)}.');
    } catch (e) {
      if (mounted) setState(() => _error = pesanErrorData(e));
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _hapusTransfer(Transfer t) async {
    final toko = widget.toko;
    final yakin = await _konfirmasi(
      judul: t.isiSaldo ? 'Hapus isi saldo ini?' : 'Hapus transfer ini?',
      isi: t.isiSaldo
          ? 'Isi saldo ${rupiah(t.nominal)} ke ${toko.dompetById(t.keId)?.nama}. '
              'Saldonya dihitung ulang. Tindakan ini tidak bisa dibatalkan.'
          : '${rupiah(t.nominal)} dari ${toko.dompetById(t.dariId ?? '')?.nama} ke ${toko.dompetById(t.keId)?.nama}. '
              'Saldo kedua dompet dihitung ulang. Tindakan ini tidak bisa dibatalkan.',
    );
    if (yakin != true || !mounted) return;
    setState(() => _error = null);
    try {
      await toko.hapusTransfer(t.id);
    } catch (e) {
      if (mounted) setState(() => _error = pesanErrorData(e, aksi: 'menghapus'));
    }
  }

  Future<bool?> _konfirmasi({required String judul, required String isi}) => showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(judul),
          content: Text(isi),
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.toko,
      builder: (context, _) {
        final toko = widget.toko;
        final d = widget.dompet;
        final dipakai = d == null ? 0 : toko.pemakaianDompet(d.id);
        final transfer = d == null
            ? const <Transfer>[]
            : toko.transfer.where((t) => t.dariId == d.id || t.keId == d.id).take(5).toList();
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_ubah ? d!.nama : 'Tambah dompet',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
                  const SizedBox(height: 4),
                  if (_ubah) ...[
                    Text('Saldo sekarang ${rupiah(toko.saldoDompet(d!.id))}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Warna.utama)),
                    Text('Saldo awal yang diisi: ${rupiah(d.saldoAwal)}', style: const TextStyle(color: Warna.tinta2)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _memproses ? null : _isiSaldo,
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      icon: const Icon(Icons.add_card_outlined),
                      label: const Text('Isi saldo'),
                    ),
                    if (_info != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(_info!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Warna.utama, fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ] else
                    const Text('Misalnya rekening bank, e-wallet, atau uang tunai. '
                        'Saldo dihitung dari saldo awal + pemasukan − pengeluaran ± transfer.',
                        style: TextStyle(color: Warna.tinta2)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nama,
                    autofocus: !_ubah,
                    maxLength: 24,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nama dompet', hintText: 'mis. BCA, GoPay'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Isi nama dompet.' : null,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      for (final e in tipeDompet.entries)
                        ButtonSegment(value: e.key, label: Text(e.value), icon: Icon(ikonDompet(e.key))),
                    ],
                    selected: {_tipe},
                    showSelectedIcon: false,
                    onSelectionChanged: _memproses ? null : (s) => setState(() => _tipe = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _saldoAwal,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [FormatRibuan()],
                    decoration: const InputDecoration(
                      labelText: 'Saldo awal',
                      prefixText: 'Rp ',
                      hintText: '0',
                      helperText: 'Isi saldo saat mulai mencatat di DuitChat.',
                    ),
                  ),
                  if (transfer.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text('Isi saldo & transfer terakhir',
                        style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta2)),
                    for (final t in transfer)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(t.isiSaldo
                            ? 'Isi saldo'
                            : t.dariId == d!.id
                                ? 'Ke ${toko.dompetById(t.keId)?.nama ?? '-'}'
                                : 'Dari ${toko.dompetById(t.dariId!)?.nama ?? '-'}'),
                        subtitle: Text(tanggalRelatif(t.tanggal)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${t.dariId == d!.id ? '−' : '+'}${rupiah(t.nominal)}',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            IconButton(
                              tooltip: 'Hapus transfer',
                              icon: const Icon(Icons.delete_outline, color: Warna.merah),
                              onPressed: _memproses ? null : () => _hapusTransfer(t),
                            ),
                          ],
                        ),
                      ),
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
                    child: _memproses
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : Text(_ubah ? 'Simpan dompet' : 'Tambah dompet'),
                  ),
                  if (_ubah) ...[
                    const SizedBox(height: 8),
                    if (dipakai > 0 || toko.dompet.length <= 1)
                      Text(
                        toko.dompet.length <= 1
                            ? 'Ini satu-satunya dompet, jadi tidak bisa dihapus.'
                            : 'Dompet ini dipakai $dipakai transaksi/transfer, jadi tidak bisa dihapus. '
                                'Hapus atau pindahkan transaksinya dulu.',
                        style: const TextStyle(color: Warna.tinta2, fontSize: 13),
                        textAlign: TextAlign.center,
                      )
                    else
                      TextButton.icon(
                        onPressed: _memproses ? null : _hapus,
                        style: TextButton.styleFrom(foregroundColor: Warna.merah, minimumSize: const Size.fromHeight(48)),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Hapus dompet'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Dialog isi saldo: uang masuk dari luar DuitChat, tidak dihitung sebagai pemasukan.
class _DialogIsiSaldo extends StatefulWidget {
  const _DialogIsiSaldo({required this.dompet});

  final Dompet dompet;

  @override
  State<_DialogIsiSaldo> createState() => _DialogIsiSaldoState();
}

class _DialogIsiSaldoState extends State<_DialogIsiSaldo> {
  final _form = GlobalKey<FormState>();
  final _nominal = TextEditingController();

  @override
  void dispose() {
    _nominal.dispose();
    super.dispose();
  }

  void _simpan() {
    if (_form.currentState!.validate()) Navigator.pop(context, bacaNominal(_nominal.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Isi saldo ${widget.dompet.nama}'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _nominal,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: const [FormatRibuan()],
              decoration: const InputDecoration(labelText: 'Nominal', prefixText: 'Rp '),
              validator: (v) => (bacaNominal(v ?? '') ?? 0) <= 0 ? 'Isi nominal lebih dari 0.' : null,
              onFieldSubmitted: (_) => _simpan(),
            ),
            const SizedBox(height: 10),
            const Text(
              'Untuk uang dari luar DuitChat, misalnya top up dari rekening yang tidak dicatat. '
              'Tidak dihitung sebagai pemasukan. Kalau uangnya dari dompet lain di sini, pakai transfer '
              'di chat: "transfer 100k dari bca ke gopay".',
              style: TextStyle(color: Warna.tinta2, fontSize: 13),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        TextButton(onPressed: _simpan, child: const Text('Isi saldo')),
      ],
    );
  }
}
