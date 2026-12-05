-- DuitChat: skema awal database (Supabase / PostgreSQL)
--
-- Aturan umum:
-- - Nominal uang disimpan sebagai BIGINT rupiah (contoh 25000), bukan desimal.
-- - Setiap baris milik satu pengguna (user_id = auth.users.id).
-- - Row Level Security (RLS) aktif di semua tabel: pengguna hanya bisa
--   membaca dan mengubah datanya sendiri.
-- - Login (email/password, Google) diurus Supabase Auth di skema "auth",
--   jadi tabel users diganti tabel profiles.

-- =========================================================
-- Tipe pilihan (enum)
-- =========================================================
create type public.jenis_transaksi as enum ('masuk', 'keluar');
create type public.sumber_transaksi as enum ('chat', 'manual', 'notif_bank', 'struk');
create type public.sumber_keyword as enum ('bawaan', 'koreksi', 'manual', 'ai');
create type public.peran_chat as enum ('user', 'bot');
create type public.intent_chat as enum ('catat', 'laporan', 'nabung', 'tanya', 'transfer', 'lainnya');
create type public.format_laporan as enum ('teks', 'pdf');
create type public.status_target as enum ('aktif', 'selesai', 'batal');
create type public.tipe_dompet as enum ('tunai', 'bank', 'ewallet');
create type public.jenis_aset as enum ('emas', 'kendaraan', 'properti', 'investasi', 'lainnya');

-- =========================================================
-- Fungsi bantu: isi updated_at otomatis saat baris diubah
-- =========================================================
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- =========================================================
-- profiles: data tambahan pengguna (1 baris per akun)
-- =========================================================
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nama text check (char_length(nama) <= 60),
  mode_ai boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- =========================================================
-- wallets: dompet (Cash, rekening bank, e-wallet)
-- =========================================================
create table public.wallets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  nama text not null check (char_length(nama) between 1 and 24),
  tipe public.tipe_dompet not null default 'tunai',
  saldo_awal bigint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index wallets_nama_unik on public.wallets (user_id, lower(nama));

-- =========================================================
-- categories: kategori bawaan (user_id null) dan kategori pribadi
-- =========================================================
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete cascade,
  kode text unique,                -- hanya untuk kategori bawaan, mis. 'makan'
  nama text not null check (char_length(nama) between 1 and 40),
  jenis public.jenis_transaksi not null,
  ikon text,
  warna text check (warna ~ '^#[0-9A-Fa-f]{6}$'),
  urutan smallint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index categories_user_idx on public.categories (user_id);

-- =========================================================
-- category_keywords: kamus kata kunci untuk menebak kategori
-- =========================================================
create table public.category_keywords (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete cascade,
  keyword text not null check (keyword = lower(keyword) and char_length(keyword) between 1 and 40),
  category_id uuid not null references public.categories (id) on delete cascade,
  sumber public.sumber_keyword not null default 'manual',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
-- satu kata kunci hanya boleh ada sekali per pengguna (dan sekali di kamus bawaan)
create unique index category_keywords_unik on public.category_keywords (user_id, keyword) nulls not distinct;

-- =========================================================
-- chat_messages: riwayat chat dengan bot
-- =========================================================
create table public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  peran public.peran_chat not null,
  isi text not null,
  intent public.intent_chat,
  payload jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index chat_messages_user_waktu_idx on public.chat_messages (user_id, created_at);

-- =========================================================
-- transactions: pemasukan dan pengeluaran
-- =========================================================
create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  wallet_id uuid not null references public.wallets (id) on delete restrict,
  jenis public.jenis_transaksi not null,
  nominal bigint not null check (nominal > 0),
  category_id uuid not null references public.categories (id) on delete restrict,
  deskripsi text not null default '' check (char_length(deskripsi) <= 60),
  tanggal date not null default current_date,
  sumber public.sumber_transaksi not null default 'manual',
  chat_message_id uuid references public.chat_messages (id) on delete set null,
  deleted_at timestamptz,          -- soft delete: diisi saat dihapus
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index transactions_user_tanggal_idx on public.transactions (user_id, tanggal desc) where deleted_at is null;
create index transactions_wallet_idx on public.transactions (wallet_id);

-- =========================================================
-- transfers: pindah uang antar dompet (bukan pemasukan/pengeluaran)
-- =========================================================
create table public.transfers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  dari_wallet_id uuid not null references public.wallets (id) on delete restrict,
  ke_wallet_id uuid not null references public.wallets (id) on delete restrict,
  nominal bigint not null check (nominal > 0),
  tanggal date not null default current_date,
  catatan text check (char_length(catatan) <= 60),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (dari_wallet_id <> ke_wallet_id)
);
create index transfers_user_idx on public.transfers (user_id, tanggal desc);

-- =========================================================
-- assets: aset untuk menghitung kekayaan bersih
-- =========================================================
create table public.assets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  nama text not null check (char_length(nama) between 1 and 30),
  jenis public.jenis_aset not null default 'lainnya',
  nilai bigint not null check (nilai > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index assets_user_idx on public.assets (user_id);

-- =========================================================
-- reports: laporan yang pernah dibuat
-- =========================================================
create table public.reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  periode_mulai date not null,
  periode_akhir date not null,
  format public.format_laporan not null,
  ringkasan jsonb not null,
  file_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (periode_akhir >= periode_mulai)
);
create index reports_user_idx on public.reports (user_id, created_at desc);

-- =========================================================
-- savings_goals & savings_deposits: celengan kalender
-- =========================================================
create table public.savings_goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  nama text not null check (char_length(nama) between 1 and 40),
  target_total bigint not null check (target_total > 0),
  nominal_harian bigint not null check (nominal_harian > 0),
  tanggal_mulai date not null default current_date,
  tanggal_target date not null,
  status public.status_target not null default 'aktif',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (nominal_harian <= target_total),
  check (tanggal_target >= tanggal_mulai)
);
create index savings_goals_user_idx on public.savings_goals (user_id);

