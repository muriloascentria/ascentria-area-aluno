-- Recesso de fim de ano: suspende as rotinas automáticas (diária, semanal, mensal)
-- de todos os membros de 22/12/2026 a 03/01/2027. A semanal fica suspensa também em 04/01.
-- Em 04/01/2027 a diária volta pelo agendamento normal e a mensal de janeiro é disparada uma vez.
create table if not exists public.gestao_pausas (
  id bigserial primary key,
  frequencia text not null check (frequencia in ('diaria','semanal','mensal')),
  inicio date not null,
  fim date not null,
  motivo text,
  criado_em timestamptz not null default now()
);
alter table public.gestao_pausas enable row level security;
create policy gp_sel on public.gestao_pausas for select using ((select is_staff()));

create or replace function public.gestao_pausado(p_freq text)
returns boolean language sql stable security definer set search_path to 'public' as $$
  select exists(select 1 from gestao_pausas
                 where frequencia = p_freq
                   and (now() at time zone 'America/Sao_Paulo')::date between inicio and fim);
$$;

insert into public.gestao_pausas (frequencia, inicio, fim, motivo) values
  ('diaria',  '2026-12-22', '2027-01-03', 'Recesso de fim de ano'),
  ('mensal',  '2026-12-22', '2027-01-03', 'Recesso de fim de ano'),
  ('semanal', '2026-12-22', '2027-01-04', 'Recesso de fim de ano');

-- Os agendamentos passam a respeitar as pausas.
select cron.alter_job(4,  command := $c$select public.gestao_disparar('diaria') where not public.gestao_pausado('diaria')$c$);
select cron.alter_job(5,  command := $c$select public.gestao_disparar('semanal') where not public.gestao_pausado('semanal')$c$);
select cron.alter_job(6,  command := $c$select public.gestao_disparar('mensal') where not public.gestao_pausado('mensal')$c$);
select cron.alter_job(8,  command := $c$select public.gestao_disparar('semanal', null, 'sexta') where not public.gestao_pausado('semanal')$c$);
select cron.alter_job(9,  command := $c$select public.gestao_disparar('mensal', null, 'util1') where not public.gestao_pausado('mensal')$c$);
select cron.alter_job(10, command := $c$select public.gestao_disparar('semanal', null, 'seg7') where not public.gestao_pausado('semanal')$c$);
select cron.alter_job(11, command := $c$select public.gestao_disparar('mensal', null, 'dia1') where not public.gestao_pausado('mensal')$c$);
select cron.alter_job(13, command := $c$select public.tarefa_mariane_conferir_aulas() where not public.gestao_pausado('diaria')$c$);

-- 04/01/2027, 07h05 (Brasília): mensal de janeiro, todos os horários, uma única vez.
select cron.schedule('gestao-mensal-retorno-recesso', '5 10 4 1 *', $c$
  select public.gestao_disparar('mensal', date '2027-01-01', 'padrao');
  select public.gestao_disparar('mensal', date '2027-01-01', 'util1');
  select public.gestao_disparar('mensal', date '2027-01-01', 'dia1');
  select cron.unschedule('gestao-mensal-retorno-recesso');
$c$);
