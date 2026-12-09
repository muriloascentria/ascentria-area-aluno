-- 09/12/2026: conversas de contas de teste não aparecem nem contam como não lidas para a equipe
-- (a lista do Acompanhamento já as esconde, então ninguém conseguia abrir e zerar; a Carmem via 4 não lidas
-- da conta "Teste Aluno (Murilo)"). Só o Murilo e a própria conta de teste continuam vendo.
CREATE OR REPLACE FUNCTION public.mensagens_acomp_resumo()
 RETURNS TABLE(aluno_id uuid, nao_lidas integer, ultima_em timestamp with time zone, ultima_texto text, ultima_de uuid, ultima_leitura timestamp with time zone)
 LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  with me as materialized (select auth.uid() as uid, public.pode_acompanhamento() as pode, public.is_murilo() as murilo),
  base as (
    select x.aluno_id, x.created_at, x.texto, x.de from public.mensagens x
    cross join me
    left join public.profiles pa on pa.id = x.aluno_id
    where x.aluno_id is not null and (me.pode or x.aluno_id = me.uid)
      and (not coalesce(pa.conta_teste, false) or me.murilo or x.aluno_id = me.uid)
  ),
  lei as (select l.aluno_id, l.ultima_leitura from public.mensagens_acomp_leitura l, me where l.user_id = me.uid),
  agg as (
    select b.aluno_id, count(*) filter (where b.de is distinct from me.uid and b.created_at > coalesce(le.ultima_leitura, 'epoch'::timestamptz))::int as n
    from base b cross join me left join lei le on le.aluno_id = b.aluno_id group by b.aluno_id
  ),
  ult as (select distinct on (b.aluno_id) b.aluno_id, b.created_at, b.texto, b.de from base b order by b.aluno_id, b.created_at desc)
  select u.aluno_id, a.n, u.created_at, u.texto, u.de, le.ultima_leitura
  from ult u join agg a on a.aluno_id = u.aluno_id left join lei le on le.aluno_id = u.aluno_id;
$function$;
