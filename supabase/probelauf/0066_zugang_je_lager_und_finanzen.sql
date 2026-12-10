begin;
-- =====================================================================
-- Magazino 0066_zugang_je_lager_und_finanzen (E113)
--
-- 1. Zugang je Lager statt fuer ein ganzes Bundesland.
--    Wer zu einem Bundesland gehoert (bl_mitglieder), sieht das Bundesland.
--    Welche Lager (und spaeter weitere Aufgaben) jemand darin sieht,
--    entscheidet der Admin je Lager (project_members). Bisher bekam man
--    automatisch alle Lager des Bundeslands; bestehende Zugaenge bleiben,
--    niemand verliert etwas.
-- 2. Zustaendige Person je Lager (projects.zustaendig_id). Sie bekommt die
--    Meldungen "nicht zurueckgebracht" und "wird knapp", wenn der Bereich
--    keine eigene zustaendige Person hat.
-- 3. Geld: Preis je Produkt (in Cent), bei der Entnahme Verkauf oder Spende
--    (die Buchung merkt sich den Preis von damals), und die Kasse
--    (eingenommenes Geld), damit Soll und Ist verglichen werden koennen.
-- 4. Profilbild: Spalte profiles.avatar_path und der private Speicher
--    avatars (nur das eigene Bild schreiben; sehen kann es, wer ein Lager
--    mit der Person teilt, und Admins).
-- =====================================================================

-- ======================================================= 1. Zugang je Lager
drop policy bl_projekte_select on public.bl_projekte;
create policy bl_projekte_select on public.bl_projekte for select to authenticated
  using (public.ist_admin()
     or exists (select 1 from public.bl_mitglieder m where m.bl_projekt_id = bl_projekte.id and m.user_id = auth.uid())
     or exists (select 1 from public.projects p where p.bl_projekt_id = bl_projekte.id and public.is_member(p.id)));

alter table public.projects add column zustaendig_id uuid references auth.users(id) on delete set null;

-- Zugehoerigkeit zum Bundesland. 'keine' nimmt auch alle Lager darin weg.
create or replace function public.bl_mitglied_setzen(p_user uuid, p_bl uuid, p_rolle text) returns void
language plpgsql security definer set search_path = public as $fn$
begin
  if not public.ist_admin() then
    raise exception 'Nur Admins' using errcode = 'insufficient_privilege', hint = 'kistly:admin.kein_zugriff';
  end if;
  if not exists (select 1 from auth.users where id = p_user) or not exists (select 1 from public.bl_projekte where id = p_bl) then
    raise exception 'Konto oder Projekt unbekannt' using errcode = 'no_data_found', hint = 'kistly:lager.unbekannt';
  end if;
  if exists (select 1 from public.app_admins where user_id = p_user) then
    return;
  end if;
  if p_rolle = 'keine' then
    delete from public.bl_mitglieder where bl_projekt_id = p_bl and user_id = p_user;
    delete from public.project_members m using public.projects p
     where m.project_id = p.id and p.bl_projekt_id = p_bl and m.user_id = p_user;
    update public.lager_kategorien k set zustaendig_id = null
      from public.projects p where k.project_id = p.id and p.bl_projekt_id = p_bl and k.zustaendig_id = p_user;
    update public.projects set zustaendig_id = null where bl_projekt_id = p_bl and zustaendig_id = p_user;
  elsif p_rolle in ('editor', 'viewer') then
    insert into public.bl_mitglieder (bl_projekt_id, user_id, role) values (p_bl, p_user, p_rolle::public.member_role)
      on conflict (bl_projekt_id, user_id) do update set role = excluded.role;
  else
    raise exception 'Rolle ungueltig' using errcode = 'check_violation', hint = 'kistly:lager.rolle';
  end if;
  perform public.aktivitaet_schreiben(null, 'admin', 'Zugang Bundesland: ' || p_rolle);
end $fn$;

