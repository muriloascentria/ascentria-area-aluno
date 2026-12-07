-- Solicitações de protocolo/POP feitas de dentro do eSIS (botão "Solicitar à equipe"), gravadas pela
-- edge function solicitar-documento-eplat do eSIS. Aparecem na aba "Solicitações por meio do eSIS"
-- da área Formulário de Documentos; as respostas do formulário nativo (?documentos) ficam com origem 'eplat'.
alter table public.form_documentos add column if not exists origem text not null default 'eplat';
alter table public.form_documentos add column if not exists email text;
alter table public.form_documentos add column if not exists coren text;
alter table public.form_documentos add column if not exists detalhes text;
alter table public.form_documentos add column if not exists esis_user uuid;

create or replace function public.fd_enviar_esis(p_nome text, p_email text, p_coren text, p_servico text, p_tipo text, p_documento text, p_detalhes text, p_esis_user uuid)
returns bigint language plpgsql security definer set search_path to 'public' as $$
declare v bigint;
begin
  if char_length(btrim(coalesce(p_nome,''))) < 2 then raise exception 'nome'; end if;
  if char_length(btrim(coalesce(p_documento,''))) < 3 then raise exception 'vazio'; end if;
  if p_tipo not in ('pae','pop') then raise exception 'tipo'; end if;
  insert into form_documentos(nome, servico, protocolos, pops, origem, email, coren, detalhes, esis_user)
  values (left(btrim(p_nome),150), nullif(left(btrim(coalesce(p_servico,'')),200),''),
    case when p_tipo='pae' then left(btrim(p_documento),2000) end,
    case when p_tipo='pop' then left(btrim(p_documento),2000) end,
    'esis', nullif(left(btrim(coalesce(p_email,'')),200),''), nullif(left(btrim(coalesce(p_coren,'')),60),''),
    nullif(left(btrim(coalesce(p_detalhes,'')),3000),''), p_esis_user)
  returning id into v;
  return v;
end $$;
revoke all on function public.fd_enviar_esis(text,text,text,text,text,text,text,uuid) from public;
grant execute on function public.fd_enviar_esis(text,text,text,text,text,text,text,uuid) to anon, authenticated;
