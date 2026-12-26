-- Faturômetro: comandas abertas da Maria Isabel (Daiana 350, Bárbara 600, Djane 2.400, Elonir 1.229 = 4.579) somadas à base
CREATE OR REPLACE FUNCTION public.protocolos_faturados()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select jsonb_build_object('total', 415841 + coalesce(sum(cp.conquista_valor),0), 'base', 415841, 'novos', count(*), 'desde', '2026-09-01')
    from community_posts cp join profiles p on p.id = cp.author_id
   where cp.type = 'conquista' and cp.conquista_tipo = 'protocolo' and cp.conquista_valor > 0
     and coalesce(cp.audience,'mentorado') = 'mentorado'
     and cp.created_at > '2026-12-10 13:41:00-03'::timestamptz
     and (not coalesce(p.conta_teste,false) or exists(select 1 from profiles me where me.id = auth.uid() and me.conta_teste))
$function$;
