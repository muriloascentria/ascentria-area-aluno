-- 14/12/2026: Banco de ideias para o ePLAT e o eSIS (área "Banco de Ideias", só do Murilo). Aplicada pelo MCP.
create table if not exists public.produto_ideias (
  id bigint generated always as identity primary key,
  produto text not null default 'ePLAT' check (produto in ('ePLAT','eSIS','Ambos')),
  texto text not null check (length(trim(texto))>0),
  feita boolean not null default false,
  criado_por uuid default auth.uid(),
  criado_em timestamptz not null default now()
);
alter table public.produto_ideias enable row level security;
revoke all on public.produto_ideias from anon;
grant select, insert, update, delete on public.produto_ideias to authenticated;
drop policy if exists pi_murilo on public.produto_ideias;
create policy pi_murilo on public.produto_ideias for all to authenticated
  using ((select public.marca_sou_dono())) with check ((select public.marca_sou_dono()));
