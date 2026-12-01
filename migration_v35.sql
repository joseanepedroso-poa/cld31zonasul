-- Clube de Leitura d'Elas | v3.5 | Execute antes de publicar o site.
-- A tabela é independente e não altera os sorteios anteriores.
CREATE TABLE IF NOT EXISTS public.draw_live_sessions (
 meeting_id uuid PRIMARY KEY REFERENCES public.meetings(id) ON DELETE CASCADE,
 round_id uuid NOT NULL DEFAULT gen_random_uuid(),
 status text NOT NULL DEFAULT 'idle' CHECK (status IN ('idle','rolling','revealed')),
 started_at timestamptz NOT NULL DEFAULT now(),
 duration_ms integer NOT NULL DEFAULT 2970 CHECK (duration_ms BETWEEN 500 AND 15000),
 participant_ids uuid[] NOT NULL DEFAULT '{}'::uuid[],
 winner_id uuid REFERENCES public.participants(id) ON DELETE SET NULL,
 updated_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT winner_not_preannounced CHECK (status <> 'rolling' OR winner_id IS NULL)
);
ALTER TABLE public.draw_live_sessions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS draw_live_read ON public.draw_live_sessions;
CREATE POLICY draw_live_read ON public.draw_live_sessions FOR SELECT TO anon,authenticated USING (true);
DROP POLICY IF EXISTS draw_live_insert ON public.draw_live_sessions;
CREATE POLICY draw_live_insert ON public.draw_live_sessions FOR INSERT TO authenticated
 WITH CHECK ((SELECT public.is_club_admin()));
DROP POLICY IF EXISTS draw_live_update ON public.draw_live_sessions;
CREATE POLICY draw_live_update ON public.draw_live_sessions FOR UPDATE TO authenticated
 USING ((SELECT public.is_club_admin())) WITH CHECK ((SELECT public.is_club_admin()));
DROP POLICY IF EXISTS draw_live_delete ON public.draw_live_sessions;
CREATE POLICY draw_live_delete ON public.draw_live_sessions FOR DELETE TO authenticated
 USING ((SELECT public.is_club_admin()));
GRANT SELECT ON public.draw_live_sessions TO anon,authenticated;
GRANT INSERT,UPDATE,DELETE ON public.draw_live_sessions TO authenticated;
DO $$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_publication_tables
 WHERE pubname='supabase_realtime' AND schemaname='public' AND tablename='draw_live_sessions') THEN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.draw_live_sessions;
 END IF;
END $$;
NOTIFY pgrst,'reload schema';
SELECT 'Sorteio ao vivo configurado' AS resultado;
