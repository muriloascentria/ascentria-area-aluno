-- 10/12/2026: tipo de encontro "Planejamento" nas aulas ao vivo. Aplicada pelo MCP.
alter table public.live_sessions drop constraint if exists live_sessions_tipo_check;
alter table public.live_sessions add constraint live_sessions_tipo_check check (tipo is null or tipo = any (array['mastermind','plantao_duvidas','consultorio_simulado','individual','treinamento_vendas','planejamento']));
