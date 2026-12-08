-- Aulas ao vivo coletivas (Mastermind, Plantão, Treinamento, Consultório Simulado): link do documento do
-- Gemini com o resumo e a transcrição, mostrado como botão "Transcrição" ao lado de "Assistir".
alter table public.live_sessions add column if not exists link_transcricao text;
