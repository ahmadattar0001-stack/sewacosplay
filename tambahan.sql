-- Jalankan SETELAH database.sql (SQL Editor > New query > Run)
create function public.foto_sah(a text[]) returns boolean language sql immutable as $$
  select cardinality(a) <= 4 and coalesce(bool_and(
    f ~ '^data:image/jpeg;base64,[A-Za-z0-9+/=]+$' and length(f) < 300000), true)
  from unnest(a) as f;
$$;

alter table public.kostum add column fotos text[] not null default '{}' check (public.foto_sah(fotos));

create table public.profil (
  id uuid primary key default auth.uid() references auth.users on delete cascade,
  nama text not null check (char_length(nama) between 1 and 80),
  bio text not null default '' check (char_length(bio) <= 300),
  foto text not null default '' check (foto = '' or public.foto_sah(array[foto]))
);
alter table public.profil enable row level security;
create policy "lihat profil" on public.profil for select using (true);
create policy "buat profil sendiri" on public.profil for insert to authenticated with check (id = auth.uid());
create policy "ubah profil sendiri" on public.profil for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
grant select on public.profil to anon, authenticated;
grant insert, update on public.profil to authenticated;
