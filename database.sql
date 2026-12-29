-- Jalankan sekali di Supabase: SQL Editor > New query > Run

create table public.kostum (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references auth.users on delete cascade,
  karakter text not null check (char_length(karakter) between 1 and 80),
  seri text not null check (char_length(seri) between 1 and 80),
  kat text not null check (char_length(kat) <= 40),
  toko text not null check (char_length(toko) between 1 and 80),
  prov text not null check (char_length(prov) <= 60),
  kota text not null check (char_length(kota) between 1 and 80),
  harga integer not null check (harga >= 0),
  tambah integer not null check (tambah >= 0),
  deposit integer not null check (deposit >= 0),
  ukuran text not null check (char_length(ukuran) <= 40),
  isi text not null check (char_length(isi) <= 500),
  wa text not null default '' check (wa = '' or wa ~ '^(08|628)[0-9]{7,12}$'),
  foto text not null default '' check (foto = '' or (foto ~ '^data:image/jpeg;base64,[A-Za-z0-9+/=]+$' and length(foto) < 300000)),
  created_at timestamptz not null default now()
);

create table public.pesan (
  id bigint generated always as identity primary key,
  kostum_id uuid not null references public.kostum on delete cascade,
  pengirim uuid not null default auth.uid() references auth.users on delete cascade,
  penerima uuid not null references auth.users on delete cascade,
  isi text not null check (char_length(isi) between 1 and 1000),
  created_at timestamptz not null default now()
);

-- Penyewa hanya bisa memulai chat ke pemilik kostum.
-- Pemilik hanya bisa membalas orang yang sudah chat duluan.
create function public.boleh_kirim(kid uuid, ke uuid) returns boolean
language sql security definer set search_path = '' as $$
  select ke <> auth.uid() and exists (
    select 1 from public.kostum k where k.id = kid and (
      k.owner = ke
      or (k.owner = auth.uid() and exists (
        select 1 from public.pesan p
        where p.kostum_id = kid and p.pengirim = ke and p.penerima = auth.uid()))
    )
  );
$$;

alter table public.kostum enable row level security;
alter table public.pesan enable row level security;

create policy "lihat kostum" on public.kostum for select using (true);
create policy "tambah kostum sendiri" on public.kostum for insert to authenticated with check (owner = auth.uid());
create policy "hapus kostum sendiri" on public.kostum for delete to authenticated using (owner = auth.uid());

create policy "baca pesan sendiri" on public.pesan for select to authenticated using (auth.uid() in (pengirim, penerima));
create policy "kirim pesan" on public.pesan for insert to authenticated
  with check (pengirim = auth.uid() and public.boleh_kirim(kostum_id, penerima));

grant select on public.kostum to anon, authenticated;
grant insert, delete on public.kostum to authenticated;
grant select, insert on public.pesan to authenticated;

-- Chat masuk otomatis (realtime)
alter publication supabase_realtime add table public.pesan;
