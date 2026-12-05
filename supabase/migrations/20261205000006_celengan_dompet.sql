-- Celengan mengambil uang dari dompet: tiap setoran mencatat dompet asalnya.
-- Saldo dompet = ... − setoran celengan dari dompet itu. Kalau target dihapus,
-- setorannya ikut terhapus (cascade), jadi uangnya otomatis kembali ke dompet asal.
--
-- Aman dijalankan: tabel setoran masih kosong karena aplikasi belum pernah mengisinya.

alter table public.savings_deposits
  add column wallet_id uuid not null references public.wallets (id) on delete restrict;

-- Satu tanggal boleh punya beberapa setoran (misalnya dari dompet berbeda, atau setor dua kali).
-- Tanggal dianggap tercoret kalau jumlah setorannya mencapai nominal harian.
alter table public.savings_deposits drop constraint if exists savings_deposits_goal_id_tanggal_key;

create index if not exists savings_deposits_goal_idx on public.savings_deposits (goal_id);
create index if not exists savings_deposits_wallet_idx on public.savings_deposits (wallet_id);

-- Dompet yang dipakai juga harus milik sendiri.
drop policy if exists "data sendiri" on public.savings_deposits;
create policy "data sendiri" on public.savings_deposits
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and public.target_milik_saya(goal_id)
    and public.dompet_milik_saya(wallet_id)
  );
