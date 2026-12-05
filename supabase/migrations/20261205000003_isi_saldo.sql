-- Isi saldo dari luar DuitChat ("tambah 100k ke gopay").
-- Disimpan sebagai transfer tanpa dompet asal: saldo dompet tujuan bertambah,
-- tapi tidak dihitung sebagai pemasukan.

alter table public.transfers alter column dari_wallet_id drop not null;

comment on column public.transfers.dari_wallet_id is
  'Dompet asal. NULL berarti isi saldo dari luar DuitChat (bukan pemasukan).';

drop policy "data sendiri" on public.transfers;

create policy "data sendiri" on public.transfers
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and (dari_wallet_id is null or public.dompet_milik_saya(dari_wallet_id))
    and public.dompet_milik_saya(ke_wallet_id)
  );
