-- Gestão do Time · aba CONTRATADOS (pedido do Murilo em 28/11/2026)
-- Só os sócios (Murilo, Diego, Carmem e Sandra) veem e editam. Duas listas: contratos vigentes e
-- contratos em construção. Cada contrato precisa da validação de cada sócio, no padrão das atas:
-- a pendência vira tarefa automática e conclui sozinha quando o sócio valida.
-- Trocar o link do contrato abre uma nova versão e pede nova validação de todos.

create table if not exists public.gestao_contratos (
  id bigint generated always as identity primary key,
  situacao text not null default 'construcao' check (situacao in ('vigente','construcao')),
  pessoa_id text references public.gestao_pessoas(id) on delete set null,
  nome text not null check (length(btrim(nome)) > 0),
  funcoes text,
  link text,
  versao int not null default 1,
  ordem int not null default 0,
  ativo boolean not null default true,
  criado_por uuid default auth.uid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);
comment on table public.gestao_contratos is 'Gestão do Time > Contratados: contratos vigentes e em construção do time. Só sócios.';

create table if not exists public.gestao_contrato_validacoes (
  id bigint generated always as identity primary key,
  contrato_id bigint not null references public.gestao_contratos(id) on delete cascade,
  versao int not null,
  user_id uuid not null default auth.uid(),
  nome text,
  observacao text check (observacao is null or length(observacao) <= 300),
  validado_em timestamptz not null default now(),
  unique (contrato_id, versao, user_id)
);

-- Funções vêm do cadastro do ePLAT (gestao_pessoas), e o link novo abre nova versão.
create or replace function public.gestao_contratos_before()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.pessoa_id is not null then
    select coalesce(nullif(btrim(new.nome),''), p.nome), p.funcoes into new.nome, new.funcoes
      from public.gestao_pessoas p where p.id = new.pessoa_id;
  end if;
  new.link := nullif(btrim(coalesce(new.link,'')),'');
  if tg_op = 'UPDATE' then
    if new.link is distinct from old.link then new.versao := old.versao + 1; else new.versao := old.versao; end if;
    new.criado_por := old.criado_por; new.criado_em := old.criado_em;
  end if;
  new.atualizado_em := now();
  return new;
end $$;
drop trigger if exists trg_gestao_contratos_before on public.gestao_contratos;
create trigger trg_gestao_contratos_before before insert or update on public.gestao_contratos
  for each row execute function public.gestao_contratos_before();

-- Quando as funções mudam na Gestão do Time, a lista de contratados acompanha.
create or replace function public.gestao_pessoas_funcoes_sync()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.funcoes is distinct from old.funcoes then
    update public.gestao_contratos set funcoes = new.funcoes where pessoa_id = new.id;
  end if;
  return new;
end $$;
drop trigger if exists trg_gestao_pessoas_funcoes_sync on public.gestao_pessoas;
create trigger trg_gestao_pessoas_funcoes_sync after update on public.gestao_pessoas
  for each row execute function public.gestao_pessoas_funcoes_sync();

-- A validação vale para a versão atual do contrato e é sempre da própria pessoa.
create or replace function public.gestao_contrato_val_before()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  new.user_id := auth.uid();
  new.validado_em := now();
  new.observacao := nullif(btrim(coalesce(new.observacao,'')),'');
  if not exists(select 1 from public.gestao_contratos c where c.id = new.contrato_id and c.ativo and c.versao = new.versao) then
    raise exception 'Este contrato mudou desde que você abriu a tela. Atualize e valide a versão atual.';
  end if;
  return new;
end $$;
drop trigger if exists trg_gestao_contrato_val_before on public.gestao_contrato_validacoes;
create trigger trg_gestao_contrato_val_before before insert on public.gestao_contrato_validacoes
  for each row execute function public.gestao_contrato_val_before();

