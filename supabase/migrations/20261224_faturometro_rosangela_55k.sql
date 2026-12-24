-- Faturômetro: base sobe de 381 mil para 392 mil (+11 mil): a Rosângela fez 5 vendas de R$ 11 mil, não 4.
-- Valor só no Faturômetro, sem lançar no relato dela na Comunidade (pedido do Murilo em 24/12/2026).
CREATE OR REPLACE FUNCTION public.protocolos_faturados()
 RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  select jsonb_build_object('total', 392000 + coalesce(sum(cp.conquista_valor),0), 'base', 392000, 'novos', count(*), 'desde', '2026-09-01')
    from community_posts cp join profiles p on p.id = cp.author_id
   where cp.type = 'conquista' and cp.conquista_tipo = 'protocolo' and cp.conquista_valor > 0
     and coalesce(cp.audience,'mentorado') = 'mentorado'
     and cp.created_at > '2026-12-10 13:41:00-03'::timestamptz
     and (not coalesce(p.conta_teste,false) or exists(select 1 from profiles me where me.id = auth.uid() and me.conta_teste))
$function$;
