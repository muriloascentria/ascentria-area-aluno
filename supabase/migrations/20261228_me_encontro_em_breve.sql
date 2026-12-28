-- Mentores Essência: próximo encontro como "EM BREVE" (Murilo, 28/12/2026)
insert into me_config (chave, valor) values ('encontro_em_breve','sim')
on conflict (chave) do update set valor = excluded.valor, atualizado_em = now();
