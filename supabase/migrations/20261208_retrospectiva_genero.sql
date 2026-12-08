-- Retrospectiva 2026: gênero de cada pessoa (definido pelo Murilo em 08/12/2026) para os textos dizerem
-- "enfermeira/enfermeiro", "mentorada/mentorado", "aluna/aluno do Método".
alter table public.retrospectiva_2026 add column if not exists genero text check (genero in ('F','M'));

-- e a função passa a devolver o gênero (corpo completo em 20261208_retrospectiva_2026.sql)
