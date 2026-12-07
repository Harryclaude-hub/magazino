begin;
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
do $t$
declare r text := '';
begin
  r := r || 'avatar_path vorhanden: ' || (select count(*) from information_schema.columns where table_schema='public' and table_name='profiles' and column_name='avatar_path') || ' (erwartet 0); ';
  r := r || 'item-photos noch da: ' || (select count(*) from storage.buckets where id='item-photos') || ' (erwartet 1); ';
  r := r || 'Konten: ' || (select count(*) from auth.users) || ', Profile: ' || (select count(*) from public.profiles) || ', Lager: ' || (select count(*) from public.projects) || ', Bestand: ' || (select count(*) from public.bestand) || ', Kisten: ' || (select count(*) from public.items);
  raise exception 'PROBELAUF 0065: %', r;
end $t$;
rollback;
