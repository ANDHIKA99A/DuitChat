-- Kuota AI: tiap pengguna maksimal 30 panggilan AI per hari (tanggal WIB),
-- supaya kuota gratis Gemini tidak habis oleh satu akun.

create table public.ai_pemakaian (
  user_id uuid not null references auth.users (id) on delete cascade,
  tanggal date not null,
  jumlah int not null default 0 check (jumlah >= 0),
  primary key (user_id, tanggal)
);

alter table public.ai_pemakaian enable row level security;

-- Pengguna hanya boleh melihat pemakaiannya sendiri. Menambah hanya lewat fungsi di bawah.
create policy "lihat sendiri" on public.ai_pemakaian
  for select to authenticated
  using ((select auth.uid()) = user_id);

grant select on public.ai_pemakaian to authenticated;

-- Dipanggil Edge Function jago-ai sebelum memanggil Gemini.
-- Mengembalikan sisa kuota hari ini, atau -1 kalau sudah habis.
create or replace function public.pakai_kuota_ai()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  batas constant int := 30;
  uid uuid := (select auth.uid());
  n int;
begin
  if uid is null then
    raise exception 'belum login' using errcode = '42501';
  end if;

  insert into public.ai_pemakaian as p (user_id, tanggal, jumlah)
  values (uid, (now() at time zone 'Asia/Jakarta')::date, 1)
  on conflict (user_id, tanggal) do update
    set jumlah = p.jumlah + 1
    where p.jumlah < batas
  returning p.jumlah into n;

  if n is null then
    return -1;
  end if;
  return batas - n;
end;
$$;

revoke execute on function public.pakai_kuota_ai() from public, anon;
grant execute on function public.pakai_kuota_ai() to authenticated;
