-- 28/12/2026 (Murilo): nunca mostrar transcrição nas aulas ao vivo. Links apagados (cópia em live_sessions_transc_bkp_20261228).
create table if not exists live_sessions_transc_bkp_20261228 as select id, title, event_date, link_transcricao from live_sessions where coalesce(link_transcricao,'')<>'';
alter table live_sessions_transc_bkp_20261228 enable row level security;
update live_sessions set link_transcricao = null where coalesce(link_transcricao,'')<>'';
