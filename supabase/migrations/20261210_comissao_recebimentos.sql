-- 10/12/2026: comissão sobre o valor que caiu na conta (ver função). Aplicada pelo MCP.
create or replace function public.comissao_recebimentos(p_vendedor text, p_ini date, p_fim date)
returns table(venda_id uuid, dia_pagamento date, valor numeric, descricao text, parcela text, cliente text)
language plpgsql stable security definer set search_path to 'public' as $$
begin
  if not staff_pode('financeiro') then raise exception 'sem permissão'; end if;
  return query
  with v as (
    select vs.id, vs.data_sessao::date ds, coalesce(vs.student_id, l.aluno_id) aluno,
           right(emb_digitos(coalesce(nullif(l.whatsapp,''), vs.whatsapp)),11) fone, emb_digitos(l.cpf) cpf, lower(nullif(l.email,'')) email
      from venda_sessoes vs left join embarque_leads l on l.venda_sessao_id = vs.id
     where vs.vendedor ilike p_vendedor and vs.resultado = 'Vendido' and vs.data_sessao::date between p_ini and p_fim),
  cli as (
    select distinct v.id vid, c.id cid, c.nome from v join registro_clientes c on (
         (v.aluno is not null and c.student_id = v.aluno)
      or (length(v.fone) >= 10 and right(emb_digitos(c.whatsapp),11) = v.fone)
      or (length(v.cpf) = 11 and emb_digitos(c.cpf) = v.cpf)
      or (v.email is not null and (lower(c.email) = v.email or lower(c.email2) = v.email))))
  select v.id, f.dia_pagamento, coalesce(f.valor_pago, f.valor), f.descricao,
         case when f.parcela_num is not null then f.parcela_num||'/'||f.parcela_total else null end, cli.nome
    from v join cli on cli.vid = v.id
    join fin_lancamentos f on f.cliente_id = cli.cid and f.tipo = 'receber' and f.pagou and f.dia_pagamento is not null
   where f.dia_pagamento >= v.ds - 5
   order by f.dia_pagamento;
end $$;
grant execute on function public.comissao_recebimentos(text, date, date) to authenticated;
