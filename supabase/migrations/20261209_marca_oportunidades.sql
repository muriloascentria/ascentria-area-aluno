-- Banco de oportunidades (09/12/2026): ao lado do Banco de ideias, em Marca e Conteúdo, para o Murilo
-- registrar oportunidades de negócio, parceria, produto ou crescimento. Mesmo acesso do Banco de ideias.
create table if not exists public.marca_oportunidades (
  id bigint generated always as identity primary key,
  tipo text not null default 'Negócio' check (tipo in ('Negócio','Parceria','Produto','Crescimento')),
  texto text not null check (length(trim(texto))>0),
  avaliada boolean not null default false,
  criado_por uuid default auth.uid(),
  criado_em timestamptz not null default now()
);
alter table public.marca_oportunidades enable row level security;
revoke all on public.marca_oportunidades from anon;
grant select, insert, update, delete on public.marca_oportunidades to authenticated;
drop policy if exists mo_dono on public.marca_oportunidades;
create policy mo_dono on public.marca_oportunidades for all to authenticated
  using ((select public.marca_sou_dono())) with check ((select public.marca_sou_dono()));
