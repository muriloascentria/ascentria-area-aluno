-- Garantia em três situações (07/12/2026): Permaneceu; Cancelou nos 7 dias (sai da venda e da conversão da consultora);
-- Cancelou o contrato (depois da garantia, continua contando como venda). O "Cancelou" antigo era o da garantia de 7 dias.
-- A função radar_financeiro foi ajustada no banco para não contar as vendas canceladas nos 7 dias (vendidos e taxa_90d).
update public.venda_sessoes set garantia = 'Cancelou nos 7 dias' where garantia = 'Cancelou';