alter table public.gestao_contratos enable row level security;
alter table public.gestao_contrato_validacoes enable row level security;
drop policy if exists gestao_contratos_socios on public.gestao_contratos;
create policy gestao_contratos_socios on public.gestao_contratos for all
  using ((select public.reuniao_socio())) with check ((select public.reuniao_socio()));
drop policy if exists gestao_contrato_val_ler on public.gestao_contrato_validacoes;
create policy gestao_contrato_val_ler on public.gestao_contrato_validacoes for select
  using ((select public.reuniao_socio()));
drop policy if exists gestao_contrato_val_inserir on public.gestao_contrato_validacoes;
create policy gestao_contrato_val_inserir on public.gestao_contrato_validacoes for insert
  with check ((select public.reuniao_socio()) and user_id = auth.uid());
revoke delete, update on public.gestao_contrato_validacoes from authenticated, anon;

-- Lista de pessoas do time (com as funções validadas) para os sócios escolherem ao cadastrar.
create or replace function public.gestao_contrato_pessoas()
returns table(id text, nome text, funcoes text, ordem int)
language sql stable security definer set search_path = public as $$
  select p.id, p.nome, p.funcoes, p.ordem from public.gestao_pessoas p
   where public.reuniao_socio() order by p.ordem;
$$;
grant execute on function public.gestao_contrato_pessoas() to authenticated;

