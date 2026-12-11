-- 10/12/2026: Cláudio Munhoz passa a ter os mesmos acessos da Priscilla Munhoz (sociedade, como Tácio/Heloísa).
-- Antes: role 'me_convidado' (só Jornada do Mentor), turma null, mentor_essencia false, genero null.
update profiles set role='aluno', tier='mentorado', mentor_essencia=true, turma='2026', genero='M' where id='5901fb26-9a37-4229-96e3-b1dd2115ade2';
insert into alunos_socios (socio_id, titular_id) values ('5901fb26-9a37-4229-96e3-b1dd2115ade2','df921482-30fe-448a-bbaa-d0cc788a6b1f') on conflict do nothing;
