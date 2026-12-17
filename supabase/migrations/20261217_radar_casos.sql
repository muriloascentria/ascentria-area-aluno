-- Radar dos Mentorados, modelo de trabalho de 17/12/2026 (Sandra, Viviane e Murilo).
-- Um caso por mentorado: em que fila ele está (Viviane, Sandra, acompanhar aplicação, decisão do Murilo,
-- em tratativa ou inativo), a data de revisita, o degrau da escada de reengajamento e o último retorno.
-- Cada passo do caso vira um evento (linha do tempo do Acompanhamento Interno).
create table if not exists public.radar_casos (
  aluno_id uuid primary key references public.profiles(id) on delete cascade,
  fila text not null default 'viviane' check (fila in ('viviane','sandra','acompanhar','decisao','tratativa','inativo')),
  revisita date,
  degrau int not null default 0,
  retorno text,
  retorno_em timestamptz,
  motivo text,
  decisao text,
  atualizado_em timestamptz not null default now(),
  atualizado_por uuid references public.profiles(id)
);
create table if not exists public.radar_caso_eventos (
  id bigserial primary key,
  aluno_id uuid not null references public.profiles(id) on delete cascade,
  tipo text not null,
  retorno text,
  motivo text,
  formato text,
  texto text,
  fila text,
  revisita date,
  degrau int,
  por uuid references public.profiles(id) default auth.uid(),
  em timestamptz not null default now()
);
create index if not exists radar_caso_eventos_aluno on public.radar_caso_eventos(aluno_id, em desc);
alter table public.radar_casos enable row level security;
alter table public.radar_caso_eventos enable row level security;
drop policy if exists rc_sel on public.radar_casos;
drop policy if exists rc_ins on public.radar_casos;
drop policy if exists rc_upd on public.radar_casos;
create policy rc_sel on public.radar_casos for select using ((select is_staff()));
create policy rc_ins on public.radar_casos for insert with check ((select is_staff()));
create policy rc_upd on public.radar_casos for update using ((select is_staff())) with check ((select is_staff()));
drop policy if exists rce_sel on public.radar_caso_eventos;
drop policy if exists rce_ins on public.radar_caso_eventos;
create policy rce_sel on public.radar_caso_eventos for select using ((select is_staff()));
create policy rce_ins on public.radar_caso_eventos for insert with check ((select is_staff()));