-- ===== Validação vira tarefa automática (mesmo mecanismo das atas e políticas) =====
create or replace function public.tarefas_pendencia_cumprida(p_origem text, p_ref text, p_user uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select case p_origem
    when 'politica' then exists(select 1 from public.politicas_respostas r
                                 where r.doc_id = split_part(p_ref, ':', 1)::bigint
                                   and r.rodada = split_part(p_ref, ':', 2)::int and r.user_id = p_user)
    when 'ata' then exists(select 1 from public.reuniao_assinaturas a
                            where a.reuniao_id = p_ref::uuid and a.user_id = p_user)
    when 'contrato' then exists(select 1 from public.gestao_contrato_validacoes v
                            where v.contrato_id = split_part(p_ref, ':', 1)::bigint
                              and v.versao = split_part(p_ref, ':', 2)::int and v.user_id = p_user)
    else true end;
$$;

create or replace function public.tarefas_origem_conclusao_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'concluida' and old.status is distinct from 'concluida' and new.origem is not null
     and not public.tarefas_pendencia_cumprida(new.origem, new.origem_ref, new.responsavel_id) then
    raise exception '%', case new.origem
      when 'politica' then 'Esta tarefa conclui sozinha quando você responder a política ("Revisei" ou "Concordo") em Políticas.'
      when 'ata' then 'Esta tarefa conclui sozinha quando você assinar a ata em Reuniões.'
      when 'contrato' then 'Esta tarefa conclui sozinha quando você validar o contrato em Gestão do Time > Contratados.'
      else 'Pendência ainda não cumprida.' end;
  end if;
  return new;
end $$;

create or replace function public.tarefas_pendencia_auto_concluir()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_table_name = 'politicas_respostas' then
    update public.tarefas set status = 'concluida'
     where origem = 'politica' and origem_ref = new.doc_id || ':' || new.rodada and responsavel_id = new.user_id
       and not excluida and status not in ('concluida','cancelada');
  elsif tg_table_name = 'reuniao_assinaturas' then
    update public.tarefas set status = 'concluida'
     where origem = 'ata' and origem_ref = new.reuniao_id::text and responsavel_id = new.user_id
       and not excluida and status not in ('concluida','cancelada');
  elsif tg_table_name = 'gestao_contrato_validacoes' then
    update public.tarefas set status = 'concluida'
     where origem = 'contrato' and origem_ref = new.contrato_id || ':' || new.versao and responsavel_id = new.user_id
       and not excluida and status not in ('concluida','cancelada');
  end if;
  return new;
end $$;
drop trigger if exists trg_gestao_contrato_val_tarefa on public.gestao_contrato_validacoes;
create trigger trg_gestao_contrato_val_tarefa after insert on public.gestao_contrato_validacoes
  for each row execute function public.tarefas_pendencia_auto_concluir();

create or replace function public.tarefas_sync_pendencias()
returns integer language plpgsql security definer set search_path = public as $$
declare
  v_murilo uuid := '8b4539a4-4c0e-4be5-a9d3-0b13eba7c8c3';
  v_socios uuid[] := array['8b4539a4-4c0e-4be5-a9d3-0b13eba7c8c3','3ac4f0c3-4db3-4f98-b9b8-c021da4db519',
                           '8b5e35ad-0e4a-48ca-bca3-ad7fdcfae3cc','a29026ae-d252-4456-bb26-eec09ba778c4']::uuid[];
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  v_prazo date;
  v_n int := 0; x record;
begin
  v_prazo := v_hoje + case extract(isodow from v_hoje)::int when 4 then 4 when 5 then 4 when 6 then 3 else 2 end;
  perform set_config('request.jwt.claims', json_build_object('sub', v_murilo, 'role', 'authenticated')::text, true);

  for x in
    select d.id, d.titulo, d.rodada, u.uid
      from public.politicas_docs d cross join unnest(v_socios) u(uid)
     where d.ativo and d.status = 'revisao'
       and exists(select 1 from public.tarefas_membros m where m.user_id = u.uid and m.ativo)
       and not exists(select 1 from public.politicas_respostas r where r.doc_id = d.id and r.rodada = d.rodada and r.user_id = u.uid)
       and not exists(select 1 from public.politicas_respostas r where r.doc_id = d.id and r.rodada < d.rodada and r.user_id = u.uid and r.tipo = 'concordo')
       and not exists(select 1 from public.tarefas t where t.origem = 'politica' and t.origem_ref = d.id || ':' || d.rodada
                         and t.responsavel_id = u.uid and not t.excluida)
  loop
    insert into public.tarefas (titulo, descricao, responsavel_id, criador_id, prazo_data, prioridade, status, origem, origem_ref)
    values (left('Revisar política: ' || x.titulo, 200),
            'Tarefa automática. Abra Políticas, leia o documento e responda "Revisei" (com anotações) ou "Concordo". A tarefa conclui sozinha quando a resposta for registrada.',
            x.uid, v_murilo, v_prazo, 'alta', 'pendente', 'politica', x.id || ':' || x.rodada);
    v_n := v_n + 1;
  end loop;

  for x in
    select r.id, r.titulo, r.data, (p->>'user_id')::uuid uid
      from public.reunioes r cross join jsonb_array_elements(coalesce(r.participantes, '[]'::jsonb)) p
     where r.ativo and r.status = 'completa' and (p->>'user_id') is not null
       and exists(select 1 from public.tarefas_membros m where m.user_id = (p->>'user_id')::uuid and m.ativo)
       and not exists(select 1 from public.reuniao_assinaturas a where a.reuniao_id = r.id and a.user_id = (p->>'user_id')::uuid)
       and not exists(select 1 from public.tarefas t where t.origem = 'ata' and t.origem_ref = r.id::text
                         and t.responsavel_id = (p->>'user_id')::uuid and not t.excluida)
  loop
    insert into public.tarefas (titulo, descricao, responsavel_id, criador_id, prazo_data, prioridade, status, origem, origem_ref)
    values (left('Assinar ata: ' || coalesce(nullif(x.titulo,''), 'Reunião') || ' · ' || to_char(x.data at time zone 'America/Sao_Paulo', 'DD/MM'), 200),
            'Tarefa automática. Abra Reuniões, leia a ata e assine. A tarefa conclui sozinha quando a assinatura for registrada.',
            x.uid, v_murilo, v_prazo, 'media', 'pendente', 'ata', x.id::text);
    v_n := v_n + 1;
  end loop;

  -- Contratos (Gestão do Time > Contratados): cada sócio valida a versão atual de cada contrato com link.
  for x in
    select c.id, c.nome, c.situacao, c.versao, u.uid
      from public.gestao_contratos c cross join unnest(v_socios) u(uid)
     where c.ativo and c.link is not null
       and exists(select 1 from public.tarefas_membros m where m.user_id = u.uid and m.ativo)
       and not exists(select 1 from public.gestao_contrato_validacoes v where v.contrato_id = c.id and v.versao = c.versao and v.user_id = u.uid)
       and not exists(select 1 from public.tarefas t where t.origem = 'contrato' and t.origem_ref = c.id || ':' || c.versao
                         and t.responsavel_id = u.uid and not t.excluida)
  loop
    insert into public.tarefas (titulo, descricao, responsavel_id, criador_id, prazo_data, prioridade, status, origem, origem_ref)
    values (left('Validar contrato: ' || x.nome || case when x.situacao = 'construcao' then ' (em construção)' else '' end, 200),
            'Tarefa automática. Abra Gestão do Time > Contratados, leia o contrato e valide. A tarefa conclui sozinha quando a validação for registrada.',
            x.uid, v_murilo, v_prazo, 'alta', 'pendente', 'contrato', x.id || ':' || x.versao);
    v_n := v_n + 1;
  end loop;

  update public.tarefas t set status = 'concluida'
   where t.origem is not null and not t.excluida and t.status not in ('concluida','cancelada')
     and public.tarefas_pendencia_cumprida(t.origem, t.origem_ref, t.responsavel_id);

  update public.tarefas t set status = 'cancelada'
   where t.origem = 'politica' and not t.excluida and t.status not in ('concluida','cancelada')
     and not exists(select 1 from public.politicas_docs d where d.ativo and d.status = 'revisao'
                     and d.id || ':' || d.rodada = t.origem_ref);
  update public.tarefas t set status = 'cancelada'
   where t.origem = 'ata' and not t.excluida and t.status not in ('concluida','cancelada')
     and not exists(select 1 from public.reunioes r where r.ativo and r.id::text = t.origem_ref);
  -- Contrato removido ou com link trocado: a tarefa da versão antiga sai da lista.
  update public.tarefas t set status = 'cancelada'
   where t.origem = 'contrato' and not t.excluida and t.status not in ('concluida','cancelada')
     and not exists(select 1 from public.gestao_contratos c where c.ativo and c.link is not null
                     and c.id || ':' || c.versao = t.origem_ref);
  return v_n;
end $$;

-- Carga inicial (28/11/2026): contratos da pasta Contratos_Assinados > Prestação_de_Serviços > Atuais.
insert into public.gestao_contratos (situacao, pessoa_id, nome, link, ordem, criado_por)
select v.situacao, v.pessoa_id, v.nome, v.link, v.ordem, '8b4539a4-4c0e-4be5-a9d3-0b13eba7c8c3'::uuid
  from (values
    ('vigente',    'mariane', 'Mariane', 'https://drive.google.com/file/d/1cubIIhPSWFOmO-HGRPZqjeA_VJ4eDe8P/view', 1),
    ('vigente',    'adriana', 'Adriana', 'https://drive.google.com/file/d/1-B7PbL0juVPuKJBlM1mYRfW_AzO4a7GP/view', 2),
    ('vigente',    'viviane', 'Viviane', 'https://drive.google.com/file/d/1dsD4kMfNJsYphHdJstXERBc6ze1PKBlF/view', 3),
    ('vigente',    'vitor',   'Vitor',   'https://drive.google.com/file/d/1xJNtfPWPaDnuwNGssqgT8ehTDBBN58a0/view', 4),
    ('construcao', 'vitor',   'Vitor',   'https://drive.google.com/file/d/1tXAF9CTkOsL-xLh31TWw6CFehKetFI0k/view', 1)
  ) v(situacao, pessoa_id, nome, link, ordem)
 where not exists (select 1 from public.gestao_contratos);
