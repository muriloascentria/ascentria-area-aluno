-- 28/12/2026: leva os lançamentos do antigo Fluxo de Caixa (panel_data.financeiro.fluxoCaixa) para o novo
-- Fluxo Financeiro (pfin_*), para quem ainda não tem nada no novo. Cada linha com valor vira um lançamento já
-- recebido/pago (Entrada = receber/"Outras receitas", Saída = pagar/"Outras despesas"), na "Conta principal",
-- com a forma de pagamento de mesmo nome. Aplica o modelo de categorias e formas do eSIS. O antigo fica guardado.
do $$
declare r record; v_cat_rec uuid; v_cat_des uuid; v_conta uuid; v_forma uuid; l record; v_data date; v_fn text;
begin
  for r in select pd.student_id, pd.data->'fluxoCaixa' fc from panel_data pd
           where pd.topic_id='financeiro'
             and exists (select 1 from jsonb_each(coalesce(pd.data->'fluxoCaixa'->'months','{}')) m, jsonb_array_elements(m.value) x where coalesce(nullif(regexp_replace(x->>'valor','[^0-9.,]','','g'),''),'0') <> '0')
             and not exists (select 1 from pfin_lancamentos p where p.owner_id=pd.student_id)
  loop
    insert into pfin_categorias(owner_id,nome,tipo,grupo_dre)
      select r.student_id, c.n, c.t, c.g from (values ('Consultas','receita','receita'),('Protocolos terapêuticos','receita','receita'),('Procedimentos','receita','receita'),('Atendimento domiciliar','receita','receita'),('Venda de produtos','receita','receita'),('Cursos e palestras','receita','receita'),('Outras receitas','receita','receita'),('Impostos (Simples Nacional, ISS, carnê-leão)','despesa','deducoes'),('Devoluções e reembolsos a pacientes','despesa','deducoes'),('Compra de insumos e materiais (estoque)','despesa','estoque'),('Repasses a profissionais parceiros','despesa','custos'),('Exames e serviços de terceiros','despesa','custos'),('Aluguel e condomínio','despesa','despesas'),('Energia, água e internet','despesa','despesas'),('Telefone e celular','despesa','despesas'),('Sistemas e softwares','despesa','despesas'),('Marketing e anúncios','despesa','despesas'),('Contabilidade','despesa','despesas'),('Conselho profissional e anuidades','despesa','despesas'),('Cursos e capacitação','despesa','despesas'),('Equipamentos e manutenção','despesa','despesas'),('Limpeza, lavanderia e coleta de resíduos','despesa','despesas'),('Salários, encargos e benefícios','despesa','despesas'),('Material de escritório','despesa','despesas'),('Transporte e deslocamento','despesa','despesas'),('Outras despesas','despesa','despesas'),('Tarifas bancárias e taxas de cartão','despesa','financeiras'),('Juros e multas','despesa','financeiras'),('Pró-labore e retiradas','despesa','retiradas'),('Transferência entre contas','ambos','fora'),('Empréstimos e financiamentos','ambos','fora'),('Aporte do(a) titular','receita','fora')) c(n,t,g)
      where not exists (select 1 from pfin_categorias x where x.owner_id=r.student_id and lower(x.nome)=lower(c.n));
    insert into pfin_formas(owner_id,nome)
      select r.student_id, f.n from (values ('Pix'),('Cartão de crédito'),('Cartão de débito'),('Dinheiro'),('Boleto'),('Transferência bancária')) f(n)
      where not exists (select 1 from pfin_formas x where x.owner_id=r.student_id and lower(x.nome)=lower(f.n));
    select id into v_conta from pfin_contas where owner_id=r.student_id order by created_at limit 1;
    if v_conta is null then insert into pfin_contas(owner_id,nome) values (r.student_id,'Conta principal') returning id into v_conta; end if;
    select id into v_cat_rec from pfin_categorias where owner_id=r.student_id and nome='Outras receitas';
    select id into v_cat_des from pfin_categorias where owner_id=r.student_id and nome='Outras despesas';
    for l in select m.key k, x.value v from jsonb_each(r.fc->'months') m, jsonb_array_elements(m.value) x loop
      continue when coalesce(nullif(regexp_replace(l.v->>'valor','[^0-9.]','','g'),''),'0')::numeric <= 0;
      v_data := coalesce(nullif(l.v->>'data','')::date, make_date(split_part(l.k,'-',1)::int, split_part(l.k,'-',2)::int + 1, 1));
      v_fn := nullif(trim(l.v->>'formaPagamento'),'');
      v_forma := null;
      if v_fn is not null then
        select id into v_forma from pfin_formas where owner_id=r.student_id and lower(nome)=lower(v_fn) limit 1;
        if v_forma is null then insert into pfin_formas(owner_id,nome) values (r.student_id, v_fn) returning id into v_forma; end if;
      end if;
      insert into pfin_lancamentos(owner_id,tipo,categoria_id,descricao,data_vencimento,conta_id,forma_id,valor,pagou,dia_pagamento,valor_pago,origem,created_by)
      values (r.student_id, case when l.v->>'tipo'='Saída' then 'pagar' else 'receber' end,
              case when l.v->>'tipo'='Saída' then v_cat_des else v_cat_rec end,
              coalesce(nullif(trim(l.v->>'descricao'),''), case when l.v->>'tipo'='Saída' then 'Saída' else 'Entrada' end)
                || case when coalesce(trim(l.v->>'comprovante'),'')<>'' then ' · comprovante: '||trim(l.v->>'comprovante') else '' end,
              v_data, v_conta, v_forma, regexp_replace(l.v->>'valor','[^0-9.]','','g')::numeric, true, v_data,
              regexp_replace(l.v->>'valor','[^0-9.]','','g')::numeric, 'fluxo_antigo', r.student_id);
    end loop;
  end loop;
end $$;
