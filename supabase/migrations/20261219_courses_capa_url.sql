-- 19/12/2026: capa própria para aulas e bucket público das capas.
alter table public.courses add column if not exists capa_url text;
insert into storage.buckets (id, name, public) values ('aulas-capas','aulas-capas',true) on conflict (id) do nothing;
