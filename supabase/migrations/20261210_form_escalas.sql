-- 10/12/2026: Formulário de Escalas de Avaliação (link público ?escalas). Respostas em form_documentos, origem 'escalas',
-- aba "Escalas de avaliação" da área Formulário de Documentos. Aplicada pelo MCP (ver funções fe_enviar, fe_atualizar, fe_obter).
alter table public.form_documentos add column if not exists escalas text;
alter table public.form_documentos add column if not exists escalas_desejadas text;
