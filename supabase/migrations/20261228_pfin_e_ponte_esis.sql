-- 28/12/2026 (Murilo): Fluxo Financeiro do Painel do Método igual ao financeiro do eSIS.
-- Quem não conectou o eSIS usa estas tabelas (mesmas colunas do eSIS). Quem conectou usa direto o financeiro do
-- eSIS pela função ponte-esis (nada é copiado). O nome do paciente fica numa tabela à parte, que só a própria
-- mentorada lê (a equipe vê valores, categorias e datas).
create table if not exists public.esis_vinculos (
  student_id uuid primary key references public.profiles(id) on delete cascade,
  esis_owner_id uuid not null,
  esis_email text,
  conectado_em timestamptz not null default now()
);
alter table public.esis_vinculos enable row level security;
drop policy if exists esis_vinculos_sel on public.esis_vinculos;
create policy esis_vinculos_sel on public.esis_vinculos for select using (student_id = (select aluno_area()) or (select is_staff()));

create table if not exists public.pfin_categorias (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references public.profiles(id) on delete cascade,
  nome text not null, tipo text not null default 'despesa', grupo_dre text not null default 'despesas', exige_paciente boolean not null default false,
  created_at timestamptz not null default now());
create table if not exists public.pfin_contas (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references public.profiles(id) on delete cascade,
  nome text not null, created_at timestamptz not null default now());
create table if not exists public.pfin_formas (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references public.profiles(id) on delete cascade,
  nome text not null, created_at timestamptz not null default now());
create table if not exists public.pfin_lancamentos (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references public.profiles(id) on delete cascade,
  tipo text not null check (tipo in ('receber','pagar')),
  categoria_id uuid references public.pfin_categorias(id) on delete set null,
  descricao text, data_vencimento date not null,
  conta_id uuid references public.pfin_contas(id) on delete set null,
  forma_id uuid references public.pfin_formas(id) on delete set null,
  valor numeric(12,2) not null default 0, pagou boolean not null default false, dia_pagamento date, valor_pago numeric(12,2),
  grupo_id uuid, parcela_num int, parcela_total int, repete_modo text,
  origem text default 'manual', origem_id text,
  created_at timestamptz not null default now(), created_by uuid default auth.uid());
create index if not exists pfin_lanc_owner_idx on public.pfin_lancamentos(owner_id, data_vencimento);
create table if not exists public.pfin_lanc_paciente (
  lancamento_id uuid primary key references public.pfin_lancamentos(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  nome text not null);

do $$ declare t text; begin
  foreach t in array array['pfin_categorias','pfin_contas','pfin_formas','pfin_lancamentos'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t||'_rw', t);
    execute format('create policy %I on public.%I for all using (owner_id = (select aluno_area()) or (select is_staff())) with check (owner_id = (select aluno_area()) or (select is_staff()))', t||'_rw', t);
  end loop;
end $$;
alter table public.pfin_lanc_paciente enable row level security;
drop policy if exists pfin_lanc_paciente_dono on public.pfin_lanc_paciente;
create policy pfin_lanc_paciente_dono on public.pfin_lanc_paciente for all using (owner_id = (select aluno_area())) with check (owner_id = (select aluno_area()));
