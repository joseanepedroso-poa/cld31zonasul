-- Grupo 31 Zona Sul · migração 3.6
-- Executar uma vez no SQL Editor do Supabase ANTES de usar Instagram ou Convidadas.
-- Nunca armazena data de nascimento: somente dia e mês permanecem públicos.
ALTER TABLE public.participants ADD COLUMN IF NOT EXISTS instagram text;
ALTER TABLE public.participants DROP CONSTRAINT IF EXISTS participant_instagram_format;
ALTER TABLE public.participants ADD CONSTRAINT participant_instagram_format
 CHECK (instagram IS NULL OR instagram ~ '^[A-Za-z0-9._]{1,30}$');

CREATE TABLE IF NOT EXISTS public.meeting_guests (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 meeting_id uuid NOT NULL REFERENCES public.meetings(id) ON DELETE CASCADE,
 name text NOT NULL CHECK (char_length(trim(name)) BETWEEN 1 AND 100),
 invited_by_participant_id uuid NOT NULL REFERENCES public.participants(id),
 confirmed boolean NOT NULL DEFAULT false,
 checked_in boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT guest_presence_valid CHECK (NOT checked_in OR confirmed)
);
CREATE INDEX IF NOT EXISTS meeting_guests_meeting_idx ON public.meeting_guests(meeting_id);
ALTER TABLE public.meeting_guests ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS meeting_guests_read ON public.meeting_guests;
CREATE POLICY meeting_guests_read ON public.meeting_guests FOR SELECT TO anon,authenticated USING (true);
DROP POLICY IF EXISTS meeting_guests_admin_insert ON public.meeting_guests;
CREATE POLICY meeting_guests_admin_insert ON public.meeting_guests FOR INSERT TO authenticated WITH CHECK ((SELECT public.is_club_admin()));
DROP POLICY IF EXISTS meeting_guests_admin_update ON public.meeting_guests;
CREATE POLICY meeting_guests_admin_update ON public.meeting_guests FOR UPDATE TO authenticated USING ((SELECT public.is_club_admin())) WITH CHECK ((SELECT public.is_club_admin()));
DROP POLICY IF EXISTS meeting_guests_admin_delete ON public.meeting_guests;
CREATE POLICY meeting_guests_admin_delete ON public.meeting_guests FOR DELETE TO authenticated USING ((SELECT public.is_club_admin()));
GRANT SELECT ON public.meeting_guests TO anon,authenticated;
GRANT INSERT,UPDATE,DELETE ON public.meeting_guests TO authenticated;

-- Aplicação dos dados informados em 02/12/2026: associação SOMENTE a nomes únicos.
-- As variantes abaixo são correspondências de nomes, não novos registros.
CREATE TEMP TABLE v36_instagram (search_name text, handle text) ON COMMIT DROP;
INSERT INTO v36_instagram VALUES
 ('simone','simones_muller'),('débora','deboradarmas'),('irma','mimapdx'),
 ('letícia','leticiaschiehll'),('fernanda','fernanda.alano'),
 ('camila','camilazanella_');
WITH matches AS (
 SELECT s.handle,p.id,
 COUNT(*) OVER (PARTITION BY s.search_name) AS matching,
 ROW_NUMBER() OVER (PARTITION BY p.id ORDER BY length(s.search_name) DESC) AS priority
 FROM v36_instagram s JOIN public.participants p
 ON lower(p.name) LIKE s.search_name || '%'
)
UPDATE public.participants p SET instagram=m.handle
 FROM matches m WHERE m.id=p.id AND m.matching=1 AND m.priority=1
 AND (p.instagram IS NULL OR p.instagram=m.handle);

CREATE TEMP TABLE v36_birthdays(search_name text, day_no integer, month_no integer) ON COMMIT DROP;
INSERT INTO v36_birthdays VALUES
 ('raíssa',23,2),('débora',25,5),('elenice',10,2),
 ('caroline',17,12),('fernanda',4,12);
-- Nice pode estar cadastrada como "Nice"; tenta primeiro Elenice e depois Nice,
-- sem criar leitora e sem sobrescrever aniversário já registrado.
WITH candidates AS (
 SELECT s.search_name,s.day_no,s.month_no,p.id,
 COUNT(*) OVER (PARTITION BY s.search_name) AS matching
 FROM v36_birthdays s JOIN public.participants p
 ON lower(p.name) LIKE s.search_name || '%'
), unique_matches AS (
 SELECT * FROM candidates WHERE matching=1
)
INSERT INTO public.participant_birthdays(participant_id,birth_day,birth_month,show_public)
SELECT id,day_no,month_no,true FROM unique_matches
ON CONFLICT(participant_id) DO NOTHING;
INSERT INTO public.participant_birthdays(participant_id,birth_day,birth_month,show_public)
SELECT p.id,10,2,true FROM public.participants p
WHERE lower(p.name) LIKE 'nice%' AND NOT EXISTS(SELECT 1 FROM public.participants q WHERE lower(q.name) LIKE 'elenice%')
AND (SELECT count(*) FROM public.participants n WHERE lower(n.name) LIKE 'nice%')=1
ON CONFLICT(participant_id) DO NOTHING;

NOTIFY pgrst, 'reload schema';
-- Conferência: nomes não associados exigem edição manual no Admin.
SELECT p.name,p.instagram,b.birth_day,b.birth_month,b.show_public
FROM public.participants p LEFT JOIN public.participant_birthdays b ON b.participant_id=p.id
ORDER BY p.name;
