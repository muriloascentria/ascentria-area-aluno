-- Retrospectiva 2026 (pagina publica /retrospectiva.html): o mentorado ou aluno digita o CPF e ve as proprias telas.
-- A tabela guarda so o que nao vem do ePLAT (profissao usada no texto, numeros do eSIS e conquistas resumidas);
-- o resto e calculado ao vivo. Sem politicas de RLS: so a funcao abaixo le a tabela.
create table if not exists public.retrospectiva_2026 (
  student_id uuid primary key references public.profiles(id) on delete cascade,
  kind text not null default 'neutro' check (kind in ('enfermagem','terapeuta','neutro')),
  genero text check (genero in ('F','M')),
  esis jsonb,
  conquistas jsonb,
  created_at timestamptz not null default now()
);
alter table public.retrospectiva_2026 enable row level security;

create or replace function public.retrospectiva_por_cpf(p_cpf text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_cpf text := regexp_replace(coalesce(p_cpf,''), '\D', '', 'g');
  v_id uuid;
  r jsonb;
begin
  if length(v_cpf) <> 11 then return null; end if;
  select t.student_id into v_id
  from retrospectiva_2026 t
  where exists (select 1 from student_cadastro sc where sc.student_id = t.student_id and regexp_replace(coalesce(sc.cpf,''), '\D', '', 'g') = v_cpf)
     or exists (select 1 from registro_clientes rc where rc.student_id = t.student_id and regexp_replace(coalesce(rc.cpf,''), '\D', '', 'g') = v_cpf)
  limit 1;
  if v_id is null then return null; end if;
  select jsonb_build_object(
    'first', split_part(trim(p.name), ' ', 1),
    'tier', p.tier,
    'start', coalesce(to_char(sc.data_matricula,'YYYY-MM-DD'), to_char(p.created_at,'YYYY-MM-DD')),
    'aulas', (select count(*) from course_progress cp where cp.student_id = p.id and cp.pct >= 100),
    'lives', (select count(*) from live_session_watched w where w.student_id = p.id),
    'sess', (select count(*) from sessions s where s.student_id = p.id) + (select count(*) from me_sessoes m where m.aluno_id = p.id),
    'conq', (select count(*) from community_posts c where c.author_id = p.id and c.type = 'conquista'),
    'posts', (select count(*) from community_posts c where c.author_id = p.id),
    'chk', (select count(*) from checklist_items ci where ci.student_id = p.id and ci.status ilike 'conclu%'),
    'mods', (select coalesce(jsonb_object_agg(x.mod_id, jsonb_build_array(x.feitas, x.n)), '{}'::jsonb) from (
               select c.mod_id, count(*) n, count(*) filter (where exists (select 1 from course_progress cp where cp.student_id = p.id and cp.course_id = c.id and cp.pct >= 100)) feitas
               from courses c group by c.mod_id) x),
    'kind', t.kind, 'genero', t.genero, 'esis', t.esis, 'conquistas', t.conquistas)
  into r
  from profiles p join retrospectiva_2026 t on t.student_id = p.id
  left join student_cadastro sc on sc.student_id = p.id
  where p.id = v_id;
  return r;
end $$;
revoke all on function public.retrospectiva_por_cpf(text) from public;
grant execute on function public.retrospectiva_por_cpf(text) to anon, authenticated;
