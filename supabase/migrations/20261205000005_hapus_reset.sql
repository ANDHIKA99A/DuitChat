-- Hapus riwayat chat dan reset data keuangan, masing-masing dalam satu panggilan.
-- SECURITY INVOKER: berjalan dengan hak pengguna itu sendiri, jadi RLS tetap berlaku
-- dan yang terhapus hanya data miliknya. Satu fungsi = satu transaksi database:
-- kalau ada yang gagal, tidak ada yang terhapus setengah-setengah.

create or replace function public.hapus_riwayat_chat()
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'belum login' using errcode = '42501';
  end if;
  -- Transaksi yang dicatat lewat chat tetap ada (chat_message_id jadi NULL).
  delete from public.chat_messages where user_id = uid;
end;
$$;

-- Mulai dari nol: semua transaksi, transfer/isi saldo, celengan, aset, laporan, dan chat dihapus,
-- saldo awal semua dompet jadi 0. Yang tetap: akun, daftar dompet, kamus kata pribadi, kuota AI.
create or replace function public.reset_data_keuangan()
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'belum login' using errcode = '42501';
  end if;
  delete from public.transactions where user_id = uid;sud
  delete from public.transfers where user_id = uid;
  delete from public.savings_goals where user_id = uid; -- setorannya ikut terhapus (cascade)
  delete from public.assets where user_id = uid;
  delete from public.reports where user_id = uid;
  delete from public.chat_messages where user_id = uid;
  update public.wallets set saldo_awal = 0 where user_id = uid;
end;
$$;

revoke execute on function public.hapus_riwayat_chat(), public.reset_data_keuangan() from public, anon;
grant execute on function public.hapus_riwayat_chat(), public.reset_data_keuangan() to authenticated;