create table public.savings_deposits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  goal_id uuid not null references public.savings_goals (id) on delete cascade,
  tanggal date not null,
  nominal bigint not null check (nominal > 0),
  transaction_id uuid references public.transactions (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (goal_id, tanggal)        -- maksimal 1 baris setoran per tanggal (setoran berikutnya menambah nominal)
);

-- =========================================================
-- Trigger updated_at untuk semua tabel
-- =========================================================
do $$
declare t text;
begin
  foreach t in array array['profiles','wallets','categories','category_keywords','chat_messages',
                           'transactions','transfers','assets','reports','savings_goals','savings_deposits']
  loop
    execute format('create trigger %I before update on public.%I for each row execute function public.set_updated_at()',
                   t || '_updated_at', t);
  end loop;
end;
$$;

-- =========================================================
-- Akun baru: buat profil dan dompet "Cash" otomatis
-- =========================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, nama)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'));

  insert into public.wallets (user_id, nama, tipe)
  values (new.id, 'Cash', 'tunai');

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =========================================================
-- Row Level Security
-- =========================================================
alter table public.profiles enable row level security;
alter table public.wallets enable row level security;
alter table public.categories enable row level security;
alter table public.category_keywords enable row level security;
alter table public.chat_messages enable row level security;
alter table public.transactions enable row level security;
alter table public.transfers enable row level security;
alter table public.assets enable row level security;
alter table public.reports enable row level security;
alter table public.savings_goals enable row level security;
alter table public.savings_deposits enable row level security;

-- profiles: hanya baris milik sendiri (dibuat otomatis oleh trigger, jadi tanpa insert/delete)
create policy "profil sendiri: baca" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);
create policy "profil sendiri: ubah" on public.profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Tabel yang seluruh barisnya milik pengguna: satu kebijakan untuk baca/tambah/ubah/hapus
do $$
declare t text;
begin
  foreach t in array array['wallets','chat_messages','reports','savings_goals','assets']
  loop
    execute format(
      'create policy %I on public.%I for all to authenticated
         using ((select auth.uid()) = user_id)
         with check ((select auth.uid()) = user_id)',
      'data sendiri', t);
  end loop;
end;
$$;

-- Fungsi bantu untuk kebijakan: apakah dompet/kategori/target ini boleh dipakai pengguna?
create or replace function public.dompet_milik_saya(w uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.wallets where id = w and user_id = (select auth.uid()));
$$;

create or replace function public.kategori_boleh_dipakai(c uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.categories where id = c and (user_id is null or user_id = (select auth.uid())));
$$;

create or replace function public.target_milik_saya(g uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.savings_goals where id = g and user_id = (select auth.uid()));
$$;

-- transactions: milik sendiri, dan dompet/kategori yang dipakai juga harus milik sendiri (atau kategori bawaan)
create policy "data sendiri" on public.transactions
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and public.dompet_milik_saya(wallet_id)
    and public.kategori_boleh_dipakai(category_id)
  );

create policy "data sendiri" on public.transfers
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and public.dompet_milik_saya(dari_wallet_id)
    and public.dompet_milik_saya(ke_wallet_id)
  );

create policy "data sendiri" on public.savings_deposits
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and public.target_milik_saya(goal_id));

-- categories & category_keywords: yang bawaan boleh dibaca semua pengguna yang login,
-- tapi hanya yang pribadi yang boleh ditambah/diubah/dihapus
create policy "baca bawaan dan milik sendiri" on public.categories
  for select to authenticated using (user_id is null or (select auth.uid()) = user_id);
create policy "kelola milik sendiri: tambah" on public.categories
  for insert to authenticated with check ((select auth.uid()) = user_id and kode is null);
create policy "kelola milik sendiri: ubah" on public.categories
  for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id and kode is null);
create policy "kelola milik sendiri: hapus" on public.categories
  for delete to authenticated using ((select auth.uid()) = user_id);

create policy "baca bawaan dan milik sendiri" on public.category_keywords
  for select to authenticated using (user_id is null or (select auth.uid()) = user_id);
create policy "kelola milik sendiri: tambah" on public.category_keywords
  for insert to authenticated with check ((select auth.uid()) = user_id and public.kategori_boleh_dipakai(category_id));
create policy "kelola milik sendiri: ubah" on public.category_keywords
  for update to authenticated using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and public.kategori_boleh_dipakai(category_id));
create policy "kelola milik sendiri: hapus" on public.category_keywords
  for delete to authenticated using ((select auth.uid()) = user_id);

-- =========================================================
-- Izin akses lewat Data API
-- Hanya pengguna yang sudah login (role "authenticated") yang diberi akses tabel.
-- Pengunjung tanpa login (role "anon") tidak diberi akses sama sekali.
-- RLS di atas tetap membatasi baris mana yang boleh dilihat/diubah.
-- =========================================================
grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on
  public.wallets, public.categories, public.category_keywords, public.chat_messages,
  public.transactions, public.transfers, public.assets, public.reports,
  public.savings_goals, public.savings_deposits
to authenticated;
revoke all on all tables in schema public from anon;

-- Fungsi bantu di atas hanya untuk kebijakan, jangan bisa dipanggil langsung lewat API
revoke execute on function public.dompet_milik_saya(uuid), public.kategori_boleh_dipakai(uuid), public.target_milik_saya(uuid) from public, anon;
grant execute on function public.dompet_milik_saya(uuid), public.kategori_boleh_dipakai(uuid), public.target_milik_saya(uuid) to authenticated;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
