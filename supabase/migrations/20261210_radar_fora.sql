-- 10/12/2026: lista de mentorados fora do Radar (Daiane Fraga, pedido do Murilo). radar_mentorados() ignora quem está aqui.
-- Aplicada pelo MCP. Para voltar alguém ao Radar: delete from radar_fora where aluno_id = '...';
create table if not exists public.radar_fora (aluno_id uuid primary key references public.profiles(id) on delete cascade, motivo text, por uuid default auth.uid(), em timestamptz not null default now());
