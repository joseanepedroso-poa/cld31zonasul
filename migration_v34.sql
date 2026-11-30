-- Clube de Leitura d'Elas — v3.4. Executar uma vez no Supabase SQL Editor.
-- A nova rodada permite que o mesmo navegador vote outra vez, sem expor os votos.
ALTER TABLE public.club_activities
  ADD COLUMN IF NOT EXISTS reset_at timestamptz NOT NULL DEFAULT now();

CREATE OR REPLACE FUNCTION public.club_activity_reset(p_activity_id uuid)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_club_admin() THEN
    RAISE EXCEPTION 'Somente administradoras podem zerar respostas.';
  END IF;
  IF NOT EXISTS(SELECT 1 FROM public.club_activities WHERE id=p_activity_id) THEN
    RAISE EXCEPTION 'Dinâmica não encontrada.';
  END IF;
  DELETE FROM public.club_activity_votes WHERE activity_id=p_activity_id;
  UPDATE public.club_activities
  SET reset_at=clock_timestamp(),updated_at=clock_timestamp()
  WHERE id=p_activity_id;
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.club_activity_reset(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.club_activity_reset(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.club_activity_reset(uuid) TO authenticated;
NOTIFY pgrst, 'reload schema';
SELECT 'Versão 3.4 configurada' AS resultado;
