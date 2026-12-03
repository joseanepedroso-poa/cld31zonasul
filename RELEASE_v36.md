# Versão 3.6 — Instagram, aniversários e convidadas

A versão 3.6 atualiza a interface. Para ativá-la, execute `migration_v36.sql` no Supabase SQL Editor.

- Instagram: Admin edita @ no cadastro; aparece link público ao perfil.
- Aniversários: o SQL associa **dia e mês** a participantes existentes apenas quando o nome bate de forma única. Não sobrescreve aniversários anteriores nem grava ano de nascimento.
- Convidadas: Admin inclui nome e leitora responsável em cada encontro, com confirmação e check-in independentes. Convidadas nunca entram na lista de participantes ou no sorteio.
- Se o banco ainda não tiver a tabela de convidadas, o site exibe aviso só para Admin e mantém o restante navegável.
- Nomes ambíguos ou ausentes no cadastro não recebem correspondências automáticas. Verifique os resultados do SQL.
