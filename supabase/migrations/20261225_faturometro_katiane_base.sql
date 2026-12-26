-- Faturômetro: base sobe de 405.027 para 411.262 (+6.235): vendas da Katiane anteriores a 10/12 sem valor quando a base
-- foi montada (R$ 400, 4.000, 400, 835 e 600). Os R$ 4.700 da harmonização já estavam na base pelo lançamento de 03/12.
CREATE OR REPLACE FUNCTION public.protocolos_faturados()
 RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  select jsonb_build_object('total', 411262 + coalesce(sum(cp.conquista_valor),0), 'base', 411262, 'novos', count(*), 'desde', '2026-09-01')
    from community_posts cp join profiles p on p.id = cp.author_id
   where cp.type = 'conquista' and cp.conquista_tipo = 'protocolo' and cp.conquista_valor > 0
     and coalesce(cp.audience,'mentorado') = 'mentorado'
     and cp.created_at > '2026-12-10 13:41:00-03'::timestamptz
     and (not coalesce(p.conta_teste,false) or exists(select 1 from profiles me where me.id = auth.uid() and me.conta_teste))
$function$;