-- Zugang zu einem Lager: 'keine', 'viewer' (nur sehen) oder 'editor' (eintragen).
-- Wer ein Lager bekommt, gehoert damit auch zu dessen Bundesland.
create function public.lager_zugang_setzen(p_user uuid, p_project uuid, p_rolle text) returns void
language plpgsql security definer set search_path = public as $fn$
declare v_bl uuid;
begin
  if not public.ist_admin() then
    raise exception 'Nur Admins' using errcode = 'insufficient_privilege', hint = 'kistly:admin.kein_zugriff';
  end if;
  select bl_projekt_id into v_bl from public.projects where id = p_project;
  if v_bl is null or not exists (select 1 from auth.users where id = p_user) then
    raise exception 'Konto oder Lager unbekannt' using errcode = 'no_data_found', hint = 'kistly:lager.unbekannt';
  end if;
  if exists (select 1 from public.app_admins where user_id = p_user) then
    return;   -- Admins sehen ohnehin alles
  end if;
  if p_rolle = 'keine' then
    delete from public.project_members where project_id = p_project and user_id = p_user;
    update public.lager_kategorien set zustaendig_id = null where project_id = p_project and zustaendig_id = p_user;
    update public.projects set zustaendig_id = null where id = p_project and zustaendig_id = p_user;
  elsif p_rolle in ('editor', 'viewer') then
    insert into public.bl_mitglieder (bl_projekt_id, user_id, role) values (v_bl, p_user, 'editor')
      on conflict (bl_projekt_id, user_id) do nothing;
    insert into public.project_members (project_id, user_id, role) values (p_project, p_user, p_rolle::public.member_role)
      on conflict (project_id, user_id) do update set role = excluded.role;
  else
    raise exception 'Rolle ungueltig' using errcode = 'check_violation', hint = 'kistly:lager.rolle';
  end if;
  perform public.aktivitaet_schreiben(null, 'admin', 'Zugang Lager: ' || p_rolle);
end $fn$;

