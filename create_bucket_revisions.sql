-- ==============================================================================
-- AUTO-ÉCOLE SAINT EDMOND — BUCKET SUPABASE STORAGE POUR LES COURS PDF
-- À exécuter dans le SQL Editor de Supabase (https://supabase.com/dashboard)
-- ==============================================================================

-- 1. Créer le bucket public "revisions" pour héberger les PDF envoyés depuis le mobile
INSERT INTO storage.buckets (id, name, public)
VALUES ('revisions', 'revisions', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- 2. Autoriser la lecture publique (pour les candidats et le staff)
DROP POLICY IF EXISTS "Lecture publique revisions" ON storage.objects;
CREATE POLICY "Lecture publique revisions"
ON storage.objects FOR SELECT
USING (bucket_id = 'revisions');

-- 3. Autoriser l'envoi de fichiers PDF depuis l'application Staff
DROP POLICY IF EXISTS "Upload revisions staff" ON storage.objects;
CREATE POLICY "Upload revisions staff"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'revisions');

-- 4. Autoriser la suppression depuis l'application Staff
DROP POLICY IF EXISTS "Suppression revisions staff" ON storage.objects;
CREATE POLICY "Suppression revisions staff"
ON storage.objects FOR DELETE
USING (bucket_id = 'revisions');
