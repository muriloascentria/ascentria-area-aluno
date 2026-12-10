-- 10/12/2026: Faturômetro. protocolos_faturados() soma as conquistas do tipo protocolo (mentorados) desde o início do Ranking.
-- As 38 conquistas antigas que citavam preço de protocolo foram preenchidas a partir do texto (conquista_tipo/valor/consultas).
-- Para desfazer o preenchimento: update community_posts set conquista_tipo=null, conquista_valor=null, protocolo_consultas=null
--   where id in (71,262,332,334,497,589,603,604,605,606,615,616,667,668,678,679,680,690,716,755,776,807,842,848,855,856,877,883,884,885,894,899,938,943,946,956,958,1014);
create or replace function public.protocolos_faturados()
returns jsonb language sql stable security definer set search_path to 'public' as $$
  select jsonb_build_object('total', coalesce(sum(cp.conquista_valor),0), 'qtd', count(*), 'desde', min(cp.created_at))
    from community_posts cp join profiles p on p.id = cp.author_id
   where cp.type = 'conquista' and cp.conquista_tipo = 'protocolo' and cp.conquista_valor > 0
     and coalesce(cp.audience,'mentorado') = 'mentorado'
     and (not coalesce(p.conta_teste,false) or exists(select 1 from profiles me where me.id = auth.uid() and me.conta_teste))
$$;
grant execute on function public.protocolos_faturados() to authenticated;
-- Atualização (10/12, 13h41): base de R$ 322.000 desde setembro + conquistas de protocolo publicadas depois de 10/12 13h41.
create or replace function public.protocolos_faturados()
returns jsonb language sql stable security definer set search_path to 'public' as $$
  select jsonb_build_object('total', 322000 + coalesce(sum(cp.conquista_valor),0), 'base', 322000, 'novos', count(*), 'desde', '2026-09-01')
    from community_posts cp join profiles p on p.id = cp.author_id
   where cp.type = 'conquista' and cp.conquista_tipo = 'protocolo' and cp.conquista_valor > 0
     and coalesce(cp.audience,'mentorado') = 'mentorado'
     and cp.created_at > '2026-12-10 13:41:00-03'::timestamptz
     and (not coalesce(p.conta_teste,false) or exists(select 1 from profiles me where me.id = auth.uid() and me.conta_teste))
$$;
