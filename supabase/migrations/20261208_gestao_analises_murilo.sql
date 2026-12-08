-- Análises e percepções do time: área privada do Murilo na Gestão do Time (pedido de 08/12/2026).
-- Só o usuário do Murilo lê e grava; nenhum outro staff, sócio ou anon tem acesso.
create table if not exists public.gestao_analises (
  id bigint generated always as identity primary key,
  autor uuid not null default auth.uid(),
  pessoa_id text references public.gestao_pessoas(id) on delete set null,
  tipo text not null default 'Análise' check (tipo in ('Análise','Percepção','Ponto de atenção','Elogio','Combinado')),
  texto text not null check (length(trim(texto))>0),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);
create index if not exists gestao_analises_pessoa_idx on public.gestao_analises(pessoa_id, criado_em desc);
alter table public.gestao_analises enable row level security;
revoke all on public.gestao_analises from anon;
grant select, insert, update, delete on public.gestao_analises to authenticated;
drop policy if exists gestao_analises_so_murilo on public.gestao_analises;
create policy gestao_analises_so_murilo on public.gestao_analises for all to authenticated
  using (auth.uid() = '8b4539a4-4c0e-4be5-a9d3-0b13eba7c8c3'::uuid and autor = auth.uid())
  with check (auth.uid() = '8b4539a4-4c0e-4be5-a9d3-0b13eba7c8c3'::uuid and autor = auth.uid());
-- Tipo Oportunidade (08/12/2026).
alter table public.gestao_analises drop constraint if exists gestao_analises_tipo_check;
alter table public.gestao_analises add constraint gestao_analises_tipo_check check (tipo in ('Análise','Percepção','Ponto de atenção','Oportunidade','Elogio','Combinado'));
