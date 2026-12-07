-- =====================================================================
-- Magazino 0065_kistli_reste_entfernen (E112)
--
-- Letzte Reste des Umzugsprogramms Kistli aus der Datenbank. Das Programm
-- lebt als eigenes Repo (Harryclaude-hub/kistly) und bekommt bei Bedarf eine
-- eigene Datenbank. Hier bleiben nur Magazinos Konten und Daten.
--
--   * profiles.avatar_path    Profilbild gibt es in Magazino nicht
--
-- Die zwei leeren Speicherordner avatars und chat-media kann SQL nicht loeschen
-- (Supabase verbietet das direkte Loeschen); das geht im Dashboard unter Storage.
--
-- Konten, Demo-Lager, Kisten und Fotos bleiben unberuehrt. Die Tabellen des
-- Lagers (items, raeume, objekte ...) gehoeren zu Magazino und bleiben.
-- Die Funktion produkt-lesen (Edge Function) wird ueber die Supabase-CLI
-- entfernt, nicht hier.
-- =====================================================================

alter table public.profiles drop column if exists avatar_path;
