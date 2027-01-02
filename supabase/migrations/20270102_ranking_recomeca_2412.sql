-- 02/01/2027 (Murilo): novo ranking. A pontuação recomeça do zero e conta só o que foi feito de 24/12/2026 00h00 (Brasília) em diante.
-- Nada é apagado: posts, relatos e curtidas da comunidade continuam; o Faturômetro não muda (não depende desta view).
-- O resultado final do ranking 2026 (até 23/12) fica guardado em ranking_2026_final.
create table if not exists public.ranking_2026_final as select * from public.student_points;
alter table public.ranking_2026_final enable row level security;

create or replace view public.student_points as
 SELECT p.id AS student_id,
    round((COALESCE(posts.conquistas, 0::bigint) * 600)::numeric + COALESCE(posts.mural_posts, 0::bigint)::numeric * 0.01 + COALESCE(posts.aula_posts, 0::bigint)::numeric * 0.01 + COALESCE(comments.mural_comments, 0::bigint)::numeric * 0.01 + COALESCE(comments.aula_comments, 0::bigint)::numeric * 0.01 + COALESCE(likes.mural_likes, 0::bigint)::numeric * 0.01 + COALESCE(likes.aula_likes, 0::bigint)::numeric * 0.01 + (COALESCE(mcs.dashboard_checks, 0::bigint) * 10)::numeric + (COALESCE(ci.metas_checks, 0::bigint) * 10)::numeric + (LEAST(COALESCE(posts.apresentacoes, 0::bigint), 1::bigint) * 10)::numeric + (COALESCE(bv.boas_vindas, 0::bigint) * 20)::numeric, 2) AS total_points,
    COALESCE(posts.conquistas, 0::bigint) AS conquistas_count,
    COALESCE(posts.mural_posts, 0::bigint) AS mural_posts_count,
    COALESCE(posts.aula_posts, 0::bigint) AS aula_posts_count,
    COALESCE(comments.mural_comments, 0::bigint) AS mural_comments_count,
    COALESCE(comments.aula_comments, 0::bigint) AS aula_comments_count,
    COALESCE(likes.mural_likes, 0::bigint) AS mural_likes_count,
    COALESCE(likes.aula_likes, 0::bigint) AS aula_likes_count,
    COALESCE(mcs.dashboard_checks, 0::bigint) AS dashboard_checks_count,
    COALESCE(ci.metas_checks, 0::bigint) AS metas_checks_count,
    LEAST(COALESCE(posts.apresentacoes, 0::bigint), 1::bigint) AS apresentacao_count,
    COALESCE(bv.boas_vindas, 0::bigint) AS boas_vindas_count
   FROM profiles p
     LEFT JOIN ( SELECT community_posts.author_id,
            count(*) FILTER (WHERE community_posts.type = 'conquista'::text) AS conquistas,
            count(*) FILTER (WHERE community_posts.type = 'apresentacao'::text) AS apresentacoes,
            count(*) FILTER (WHERE community_posts.type <> 'conquista'::text AND community_posts.type <> 'apresentacao'::text AND community_posts.course_id IS NULL) AS mural_posts,
            count(*) FILTER (WHERE community_posts.type <> 'conquista'::text AND community_posts.type <> 'apresentacao'::text AND community_posts.course_id IS NOT NULL) AS aula_posts
           FROM community_posts
          WHERE community_posts.created_at >= '2026-12-24 00:00:00-03'::timestamptz
          GROUP BY community_posts.author_id) posts ON posts.author_id = p.id
     LEFT JOIN ( SELECT cc.author_id,
            count(*) FILTER (WHERE cp.course_id IS NULL) AS mural_comments,
            count(*) FILTER (WHERE cp.course_id IS NOT NULL) AS aula_comments
           FROM community_comments cc
             JOIN community_posts cp ON cp.id = cc.post_id
          WHERE cc.created_at >= '2026-12-24 00:00:00-03'::timestamptz
          GROUP BY cc.author_id) comments ON comments.author_id = p.id
     LEFT JOIN ( SELECT cl.student_id,
            count(*) FILTER (WHERE cp.course_id IS NULL) AS mural_likes,
            count(*) FILTER (WHERE cp.course_id IS NOT NULL) AS aula_likes
           FROM community_likes cl
             JOIN community_posts cp ON cp.id = cl.post_id
          WHERE cl.created_at >= '2026-12-24 00:00:00-03'::timestamptz
          GROUP BY cl.student_id) likes ON likes.student_id = p.id
     LEFT JOIN ( SELECT module_checklist_state.student_id,
            count(*) FILTER (WHERE module_checklist_state.checked) AS dashboard_checks
           FROM module_checklist_state
          WHERE module_checklist_state.marcado_em >= '2026-12-24 00:00:00-03'::timestamptz
          GROUP BY module_checklist_state.student_id) mcs ON mcs.student_id = p.id
     LEFT JOIN ( SELECT checklist_items.student_id,
            count(*) FILTER (WHERE checklist_items.status = 'Concluída'::text) AS metas_checks
           FROM checklist_items
          WHERE checklist_items.criado_em >= '2026-12-24 00:00:00-03'::timestamptz
          GROUP BY checklist_items.student_id) ci ON ci.student_id = p.id
     LEFT JOIN ( SELECT cc.author_id,
            count(DISTINCT cp.id) AS boas_vindas
           FROM community_comments cc
             JOIN community_posts cp ON cp.id = cc.post_id
          WHERE cp.type = 'apresentacao'::text AND cp.audience = 'mentorado'::text AND cp.course_id IS NULL AND cp.author_id <> cc.author_id AND cp.created_at >= '2026-11-04 17:30:00+00'::timestamp with time zone
            AND cc.created_at >= '2026-12-24 00:00:00-03'::timestamptz
          GROUP BY cc.author_id) bv ON bv.author_id = p.id
  WHERE p.role = 'aluno'::text;
