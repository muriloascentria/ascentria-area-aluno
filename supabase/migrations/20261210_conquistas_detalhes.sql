-- 10/12/2026: detalhes das conquistas da Comunidade (protocolo: consultas, preço, descrição, Nursing Plan; outra: valor).
-- Em teste só na conta de teste do aluno (conqDetAtivo no index.html). Aplicada pelo MCP.
alter table public.community_posts add column if not exists conquista_tipo text check (conquista_tipo in ('protocolo','outra'));
alter table public.community_posts add column if not exists conquista_valor numeric;
alter table public.community_posts add column if not exists protocolo_consultas integer;
alter table public.community_posts add column if not exists protocolo_descricao text;
alter table public.community_posts add column if not exists protocolo_nursing_plan boolean;