-- Zustaendige Person eines Lagers (oder keine). Nur wer Zugang hat.
create function public.lager_zustaendig_setzen(p_project uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $fn$
begin
  if not public.ist_admin() then
    raise exception 'Nur Admins' using errcode = 'insufficient_privilege', hint = 'kistly:admin.kein_zugriff';
  end if;
  if p_user is not null and not exists (select 1 from public.project_members where project_id = p_project and user_id = p_user) then
    raise exception 'Nur wer Zugang zum Lager hat' using errcode = 'check_violation', hint = 'kistly:lager.zustaendig_ohne_zugang';
  end if;
  update public.projects set zustaendig_id = p_user where id = p_project;
  if not found then
    raise exception 'Lager unbekannt' using errcode = 'no_data_found', hint = 'kistly:lager.unbekannt';
  end if;
end $fn$;

-- Die zustaendige Person setzt nur der Admin (auch nicht ueber die Tabelle).
create or replace function public.fest_halten() returns trigger
language plpgsql security definer set search_path = public as $fn$
begin
  if tg_table_name = 'projects' then
    if new.bl_projekt_id is distinct from old.bl_projekt_id and not public.ist_admin() then
      raise exception 'Das Lager gehoert zu diesem Bundeslandprojekt' using errcode = 'insufficient_privilege', hint = 'kistly:lager.fest';
    end if;
    if new.zustaendig_id is distinct from old.zustaendig_id and not public.ist_admin() and auth.uid() is not null then
      raise exception 'Nur Admins' using errcode = 'insufficient_privilege', hint = 'kistly:admin.kein_zugriff';
    end if;
  elsif tg_table_name = 'bestand' then
    if new.project_id is distinct from old.project_id then
      raise exception 'Ein Ding bleibt in seinem Lager' using errcode = 'insufficient_privilege', hint = 'kistly:lager.fest';
    end if;
  elsif tg_table_name = 'lager_kategorien' then
    if new.project_id is distinct from old.project_id or new.tag_id is distinct from old.tag_id then
      raise exception 'Ein Bereich bleibt in seinem Lager' using errcode = 'insufficient_privilege', hint = 'kistly:lager.fest';
    end if;
  end if;
  return new;
end $fn$;

-- Neues Lager: nur die Admins haben Zugang; wer sonst hinein darf, waehlt der Admin.
create or replace function public.lager_anlegen(p_bl uuid, p_name text, p_notiz text default null) returns public.projects
language plpgsql security definer set search_path = public as $fn$
declare p public.projects;
begin
  if not public.ist_admin() then
    raise exception 'Nur Admins' using errcode = 'insufficient_privilege', hint = 'kistly:admin.kein_zugriff';
  end if;
  if not exists (select 1 from public.bl_projekte where id = p_bl) then
    raise exception 'Bundeslandprojekt unbekannt' using errcode = 'no_data_found', hint = 'kistly:lager.unbekannt';
  end if;
  if length(btrim(coalesce(p_name, ''))) = 0 then
    raise exception 'Name fehlt' using errcode = 'check_violation', hint = 'kistly:lager.name';
  end if;
  insert into public.projects (name, note, owner_id, bl_projekt_id)
    values (btrim(p_name), nullif(btrim(coalesce(p_notiz, '')), ''), auth.uid(), p_bl) returning * into p;
  insert into public.project_members (project_id, user_id, role) values (p.id, auth.uid(), 'owner');
  insert into public.project_members (project_id, user_id, role)
    select p.id, a.user_id, 'owner' from public.app_admins a
  on conflict (project_id, user_id) do update set role = 'owner';
  perform public.bereich_anlegen_intern(p.id, 'Kreatives und Basteln', 10);
  perform public.bereich_anlegen_intern(p.id, 'Essen und Snacks', 20);
  perform public.bereich_anlegen_intern(p.id, 'Verkaufsstand', 30);
  perform public.bereich_anlegen_intern(p.id, 'Sport und Spiel', 40);
  perform public.bereich_anlegen_intern(p.id, 'Bücher und Papier', 50);
  perform public.bereich_anlegen_intern(p.id, 'Technik', 60);
  return p;
end $fn$;

-- Hinweise: dazu kommt fuer Zustaendige, was andere nicht zurueckgebracht haben.
create or replace function public.meine_hinweise() returns table (project_id uuid, lager text, art text, anzahl bigint)
language sql stable security definer set search_path = public as $fn$
  select p.id, p.name, 'ueberfaellig'::text, count(*)
    from public.ausleihen a join public.projects p on p.id = a.project_id
   where a.user_id = auth.uid() and a.zurueck_am is null and a.faellig_am < now() and public.is_member(p.id)
   group by p.id, p.name
  union all
  select p.id, p.name, 'bald'::text, count(*)
    from public.ausleihen a join public.projects p on p.id = a.project_id
   where a.user_id = auth.uid() and a.zurueck_am is null and a.faellig_am >= now() and a.faellig_am < now() + interval '24 hours' and public.is_member(p.id)
   group by p.id, p.name
  union all
  select p.id, p.name, 'knapp'::text, count(*)
    from public.bestand b join public.projects p on p.id = b.project_id
   where b.knapp_seit is not null and public.is_member(p.id)
   group by p.id, p.name
  union all
  select p.id, p.name, 'offen_andere'::text, count(*)
    from public.ausleihen a
    join public.projects p on p.id = a.project_id
    join public.bestand b on b.id = a.bestand_id
    left join public.lager_kategorien k on k.id = b.kategorie_id
   where a.zurueck_am is null and a.faellig_am < now() and a.user_id <> auth.uid() and public.is_member(p.id)
     and coalesce(k.zustaendig_id, p.zustaendig_id) = auth.uid()
   group by p.id, p.name
$fn$;

-- =================================================================== 3. Geld
alter table public.bestand add column preis_cent integer
  check (preis_cent is null or preis_cent between 0 and 100000000);
alter table public.bestand_buchungen
  add column preis_cent integer,
  add column spende boolean not null default false;

-- Buchen wie bisher (0062), dazu: Entnahme als Verkauf oder Spende, mit dem
-- Preis von damals. Die alte Fassung ohne p_spende faellt weg.
drop function public.bestand_buchen(uuid, text, numeric, text, timestamptz);
create function public.bestand_buchen(
  p_bestand uuid, p_art text, p_menge numeric, p_notiz text default null, p_faellig timestamptz default null,
  p_spende boolean default false)
returns public.bestand
language plpgsql security definer set search_path = public as $fn$
declare
  b public.bestand;
  v_neu numeric;
  v_menge numeric;
  v_spende boolean := p_art = 'entnahme' and coalesce(p_spende, false);
begin
  if auth.uid() is null then raise exception 'Nicht angemeldet' using errcode = 'insufficient_privilege'; end if;
  if p_art not in ('entnahme', 'ausleihe', 'zugang', 'korrektur') then
    raise exception 'Unbekannte Buchungsart' using errcode = 'check_violation', hint = 'kistly:lager.art';
  end if;
  if p_menge is null or p_menge = 'NaN'::numeric or p_menge > 1000000000 then
    raise exception 'Menge ungueltig' using errcode = 'check_violation', hint = 'kistly:lager.menge';
  end if;
  v_menge := round(p_menge, 2);
  select * into b from public.bestand where id = p_bestand for update;
  if b.id is null then raise exception 'Bestand unbekannt' using errcode = 'no_data_found', hint = 'kistly:lager.unbekannt'; end if;
  if not public.is_editor(b.project_id) then
    raise exception 'Keine Berechtigung' using errcode = 'insufficient_privilege', hint = 'kistly:lager.kein_zugang';
  end if;
  if p_art = 'korrektur' then
    if v_menge < 0 then raise exception 'Menge ungueltig' using errcode = 'check_violation', hint = 'kistly:lager.menge'; end if;
  else
    if v_menge <= 0 then raise exception 'Menge ungueltig' using errcode = 'check_violation', hint = 'kistly:lager.menge'; end if;
    if not public.lager_eingetragen(b.project_id) then
      raise exception 'Erst am Tuer eintragen' using errcode = 'insufficient_privilege', hint = 'kistly:lager.nicht_eingetragen';
    end if;
  end if;
  if p_art = 'ausleihe' and (p_faellig is null or p_faellig <= now() - interval '1 minute') then
    raise exception 'Rueckgabetermin fehlt' using errcode = 'check_violation', hint = 'kistly:lager.termin';
  end if;

  if p_art in ('entnahme', 'ausleihe') then
    if v_menge > b.menge then
      raise exception 'Nicht genug da' using errcode = 'check_violation', hint = 'kistly:lager.zu_wenig', detail = json_build_object('n', b.menge, 'einheit', b.einheit)::text;
    end if;
    v_neu := b.menge - v_menge;
  elsif p_art = 'zugang' then
    v_neu := b.menge + v_menge;
  else
    v_neu := v_menge;
  end if;

  perform set_config('magazino.buchung', 'ja', true);
  update public.bestand set
    menge = v_neu,
    knapp_seit = case when mindestmenge > 0 and v_neu <= mindestmenge then coalesce(knapp_seit, now()) else null end,
    knapp_push_am = case when mindestmenge > 0 and v_neu <= mindestmenge then knapp_push_am else null end
   where id = b.id returning * into b;
  perform set_config('magazino.buchung', '', true);

  insert into public.bestand_buchungen (project_id, bestand_id, user_id, art, menge, rest, notiz, preis_cent, spende)
  values (b.project_id, b.id, auth.uid(), p_art, v_menge, v_neu, left(p_notiz, 200),
          case when p_art = 'entnahme' then b.preis_cent end, v_spende);
  if p_art = 'ausleihe' then
    insert into public.ausleihen (project_id, bestand_id, user_id, menge, faellig_am, notiz)
    values (b.project_id, b.id, auth.uid(), v_menge, p_faellig, left(p_notiz, 200));
  end if;
  perform public.aktivitaet_schreiben(b.project_id, p_art,
    v_menge::text || ' ' || b.einheit || ' ' || b.name
    || case p_art when 'zugang' then ' hinzugefuegt' when 'korrektur' then ' gezaehlt' else '' end
    || case when v_spende then ' (Spende)' else '' end);
  return b;
end $fn$;

-- Kasse: eingenommenes Geld je Lager. Eintragen darf, wer im Lager eintragen darf.
create table public.kasse (
  id          uuid primary key default gen_random_uuid(),
  project_id  uuid not null references public.projects(id) on delete cascade,
  user_id     uuid default auth.uid() references auth.users(id) on delete set null,
  betrag_cent integer not null check (betrag_cent between 1 and 100000000),
  notiz       text check (notiz is null or length(notiz) <= 200),
  zeit        timestamptz not null default now()
);
create index kasse_projekt_idx on public.kasse (project_id, zeit desc);
alter table public.kasse enable row level security;
create policy kasse_select on public.kasse for select to authenticated using (public.is_member(project_id));
create policy kasse_insert on public.kasse for insert to authenticated
  with check (public.is_editor(project_id) and user_id = auth.uid());
-- Eigener Eintrag am selben Tag oder Admin; sonst bleibt er stehen (Nachvollziehbarkeit).
create policy kasse_delete on public.kasse for delete to authenticated
  using (public.ist_admin() or (user_id = auth.uid() and zeit > now() - interval '1 day'));
revoke all on public.kasse from public, anon;
grant select, insert, delete on public.kasse to authenticated;

-- ============================================================= 4. Profilbild
alter table public.profiles add column avatar_path text
  check (avatar_path is null or (length(avatar_path) <= 200 and split_part(avatar_path, '/', 1) = id::text));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy magazino_avatar_read on storage.objects for select to authenticated
using (
  bucket_id = 'avatars'
  and (
    public.try_uuid((storage.foldername(name))[1]) = auth.uid()
    or public.ist_admin()
    or public.shares_project(public.try_uuid((storage.foldername(name))[1]))
  )
);
create policy magazino_avatar_write on storage.objects for insert to authenticated
with check (bucket_id = 'avatars' and public.try_uuid((storage.foldername(name))[1]) = auth.uid());
create policy magazino_avatar_update on storage.objects for update to authenticated
using (bucket_id = 'avatars' and public.try_uuid((storage.foldername(name))[1]) = auth.uid())
with check (bucket_id = 'avatars' and public.try_uuid((storage.foldername(name))[1]) = auth.uid());
create policy magazino_avatar_delete on storage.objects for delete to authenticated
using (bucket_id = 'avatars' and public.try_uuid((storage.foldername(name))[1]) = auth.uid());

-- ================================================================ 5. Rechte
do $do$
declare f text;
begin
  foreach f in array array[
    'lager_zugang_setzen(uuid, uuid, text)', 'lager_zustaendig_setzen(uuid, uuid)',
    'bestand_buchen(uuid, text, numeric, text, timestamptz, boolean)'] loop
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $do$;
do $t$
declare adm uuid := gen_random_uuid(); a uuid := gen_random_uuid(); b uuid := gen_random_uuid();
        bl uuid := gen_random_uuid(); p1 uuid := gen_random_uuid(); p2 uuid := gen_random_uuid(); bd uuid := gen_random_uuid();
        neu public.projects; r text := ''; n int; s text;
        vor_bl int := (select count(*) from public.bl_mitglieder); vor_pm int := (select count(*) from public.project_members);
begin
  r := r || 'kalender_abo da: ' || (to_regclass('public.kalender_abo') is not null) || '; ';
  r := r || 'echte Zugaenge vorher/nachher gleich: ' || (vor_bl = (select count(*) from public.bl_mitglieder) and vor_pm = (select count(*) from public.project_members)) || '; ';
  insert into auth.users (id, email, instance_id, aud, role) values
    (adm, 'adm@example.invalid', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated'),
    (a, 'a@example.invalid', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated'),
    (b, 'b@example.invalid', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated');
  insert into public.profiles (id, display_name) values (a, 'A') on conflict (id) do nothing;
  insert into public.app_admins (user_id) values (adm);
  insert into public.konto_freigaben (user_id, status) values (adm, 'frei'), (a, 'frei'), (b, 'frei') on conflict (user_id) do update set status = 'frei';
  insert into public.bl_projekte (id, name) values (bl, 'Probeland ' || left(bl::text, 6));
  insert into public.projects (id, name, owner_id, bl_projekt_id) values (p1, 'Probe 1', adm, bl), (p2, 'Probe 2', adm, bl);
  insert into public.project_members (project_id, user_id, role) values (p1, adm, 'owner'), (p2, adm, 'owner');
  insert into public.bestand (id, project_id, name, einheit, menge, art, preis_cent) values (bd, p1, 'Gummibaerli', 'Pkg', 10, 'verbrauch', 150);

  -- Admin teilt zu
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  set local role authenticated;
  perform public.bl_mitglied_setzen(a, bl, 'editor');
  r := r || 'A nach Bundesland: Lager ' || (select count(*) from public.project_members where user_id = a) || ' (erwartet 0); ';
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;
  r := r || 'A sieht Bundesland ' || (select count(*) from public.bl_projekte where id = bl) || ' (1), Lager ' || (select count(*) from public.projects where bl_projekt_id = bl) || ' (0, keine Arbeit offen); ';
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  set local role authenticated;
  perform public.lager_zugang_setzen(a, p1, 'editor');
  perform public.lager_zugang_setzen(b, p2, 'viewer');
  perform public.lager_zustaendig_setzen(p1, a);
  begin perform public.lager_zustaendig_setzen(p2, a); r := r || 'FEHLER zustaendig ohne Zugang; ';
  exception when others then r := r || 'zustaendig ohne Zugang abgelehnt ok; '; end;
  neu := public.lager_anlegen(bl, 'Probe 3');
  reset role;
  r := r || 'neues Lager, Nicht-Admins darin: ' || (select count(*) from public.project_members m where m.project_id = neu.id and not exists (select 1 from public.app_admins x where x.user_id = m.user_id)) || ' (0); ';
  r := r || 'B automatisch im Bundesland: ' || (select count(*) from public.bl_mitglieder where user_id = b and bl_projekt_id = bl) || ' (1); ';

  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;
  r := r || 'A sieht Lager ' || (select count(*) from public.projects where bl_projekt_id = bl) || ' (1); ';
  begin update public.projects set zustaendig_id = null where id = p1;
    r := r || 'A aendert Zustaendig: ' || (select coalesce(zustaendig_id::text, 'leer') = a::text from public.projects where id = p1) || ' (true, unveraendert); ';
  exception when others then r := r || 'A aendert Zustaendig abgelehnt ok; '; end;
  perform public.lager_betreten(p1);
  perform public.bestand_buchen(bd, 'entnahme', 2, null, null, false);
  perform public.bestand_buchen(bd, 'entnahme', 1, null, null, true);
  select string_agg(menge::text || 'x' || preis_cent || case when spende then ' Spende' else ' Verkauf' end, ', ' order by spende) into s
    from public.bestand_buchungen where bestand_id = bd;
  r := r || 'Buchungen: ' || s || ' (2x150 Verkauf, 1x150 Spende); ';
  insert into public.kasse (project_id, betrag_cent, notiz) values (p1, 300, 'Probe');
  r := r || 'Kasse A: ' || (select sum(betrag_cent) from public.kasse where project_id = p1) || ' (300); ';
  update public.profiles set avatar_path = a::text || '/bild.jpg' where id = a;
  r := r || 'eigenes Profilbild: ' || (select avatar_path is not null from public.profiles where id = a) || '; ';
  begin update public.profiles set avatar_path = b::text || '/bild.jpg' where id = a; r := r || 'FEHLER fremder Pfad; ';
  exception when others then r := r || 'fremder Bildpfad abgelehnt ok; '; end;
  reset role;

  insert into public.ausleihen (project_id, bestand_id, user_id, menge, faellig_am) values (p1, bd, adm, 1, now() - interval '1 day');
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;
  r := r || 'Hinweis an Zustaendige: ' || coalesce((select anzahl from public.meine_hinweise() where art = 'offen_andere' and project_id = p1), 0) || ' (1); ';
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin insert into public.kasse (project_id, betrag_cent) values (p1, 100); r := r || 'FEHLER B schreibt fremde Kasse; ';
  exception when others then r := r || 'B fremde Kasse abgelehnt ok; '; end;
  r := r || 'B sieht Kasse P1: ' || (select count(*) from public.kasse where project_id = p1) || ' (0); ';
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  set local role authenticated;
  perform public.bl_mitglied_setzen(a, bl, 'keine');
  reset role;
  r := r || 'A nach keine: Lager ' || (select count(*) from public.project_members where user_id = a) || ' (0), zustaendig weg: ' || (select zustaendig_id is null from public.projects where id = p1) || '; ';
  r := r || 'Speicher avatars: ' || (select count(*) from storage.buckets where id = 'avatars') || ', Regeln: ' || (select count(*) from pg_policies where policyname like 'magazino_avatar_%') || ' (4)';
  raise exception 'PROBELAUF 0066: %', r;
end $t$;
rollback;
