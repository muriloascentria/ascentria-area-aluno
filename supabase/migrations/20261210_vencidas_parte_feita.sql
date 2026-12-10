-- 10/12/2026: tarefa compartilhada em que a pessoa já fez a sua parte não conta como vencida para ela
-- (painel de tarefas vencidas, alerta de vencidas e notificação de atrasada). Caso: "Kamylla Sales - Link",
-- parte da Mariane feita em 07/12, parte do Diego pendente.
create or replace function public.tarefa_minha_parte_feita(p_coresp uuid[], p_partes jsonb, p_uid uuid)
returns boolean language sql immutable as $$
  select coalesce(cardinality(p_coresp),0) > 0 and coalesce(p_partes,'{}'::jsonb) ? p_uid::text
$$;

CREATE OR REPLACE FUNCTION public.tarefas_vencidas_painel()
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
declare hoje date := (now() at time zone 'America/Sao_Paulo')::date;
begin
  if not tarefas_vencidas_pode() then raise exception 'Sem acesso.'; end if;
  return coalesce((select jsonb_agg(x order by x->>'nome') from (
    select jsonb_build_object('user_id', m.user_id, 'nome', coalesce(pr.name, 'Membro'),
      'vencidas', (select count(*) from tarefas t where not t.excluida and t.status not in ('concluida','cancelada') and t.prazo_data < hoje and (t.responsavel_id = m.user_id or m.user_id = any(coalesce(t.coresponsaveis,'{}'))) and not tarefa_minha_parte_feita(t.coresponsaveis, t.partes, m.user_id)),
      'mais_antiga', (select min(t.prazo_data) from tarefas t where not t.excluida and t.status not in ('concluida','cancelada') and t.prazo_data < hoje and (t.responsavel_id = m.user_id or m.user_id = any(coalesce(t.coresponsaveis,'{}'))) and not tarefa_minha_parte_feita(t.coresponsaveis, t.partes, m.user_id)),
      'ativo', coalesce(a.ativo, false), 'ativado_em', a.ativado_em) x
    from tarefas_membros m left join profiles pr on pr.id = m.user_id left join tarefa_alertas_vencidas a on a.user_id = m.user_id
    where m.ativo) q), '[]'::jsonb);
end $function$;

CREATE OR REPLACE FUNCTION public.tarefas_vencidas_meu_alerta()
 RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  select case when a.ativo then jsonb_build_object('ativo', true, 'ativado_em', a.ativado_em,
    'vencidas', (select count(*) from tarefas t where not t.excluida and t.status not in ('concluida','cancelada') and t.prazo_data < (now() at time zone 'America/Sao_Paulo')::date and (t.responsavel_id = auth.uid() or auth.uid() = any(coalesce(t.coresponsaveis,'{}'))) and not tarefa_minha_parte_feita(t.coresponsaveis, t.partes, auth.uid())))
    else jsonb_build_object('ativo', false, 'vencidas', 0) end
  from (select (select ativo from tarefa_alertas_vencidas where user_id = auth.uid()) ativo, (select ativado_em from tarefa_alertas_vencidas where user_id = auth.uid()) ativado_em) a;
$function$;

CREATE OR REPLACE FUNCTION public.tarefas_gerar_alertas()
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
declare hoje date := (now() at time zone 'America/Sao_Paulo')::date; r record;
begin
  if auth.uid() is null then return; end if;
  for r in select id, titulo, prazo_data from public.tarefas
           where (responsavel_id=auth.uid() or auth.uid() = any(coresponsaveis)) and not excluida and status not in ('concluida','cancelada') and prazo_data is not null
             and not public.tarefa_minha_parte_feita(coresponsaveis, partes, auth.uid()) loop
    if r.prazo_data < hoje then
      insert into public.tarefas_notificacoes(user_id,tarefa_id,tipo,texto) values (auth.uid(), r.id, 'atrasada', 'Atrasada: '||r.titulo) on conflict do nothing;
    elsif r.prazo_data <= hoje + 1 then
      insert into public.tarefas_notificacoes(user_id,tarefa_id,tipo,texto) values (auth.uid(), r.id, 'vence_em_breve', 'Vence '||case when r.prazo_data=hoje then 'hoje' else 'amanhã' end||': '||r.titulo) on conflict do nothing;
    end if;
  end loop;
  update public.tarefas_membros set ultimo_acesso_em=now() where user_id=auth.uid();
end $function$;
