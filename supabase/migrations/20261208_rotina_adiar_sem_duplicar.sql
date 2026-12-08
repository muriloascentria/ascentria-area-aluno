-- Adiar item da rotina sem duplicar (08/12/2026): se o mesmo item já foi adiado e a tarefa
-- continua aberta, reaproveita a tarefa existente (e estende o prazo) em vez de criar outra.
CREATE OR REPLACE FUNCTION public.rotina_adiar_item(p_sub uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  s public.tarefas_subtarefas%rowtype;
  t public.tarefas%rowtype;
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  v_dia date;
  v_nova uuid;
  v_exist public.tarefas%rowtype;
  v_chave text;
begin
  select * into s from public.tarefas_subtarefas where id = p_sub for update;
  if not found then raise exception 'Item não encontrado.'; end if;
  select * into t from public.tarefas where id = s.tarefa_id;
  if not public.tarefas_eh_rotina(t.id) then raise exception 'Só itens das rotinas diária, semanal ou mensal podem ser adiados.'; end if;
  if not (auth.uid() = t.responsavel_id or auth.uid() = any(t.coresponsaveis) or public.tarefas_is_admin()) then
    raise exception 'Só quem é responsável por esta rotina pode adiar os itens.';
  end if;
  if t.status in ('concluida','cancelada') then raise exception 'Esta rotina já foi encerrada. Reabra a rotina para adiar um item.'; end if;
  if s.concluida then raise exception 'Este item já foi marcado como feito.'; end if;
  if s.adiada_tarefa_id is not null then raise exception 'Este item já foi adiado.'; end if;

  v_dia := v_hoje + 1;
  while extract(isodow from v_dia) in (6,7) loop v_dia := v_dia + 1; end loop;

  v_chave := lower(regexp_replace(s.titulo, '^[^·]{1,40}·\s*', ''));
  select * into v_exist from public.tarefas x
   where x.responsavel_id = t.responsavel_id
     and not coalesce(x.excluida, false)
     and x.status not in ('concluida','cancelada')
     and x.descricao like 'Item adiado da %'
     and lower(regexp_replace(x.titulo, '^[^·]{1,40}·\s*', '')) = v_chave
   order by x.created_at limit 1;

  if found then
    update public.tarefas set prazo_data = greatest(coalesce(prazo_data, v_dia), v_dia), updated_at = now() where id = v_exist.id;
    update public.tarefas_subtarefas
       set justificativa = 'Já estava adiado desde ' || to_char(v_exist.created_at at time zone 'America/Sao_Paulo', 'DD/MM') || ': segue na mesma tarefa, com prazo ' || to_char(greatest(coalesce(v_exist.prazo_data, v_dia), v_dia), 'DD/MM') || '.',
           adiada_tarefa_id = v_exist.id
     where id = s.id;
    return jsonb_build_object('tarefa_id', v_exist.id, 'prazo', greatest(coalesce(v_exist.prazo_data, v_dia), v_dia), 'reaproveitada', true);
  end if;

  insert into public.tarefas (titulo, descricao, responsavel_id, criador_id, prazo_data, prioridade, status)
  values (s.titulo,
          'Item adiado da ' || t.titulo || ' em ' || to_char(v_hoje, 'DD/MM/YYYY') || '. Faça e marque como concluída.',
          t.responsavel_id, auth.uid(), v_dia, 'media', 'pendente')
  returning id into v_nova;

  update public.tarefas_subtarefas
     set justificativa = 'Adiado para ' || to_char(v_dia, 'DD/MM') || ' (virou uma tarefa própria).',
         adiada_tarefa_id = v_nova
   where id = s.id;

  return jsonb_build_object('tarefa_id', v_nova, 'prazo', v_dia);
end $function$;
