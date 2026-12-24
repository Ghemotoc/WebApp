-- Migration: the site opens in Swedish, Norwegian and Danish (story S1-E18-22).
--
-- What it does:
--   1. Opens Swedish, Norwegian and Danish, after the same checks as the Open choice on
--      Staff › Settings › Markets and languages (admin_set_language_status(), S1-E18-04): every
--      approved tag, genre and mood has a name, both word lists and the help numbers are there, and
--      moderators can read a report in the language or have it translated. When one thing is missing
--      for a language, that language stays closed and the release log says what. The file doesn't fail,
--      because a member's new tag must not hold up every release after it (Quinn, 24 Dec 2026). Staff
--      add what is missing and press Open on the Settings page.
--   2. Adds the setting reports_read_in_firefox, on: staff read reports in these languages with the
--      translator inside desktop Firefox. A language may then open without a moderator who reads it,
--      and a case page gets the button "I read this in Firefox", so a ban still needs a second yes and
--      the person is told that a machine translated the text. The Translate button of S1-E18-04 stays
--      off: its model lost threats and hate in a test (24 Dec 2026; BUILD ORDER and SAFETY threads).
--   3. Names the tags that had no name in these languages yet.
--   4. Marks the report texts of these languages as checked: Robin (languages), Nora (safety) and Laura
--      (legal) each wrote their yes on 23 and 24 December 2026, before this file went live.
--   5. Writes each change to the audit log as the platform's own (actor "system"), with the story as
--      the reason, because no staff member pressed a button.
--
-- Who decided: Robert, 24 Dec 2026, 01:44 UTC ("I actually want the languages to go out as soon as
-- possible"). The other five languages have their own file (101511), so a fault in one group
-- doesn't close the other. To close one language again: Staff › Settings › Markets and languages.
-- Its readers then get English.
-- Where it fits: useOpenInterfaceLanguages() reads the open languages for the language menus, and
-- website_places() for the addresses, hreflang and the sitemap (S1-E18-02).

/* ---------- 1. Moderators read a report with Firefox's own translator ---------- */

-- The setting. It is on from the start: the languages below open because of it.
insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('reports_read_in_firefox', true, false,
   'Staff read reports in other languages with the translator inside desktop Firefox, which sends no text away (S1-E18-22). While it is on, a language may open without a moderator who reads it, and a case page has the button "I read this in Firefox".')
on conflict (key) do nothing;

insert into public.audit_log (actor, action, target_type, target_id, reason, before_values, after_values)
values ('system', 'settings.flag', 'feature_flags', 'reports_read_in_firefox',
  'S1-E18-22: a release turned it on. The Translate button failed its test on 24 December 2026, so staff read reports in Firefox.',
  jsonb_build_object('is_enabled', false), jsonb_build_object('is_enabled', true));

/**
 * Whether moderators have a way to read a report in a language nobody of them reads.
 *
 * Returns: true with the Translate button (case_translation) or Firefox (reports_read_in_firefox).
 * Who calls it: admin_set_language_status() and the releases that open a language.
 */
create function public.reports_can_be_translated()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_feature_enabled('case_translation') or public.is_feature_enabled('reports_read_in_firefox');
$$;

comment on function public.reports_can_be_translated() is
  'Whether moderators can read a report in a language nobody of them reads: the Translate button or Firefox (S1-E18-22).';
revoke all on function public.reports_can_be_translated() from public, anon, authenticated;

/**
 * Whether the signed-in moderator may say that they read this case in Firefox.
 *
 * Input: the case.
 * Returns: true for a moderator who may see and decide it, with the setting on. Unlike the Translate
 *   button it also covers children's safety: in Firefox the text never leaves the computer.
 * Who calls it: the two functions below.
 */
create function public.may_read_case_in_firefox(target public.cases)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.id is not null
    and public.staff_may('moderation', 'act') and public.may_see_case(target.is_safeguarding)
    and public.is_feature_enabled('reports_read_in_firefox');
$$;

comment on function public.may_read_case_in_firefox(public.cases) is
  'Whether the signed-in moderator may say that they read this case in Firefox (S1-E18-22).';
revoke all on function public.may_read_case_in_firefox(public.cases) from public, anon, authenticated;

/**
 * Remembers that a moderator read a case with Firefox's translation. The site can't see that by itself.
 * From then on a ban needs a second yes, and the statement of reasons says that a machine translated
 * the text (DSA art. 17(3)(c)), the same as after the Translate button.
 *
 * Input: the case's ID.
 * Returns: when. A second press keeps the first time, and nothing is logged again.
 * Errors: insufficient_privilege when this moderator may not decide the case or the setting is off;
 *   check_violation when the case is already decided, because its statement has gone out.
 * Who calls it: src/features/moderation/api/caseTranslation.ts.
 */
create function public.admin_mark_case_read_in_firefox(target_case_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  select * into target from public.cases where id = target_case_id for update;
  if target.id is null or not public.may_read_case_in_firefox(target) then
    raise exception 'You can''t decide this case.' using errcode = 'insufficient_privilege';
  end if;
  if target.status <> 'open' then
    raise exception 'This case is already decided.' using errcode = 'check_violation';
  end if;
  if target.translated_at is not null then
    return target.translated_at;
  end if;
  update public.cases set translated_at = now() where id = target.id;
  perform public.log_staff_action('case.read_in_firefox', 'cases', target.id::text, target.user_id);
  return now();
end;
$$;

comment on function public.admin_mark_case_read_in_firefox(uuid) is
  'Remembers that a case was read in Firefox: a ban then needs a second yes and the notice says it (S1-E18-22).';
revoke all on function public.admin_mark_case_read_in_firefox(uuid) from public, anon, authenticated;
grant execute on function public.admin_mark_case_read_in_firefox(uuid) to authenticated;

-- What the case page shows: the same function as before with is_firefox_offered added.
create or replace function public.admin_case_translation(target_case_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.may_see_case(target.is_safeguarding) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  return jsonb_build_object(
    'is_offered', public.may_translate_case(target)
      and jsonb_array_length(public.case_translation_parts(target)) > 0,
    'is_firefox_offered', public.may_read_case_in_firefox(target),
    'translated_at', target.translated_at,
    'ban_asked_at', case when target.status = 'open' then target.ban_asked_at end,
    'may_confirm_ban', public.may_confirm_ban(target),
    'needs_another_moderator', coalesce(target.ban_asked_by_user_id = (select auth.uid()), false)
      and public.another_appeals_decider_exists());
end;
$$;

-- Opening a language on Settings: the same function as before with step 2 changed.
create or replace function public.admin_set_language_status(language_code text, new_status public.language_status) returns public.language_status
language plpgsql security definer
set search_path = ''
as $$
declare
  target public.languages;
  moderator_count integer;
  missing_count integer;
begin
  perform public.require_settings_staff();
  select * into target from public.languages where code = language_code for update;
  if target.id is null then
    raise exception 'There is no such language.' using errcode = 'no_data_found';
  end if;
  -- Step 1: Romanian and English stay open: every screen is written in them. MARKETS-2a: the
  -- Nordic interface languages (sv, da, nb) open and close like any other.
  if target.is_interface and target.code in ('ro', 'en') and new_status <> 'open' then
    raise exception 'The interface is in this language, so it stays open.' using errcode = 'check_violation', hint = 'interface_language';
  end if;
  -- Step 2: criterion 2: a language opens only with a moderator who reads it, or once moderators can
  -- have a reported text translated: with the button, or in Firefox (S1-E18-04, S1-E18-22).
  select moderators into moderator_count from public.language_moderator_counts() where code = language_code;
  if new_status <> 'closed' and coalesce(moderator_count, 0) = 0
     and not public.reports_can_be_translated() then
    raise exception 'No moderator who reads this language is on the rota yet.' using errcode = 'check_violation', hint = 'no_moderator';
  end if;
  -- Step 3 (S1-E18-16): an interface language opens only when every approved tag, genre and mood
  -- has a name in it. The count goes with the refusal, so the page can say how many are missing.
  if new_status = 'open' and target.status <> 'open' and target.is_interface then
    select count(*) into missing_count from public.names_missing_in(target.code) where not is_waiting;
    if missing_count > 0 then
      raise exception '% names are missing in this language.', missing_count
        using errcode = 'check_violation', hint = 'names_missing', detail = missing_count::text;
    end if;
    -- Step 4 (S1-E18-04): and only with its word lists, its help numbers and checked report texts.
    perform public.require_language_safety(target.code);
  end if;
  update public.languages set status = new_status where id = target.id;
  perform public.log_staff_action('settings.language_status', 'languages', target.code, null, null,
    jsonb_build_object('status', target.status), jsonb_build_object('status', new_status));
  return new_status;
end;
$$;

/* ---------- 2. The tag names that were missing ---------- */

-- Tags that staff recommended (CMS-1e) had no name in these languages: the lists of S1-E18-05 to 12
-- left most of them out, and looked for Humor and Honor under the British names that S1-E18-19 had
-- just changed. A name that is there already stays, and a tag this database doesn't have is skipped.
-- Tags are found by their stored name. Robin (languages) approved every name, 24 Dec 2026.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select tags.id, given.language_code, given.name, public.normalise_tag(given.name)
from (values
  ('en', 'adolescență', 'Teenage years'),
  ('en', 'amintiri', 'Memories'),
  ('en', 'apă', 'Water'),
  ('en', 'așteptare', 'Waiting'),
  ('en', 'autobuz', 'Bus'),
  ('en', 'bătrâni', 'Elderly people'),
  ('en', 'bloc', 'Apartment building'),
  ('en', 'brutărie', 'Bakery'),
  ('en', 'bucătărie', 'Kitchen'),
  ('en', 'câine', 'Dog'),
  ('en', 'caragiale', 'Caragiale'),
  ('en', 'cărți', 'Books'),
  ('en', 'cartier', 'Neighborhood'),
  ('en', 'casă', 'Home'),
  ('en', 'ceas', 'Clock'),
  ('en', 'ceață', 'Fog'),
  ('en', 'christmas', 'Christmas'),
  ('en', 'citit', 'Reading'),
  ('en', 'clasic', 'Classic literature'),
  ('en', 'classic', 'Classic'),
  ('en', 'colecție', 'Collection'),
  ('en', 'copii', 'Children'),
  ('en', 'copilărie', 'Childhood years'),
  ('en', 'creangă', 'Creangă'),
  ('en', 'curaj', 'Courage'),
  ('en', 'depozit', 'Warehouse'),
  ('en', 'doliu', 'Mourning'),
  ('en', 'dovleci', 'Pumpkins'),
  ('en', 'echipaj', 'Crew'),
  ('en', 'eminescu', 'Eminescu'),
  ('en', 'eseu', 'Essay'),
  ('en', 'fântână', 'Water well'),
  ('en', 'fantasy urban', 'Urban fantasy'),
  ('en', 'far', 'Lighthouse'),
  ('en', 'fathers and daughters', 'Fathers and daughters'),
  ('en', 'fereastră', 'Window'),
  ('en', 'first friendship', 'First friendship'),
  ('en', 'frați', 'Siblings'),
  ('en', 'frică', 'Fear'),
  ('en', 'furtună', 'Storm'),
  ('en', 'gară', 'Train station'),
  ('en', 'ghost story', 'Ghost story'),
  ('en', 'gothic', 'Gothic'),
  ('en', 'haine', 'Clothes'),
  ('en', 'hartă', 'Map'),
  ('en', 'hărți', 'Maps'),
  ('en', 'iarnă', 'Winter days'),
  ('en', 'insomnie', 'Insomnia'),
  ('en', 'întoarcere acasă', 'Homecoming'),
  ('en', 'inundație', 'Flood'),
  ('en', 'lac', 'Lake'),
  ('en', 'late summer', 'Late summer'),
  ('en', 'legendă', 'Legends'),
  ('en', 'liceu', 'High school'),
  ('en', 'mare', 'By the sea'),
  ('en', 'memorie', 'Remembering'),
  ('en', 'mesaje', 'Messages'),
  ('en', 'minciună', 'Lies'),
  ('en', 'moon', 'The moon'),
  ('en', 'noapte', 'Night'),
  ('en', 'oraș mic', 'Life in a small town'),
  ('en', 'oxigen', 'Oxygen'),
  ('en', 'pană de curent', 'Power outage'),
  ('en', 'părinți', 'Parents'),
  ('en', 'paznic', 'Guard'),
  ('en', 'pescari', 'Fishermen'),
  ('en', 'pisici', 'Cats'),
  ('en', 'plecare', 'Leaving'),
  ('en', 'ploaie', 'Rain'),
  ('en', 'poetry', 'Poetry'),
  ('en', 'poezie', 'Poem'),
  ('en', 'poveste', 'Tale'),
  ('en', 'prieteni', 'Friends'),
  ('en', 'prima dragoste', 'First love'),
  ('en', 'prima iubire', 'In love for the first time'),
  ('en', 'proză poetică', 'Poetic prose'),
  ('en', 'radio', 'Radio'),
  ('en', 'răsărit', 'Sunrise'),
  ('en', 'râu', 'River'),
  ('en', 'robot', 'Robot'),
  ('en', 'sat de baltă', 'Wetland village'),
  ('en', 'schiță', 'Literary sketch'),
  ('en', 'secetă', 'Drought'),
  ('en', 'singurătate', 'Being alone'),
  ('en', 'sisters and brothers', 'Sisters and brothers'),
  ('en', 'small town', 'Small town'),
  ('en', 'stație orbitală', 'Space station'),
  ('en', 'stradă', 'Street'),
  ('en', 'supraviețuire', 'Survival'),
  ('en', 'tată', 'Father'),
  ('en', 'toamnă', 'Autumn'),
  ('en', 'tramvai', 'Tram'),
  ('en', 'tren de noapte', 'Night train'),
  ('en', 'vacanță', 'Vacation'),
  ('en', 'vară', 'Summer'),
  ('en', 'viitor apropiat', 'Near future'),
  ('en', 'winter', 'Winter'),
  ('ro', 'adolescență', 'Adolescență'),
  ('ro', 'amintiri', 'Amintiri'),
  ('ro', 'apă', 'Apă'),
  ('ro', 'așteptare', 'Așteptare'),
  ('ro', 'autobuz', 'Autobuz'),
  ('ro', 'bătrâni', 'Bătrâni'),
  ('ro', 'bloc', 'Bloc'),
  ('ro', 'brutărie', 'Brutărie'),
  ('ro', 'bucătărie', 'Bucătărie'),
  ('ro', 'câine', 'Câine'),
  ('ro', 'caragiale', 'Caragiale'),
  ('ro', 'cărți', 'Cărți'),
  ('ro', 'cartier', 'Cartier'),
  ('ro', 'casă', 'Casă'),
  ('ro', 'ceas', 'Ceas'),
  ('ro', 'ceață', 'Ceață'),
  ('ro', 'christmas', 'Crăciun'),
  ('ro', 'citit', 'Citit'),
  ('ro', 'clasic', 'Clasic'),
  ('ro', 'classic', 'Literatură clasică'),
  ('ro', 'colecție', 'Colecție'),
  ('ro', 'copii', 'Copii'),
  ('ro', 'copilărie', 'Anii copilăriei'),
  ('ro', 'creangă', 'Creangă'),
  ('ro', 'curaj', 'Curaj'),
  ('ro', 'depozit', 'Depozit'),
  ('ro', 'doliu', 'În doliu'),
  ('ro', 'dovleci', 'Dovleci'),
  ('ro', 'echipaj', 'Echipaj'),
  ('ro', 'eminescu', 'Eminescu'),
  ('ro', 'eseu', 'Eseu'),
  ('ro', 'fântână', 'Fântână'),
  ('ro', 'fantasy urban', 'Fantasy urban'),
  ('ro', 'far', 'Far'),
  ('ro', 'fathers and daughters', 'Tați și fiice'),
  ('ro', 'fereastră', 'Fereastră'),
  ('ro', 'first friendship', 'Prima prietenie'),
  ('ro', 'frați', 'Frați'),
  ('ro', 'frică', 'Frică'),
  ('ro', 'furtună', 'Furtună'),
  ('ro', 'gară', 'Gară'),
  ('ro', 'ghost story', 'Poveste cu fantome'),
  ('ro', 'gothic', 'Gotic'),
  ('ro', 'haine', 'Haine'),
  ('ro', 'hartă', 'Hartă'),
  ('ro', 'hărți', 'Hărți'),
  ('ro', 'iarnă', 'Iarnă'),
  ('ro', 'insomnie', 'Insomnie'),
  ('ro', 'întoarcere acasă', 'Întoarcere acasă'),
  ('ro', 'inundație', 'Inundație'),
  ('ro', 'lac', 'Lac'),
  ('ro', 'late summer', 'Sfârșit de vară'),
  ('ro', 'legendă', 'Legende'),
  ('ro', 'liceu', 'Liceu'),
  ('ro', 'mare', 'La mare'),
  ('ro', 'memorie', 'Aducere-aminte'),
  ('ro', 'mesaje', 'Mesaje'),
  ('ro', 'minciună', 'Minciună'),
  ('ro', 'moon', 'Luna'),
  ('ro', 'noapte', 'Noapte'),
  ('ro', 'oraș mic', 'Oraș mic'),
  ('ro', 'oxigen', 'Oxigen'),
  ('ro', 'pană de curent', 'Pană de curent'),
  ('ro', 'părinți', 'Părinți'),
  ('ro', 'paznic', 'Paznic'),
  ('ro', 'pescari', 'Pescari'),
  ('ro', 'pisici', 'Pisici'),
  ('ro', 'plecare', 'Plecare'),
  ('ro', 'ploaie', 'Ploaie'),
  ('ro', 'poetry', 'Versuri'),
  ('ro', 'poezie', 'Poezie'),
  ('ro', 'poveste', 'Poveste'),
  ('ro', 'prieteni', 'Prieteni'),
  ('ro', 'prima dragoste', 'Prima dragoste'),
  ('ro', 'prima iubire', 'Prima iubire'),
  ('ro', 'proză poetică', 'Proză poetică'),
  ('ro', 'radio', 'Radio'),
  ('ro', 'răsărit', 'Răsărit'),
  ('ro', 'râu', 'Râu'),
  ('ro', 'robot', 'Robot'),
  ('ro', 'sat de baltă', 'Sat de baltă'),
  ('ro', 'schiță', 'Schiță'),
  ('ro', 'secetă', 'Secetă'),
  ('ro', 'singurătate', 'De unul singur'),
  ('ro', 'sisters and brothers', 'Frați și surori'),
  ('ro', 'small town', 'Viața într-un oraș mic'),
  ('ro', 'stație orbitală', 'Stație orbitală'),
  ('ro', 'stradă', 'Stradă'),
  ('ro', 'supraviețuire', 'Supraviețuire'),
  ('ro', 'tată', 'Tată'),
  ('ro', 'toamnă', 'Toamnă'),
  ('ro', 'tramvai', 'Tramvai'),
  ('ro', 'tren de noapte', 'Tren de noapte'),
  ('ro', 'vacanță', 'Vacanță'),
  ('ro', 'vară', 'Vară'),
  ('ro', 'viitor apropiat', 'Viitor apropiat'),
  ('ro', 'winter', 'Zile de iarnă'),
  ('sv', 'Art', 'Konst'),
  ('sv', 'City', 'Stad'),
  ('sv', 'Coming of age', 'Att växa upp'),
  ('sv', 'Diary', 'Dagbok'),
  ('sv', 'Dragons', 'Drakar'),
  ('sv', 'Drama', 'Drama'),
  ('sv', 'Dystopia', 'Dystopi'),
  ('sv', 'Everyday life', 'Vardagsliv'),
  ('sv', 'Fairy tale', 'Saga'),
  ('sv', 'Fantasy', 'Fantasy'),
  ('sv', 'Folklore', 'Folktro'),
  ('sv', 'Grandparents', 'Mor- och farföräldrar'),
  ('sv', 'Historical', 'Historiskt'),
  ('sv', 'Honor', 'Heder'),
  ('sv', 'Hope', 'Hopp'),
  ('sv', 'Horror', 'Skräck'),
  ('sv', 'Humor', 'Humor'),
  ('sv', 'Letters', 'Brev'),
  ('sv', 'Loss', 'Förlust'),
  ('sv', 'Memoir', 'Memoarer'),
  ('sv', 'Music', 'Musik'),
  ('sv', 'Mystery', 'Mysterier'),
  ('sv', 'Mythology', 'Mytologi'),
  ('sv', 'Neighbors', 'Grannar'),
  ('sv', 'Paranormal', 'Paranormalt'),
  ('sv', 'Romance', 'Romantik'),
  ('sv', 'School', 'Skola'),
  ('sv', 'Science fiction', 'Science fiction'),
  ('sv', 'Set in Romania', 'Utspelar sig i Rumänien'),
  ('sv', 'Short story', 'Novell'),
  ('sv', 'Space', 'Rymden'),
  ('sv', 'Sport', 'Sport'),
  ('sv', 'Superheroes', 'Superhjältar'),
  ('sv', 'Thriller', 'Thriller'),
  ('sv', 'Time travel', 'Tidsresor'),
  ('sv', 'Travel', 'Resor'),
  ('sv', 'Village', 'By'),
  ('sv', 'adolescență', 'Tonåren'),
  ('sv', 'amintiri', 'Minnesbilder'),
  ('sv', 'apă', 'Vatten'),
  ('sv', 'așteptare', 'Väntan'),
  ('sv', 'autobuz', 'Buss'),
  ('sv', 'bătrâni', 'Gamla människor'),
  ('sv', 'bloc', 'Hyreshus'),
  ('sv', 'brutărie', 'Bageri'),
  ('sv', 'bucătărie', 'Kök'),
  ('sv', 'câine', 'Hund'),
  ('sv', 'caragiale', 'Caragiale'),
  ('sv', 'cărți', 'Böcker'),
  ('sv', 'cartier', 'Kvarter'),
  ('sv', 'casă', 'Hem'),
  ('sv', 'ceas', 'Klocka'),
  ('sv', 'ceață', 'Dimma'),
  ('sv', 'christmas', 'Jul'),
  ('sv', 'citit', 'Läsning'),
  ('sv', 'clasic', 'Klassisk litteratur'),
  ('sv', 'classic', 'Klassiker'),
  ('sv', 'colecție', 'Samling'),
  ('sv', 'copii', 'Barn'),
  ('sv', 'copilărie', 'Barndomsåren'),
  ('sv', 'creangă', 'Creangă'),
  ('sv', 'curaj', 'Mod'),
  ('sv', 'depozit', 'Lagerlokal'),
  ('sv', 'doliu', 'Sorgetid'),
  ('sv', 'dovleci', 'Pumpor'),
  ('sv', 'echipaj', 'Besättning'),
  ('sv', 'eminescu', 'Eminescu'),
  ('sv', 'eseu', 'Essä'),
  ('sv', 'fântână', 'Brunn'),
  ('sv', 'fantasy urban', 'Urban fantasy'),
  ('sv', 'far', 'Fyr'),
  ('sv', 'fathers and daughters', 'Fäder och döttrar'),
  ('sv', 'fereastră', 'Fönster'),
  ('sv', 'first friendship', 'Första vänskapen'),
  ('sv', 'frați', 'Syskon'),
  ('sv', 'frică', 'Rädsla'),
  ('sv', 'furtună', 'Storm'),
  ('sv', 'gară', 'Tågstation'),
  ('sv', 'ghost story', 'Spökhistoria'),
  ('sv', 'gothic', 'Gotiskt'),
  ('sv', 'haine', 'Kläder'),
  ('sv', 'hartă', 'Karta'),
  ('sv', 'hărți', 'Kartor'),
  ('sv', 'iarnă', 'Vinterdagar'),
  ('sv', 'insomnie', 'Sömnlöshet'),
  ('sv', 'întoarcere acasă', 'Hemkomst'),
  ('sv', 'inundație', 'Översvämning'),
  ('sv', 'lac', 'Sjö'),
  ('sv', 'late summer', 'Sensommar'),
  ('sv', 'legendă', 'Legender'),
  ('sv', 'liceu', 'Gymnasiet'),
  ('sv', 'mare', 'Vid havet'),
  ('sv', 'memorie', 'Att minnas'),
  ('sv', 'mesaje', 'Meddelanden'),
  ('sv', 'minciună', 'Lögner'),
  ('sv', 'moon', 'Månen'),
  ('sv', 'noapte', 'Natt'),
  ('sv', 'oraș mic', 'Livet i en småstad'),
  ('sv', 'oxigen', 'Syre'),
  ('sv', 'pană de curent', 'Strömavbrott'),
  ('sv', 'părinți', 'Föräldrar'),
  ('sv', 'paznic', 'Vakt'),
  ('sv', 'pescari', 'Fiskare'),
  ('sv', 'pisici', 'Katter'),
  ('sv', 'plecare', 'Avfärd'),
  ('sv', 'ploaie', 'Regn'),
  ('sv', 'poetry', 'Poesi'),
  ('sv', 'poezie', 'Dikt'),
  ('sv', 'poveste', 'Berättelse'),
  ('sv', 'prieteni', 'Vänner'),
  ('sv', 'prima dragoste', 'Första kärleken'),
  ('sv', 'prima iubire', 'Kär för första gången'),
  ('sv', 'proză poetică', 'Poetisk prosa'),
  ('sv', 'radio', 'Radio'),
  ('sv', 'răsărit', 'Soluppgång'),
  ('sv', 'râu', 'Flod'),
  ('sv', 'robot', 'Robot'),
  ('sv', 'sat de baltă', 'By i våtmarken'),
  ('sv', 'schiță', 'Prosaskiss'),
  ('sv', 'secetă', 'Torka'),
  ('sv', 'singurătate', 'Att vara ensam'),
  ('sv', 'sisters and brothers', 'Systrar och bröder'),
  ('sv', 'small town', 'Småstad'),
  ('sv', 'stație orbitală', 'Rymdstation'),
  ('sv', 'stradă', 'Gata'),
  ('sv', 'supraviețuire', 'Överlevnad'),
  ('sv', 'tată', 'Pappa'),
  ('sv', 'toamnă', 'Höst'),
  ('sv', 'tramvai', 'Spårvagn'),
  ('sv', 'tren de noapte', 'Nattåg'),
  ('sv', 'vacanță', 'Semester'),
  ('sv', 'vară', 'Sommar'),
  ('sv', 'viitor apropiat', 'Nära framtid'),
  ('sv', 'winter', 'Vinter'),
  ('nb', 'Art', 'Kunst'),
  ('nb', 'City', 'By'),
  ('nb', 'Coming of age', 'Å bli voksen'),
  ('nb', 'Diary', 'Dagbok'),
  ('nb', 'Dragons', 'Drager'),
  ('nb', 'Drama', 'Drama'),
  ('nb', 'Dystopia', 'Dystopi'),
  ('nb', 'Everyday life', 'Hverdagsliv'),
  ('nb', 'Fairy tale', 'Eventyr'),
  ('nb', 'Fantasy', 'Fantasy'),
  ('nb', 'Folklore', 'Folketro'),
  ('nb', 'Grandparents', 'Besteforeldre'),
  ('nb', 'Historical', 'Historisk'),
  ('nb', 'Honor', 'Ære'),
  ('nb', 'Hope', 'Håp'),
  ('nb', 'Horror', 'Skrekk'),
  ('nb', 'Humor', 'Humor'),
  ('nb', 'Letters', 'Brev'),
  ('nb', 'Loss', 'Tap'),
  ('nb', 'Memoir', 'Memoarer'),
  ('nb', 'Music', 'Musikk'),
  ('nb', 'Mystery', 'Mysterier'),
  ('nb', 'Mythology', 'Mytologi'),
  ('nb', 'Neighbors', 'Naboer'),
  ('nb', 'Paranormal', 'Paranormalt'),
  ('nb', 'Romance', 'Romantikk'),
  ('nb', 'School', 'Skole'),
  ('nb', 'Science fiction', 'Science fiction'),
  ('nb', 'Set in Romania', 'Foregår i Romania'),
  ('nb', 'Short story', 'Novelle'),
  ('nb', 'Space', 'Verdensrommet'),
  ('nb', 'Sport', 'Sport'),
  ('nb', 'Superheroes', 'Superhelter'),
  ('nb', 'Thriller', 'Thriller'),
  ('nb', 'Time travel', 'Tidsreiser'),
  ('nb', 'Travel', 'På reise'),
  ('nb', 'Village', 'Bygd'),
  ('nb', 'adolescență', 'Tenårene'),
  ('nb', 'amintiri', 'Erindringer'),
  ('nb', 'apă', 'Vann'),
  ('nb', 'așteptare', 'Venting'),
  ('nb', 'autobuz', 'Buss'),
  ('nb', 'bătrâni', 'Gamle mennesker'),
  ('nb', 'bloc', 'Boligblokk'),
  ('nb', 'brutărie', 'Bakeri'),
  ('nb', 'bucătărie', 'Kjøkken'),
  ('nb', 'câine', 'Hund'),
  ('nb', 'caragiale', 'Caragiale'),
  ('nb', 'cărți', 'Bøker'),
  ('nb', 'cartier', 'Nabolag'),
  ('nb', 'casă', 'Hjem'),
  ('nb', 'ceas', 'Klokke'),
  ('nb', 'ceață', 'Tåke'),
  ('nb', 'christmas', 'Jul'),
  ('nb', 'citit', 'Lesing'),
  ('nb', 'clasic', 'Klassisk litteratur'),
  ('nb', 'classic', 'Klassiker'),
  ('nb', 'colecție', 'Samling'),
  ('nb', 'copii', 'Barn'),
  ('nb', 'copilărie', 'Barndomsårene'),
  ('nb', 'creangă', 'Creangă'),
  ('nb', 'curaj', 'Mot'),
  ('nb', 'depozit', 'Lagerbygning'),
  ('nb', 'doliu', 'Sørgetid'),
  ('nb', 'dovleci', 'Gresskar'),
  ('nb', 'echipaj', 'Mannskap'),
  ('nb', 'eminescu', 'Eminescu'),
  ('nb', 'eseu', 'Essay'),
  ('nb', 'fântână', 'Brønn'),
  ('nb', 'fantasy urban', 'Urban fantasy'),
  ('nb', 'far', 'Fyrtårn'),
  ('nb', 'fathers and daughters', 'Fedre og døtre'),
  ('nb', 'fereastră', 'Vindu'),
  ('nb', 'first friendship', 'Første vennskap'),
  ('nb', 'frați', 'Søsken'),
  ('nb', 'frică', 'Frykt'),
  ('nb', 'furtună', 'Storm'),
  ('nb', 'gară', 'Togstasjon'),
  ('nb', 'ghost story', 'Spøkelseshistorie'),
  ('nb', 'gothic', 'Gotisk'),
  ('nb', 'haine', 'Klær'),
  ('nb', 'hartă', 'Et kart'),
  ('nb', 'hărți', 'Kart'),
  ('nb', 'iarnă', 'Vinterdager'),
  ('nb', 'insomnie', 'Søvnløshet'),
  ('nb', 'întoarcere acasă', 'Hjemkomst'),
  ('nb', 'inundație', 'Flom'),
  ('nb', 'lac', 'Innsjø'),
  ('nb', 'late summer', 'Sensommer'),
  ('nb', 'legendă', 'Legender'),
  ('nb', 'liceu', 'Videregående skole'),
  ('nb', 'mare', 'Ved havet'),
  ('nb', 'memorie', 'Hukommelse'),
  ('nb', 'mesaje', 'Meldinger'),
  ('nb', 'minciună', 'Løgner'),
  ('nb', 'moon', 'Månen'),
  ('nb', 'noapte', 'Natt'),
  ('nb', 'oraș mic', 'Livet i en småby'),
  ('nb', 'oxigen', 'Oksygen'),
  ('nb', 'pană de curent', 'Strømbrudd'),
  ('nb', 'părinți', 'Foreldre'),
  ('nb', 'paznic', 'Vakt'),
  ('nb', 'pescari', 'Fiskere'),
  ('nb', 'pisici', 'Katter'),
  ('nb', 'plecare', 'Avreise'),
  ('nb', 'ploaie', 'Regn'),
  ('nb', 'poetry', 'Poesi'),
  ('nb', 'poezie', 'Dikt'),
  ('nb', 'poveste', 'Fortelling'),
  ('nb', 'prieteni', 'Venner'),
  ('nb', 'prima dragoste', 'Første kjærlighet'),
  ('nb', 'prima iubire', 'Forelsket for første gang'),
  ('nb', 'proză poetică', 'Poetisk prosa'),
  ('nb', 'radio', 'Radio'),
  ('nb', 'răsărit', 'Soloppgang'),
  ('nb', 'râu', 'Elv'),
  ('nb', 'robot', 'Robot'),
  ('nb', 'sat de baltă', 'Bygd i våtmarken'),
  ('nb', 'schiță', 'Prosaskisse'),
  ('nb', 'secetă', 'Tørke'),
  ('nb', 'singurătate', 'Å være alene'),
  ('nb', 'sisters and brothers', 'Søstre og brødre'),
  ('nb', 'small town', 'Småby'),
  ('nb', 'stație orbitală', 'Romstasjon'),
  ('nb', 'stradă', 'Gate'),
  ('nb', 'supraviețuire', 'Overlevelse'),
  ('nb', 'tată', 'Far'),
  ('nb', 'toamnă', 'Høst'),
  ('nb', 'tramvai', 'Trikk'),
  ('nb', 'tren de noapte', 'Nattog'),
  ('nb', 'vacanță', 'Ferie'),
  ('nb', 'vară', 'Sommer'),
  ('nb', 'viitor apropiat', 'Nær fremtid'),
  ('nb', 'winter', 'Vinter'),
  ('da', 'Art', 'Kunst'),
  ('da', 'City', 'By'),
  ('da', 'Coming of age', 'At blive voksen'),
  ('da', 'Diary', 'Dagbog'),
  ('da', 'Dragons', 'Drager'),
  ('da', 'Drama', 'Drama'),
  ('da', 'Dystopia', 'Dystopi'),
  ('da', 'Everyday life', 'Hverdagsliv'),
  ('da', 'Fairy tale', 'Eventyr'),
  ('da', 'Fantasy', 'Fantasy'),
  ('da', 'Folklore', 'Folketro'),
  ('da', 'Grandparents', 'Bedsteforældre'),
  ('da', 'Historical', 'Historisk'),
  ('da', 'Honor', 'Ære'),
  ('da', 'Hope', 'Håb'),
  ('da', 'Horror', 'Gys'),
  ('da', 'Humor', 'Humor'),
  ('da', 'Letters', 'Breve'),
  ('da', 'Loss', 'Tab'),
  ('da', 'Memoir', 'Erindringer'),
  ('da', 'Music', 'Musik'),
  ('da', 'Mystery', 'Mysterier'),
  ('da', 'Mythology', 'Mytologi'),
  ('da', 'Neighbors', 'Naboer'),
  ('da', 'Paranormal', 'Paranormalt'),
  ('da', 'Romance', 'Romantik'),
  ('da', 'School', 'Skole'),
  ('da', 'Science fiction', 'Science fiction'),
  ('da', 'Set in Romania', 'Foregår i Rumænien'),
  ('da', 'Short story', 'Novelle'),
  ('da', 'Space', 'Rummet'),
  ('da', 'Sport', 'Sport'),
  ('da', 'Superheroes', 'Superhelte'),
  ('da', 'Thriller', 'Thriller'),
  ('da', 'Time travel', 'Tidsrejser'),
  ('da', 'Travel', 'Rejser'),
  ('da', 'Village', 'Landsby'),
  ('da', 'adolescență', 'Teenageårene'),
  ('da', 'amintiri', 'Gamle minder'),
  ('da', 'apă', 'Vand'),
  ('da', 'așteptare', 'Ventetid'),
  ('da', 'autobuz', 'Bus'),
  ('da', 'bătrâni', 'Gamle mennesker'),
  ('da', 'bloc', 'Boligblok'),
  ('da', 'brutărie', 'Bageri'),
  ('da', 'bucătărie', 'Køkken'),
  ('da', 'câine', 'Hund'),
  ('da', 'caragiale', 'Caragiale'),
  ('da', 'cărți', 'Bøger'),
  ('da', 'cartier', 'Kvarter'),
  ('da', 'casă', 'Hjem'),
  ('da', 'ceas', 'Ur'),
  ('da', 'ceață', 'Tåge'),
  ('da', 'christmas', 'Jul'),
  ('da', 'citit', 'Læsning'),
  ('da', 'clasic', 'Klassisk litteratur'),
  ('da', 'classic', 'Klassiker'),
  ('da', 'colecție', 'Samling'),
  ('da', 'copii', 'Børn'),
  ('da', 'copilărie', 'Barndomsårene'),
  ('da', 'creangă', 'Creangă'),
  ('da', 'curaj', 'Mod'),
  ('da', 'depozit', 'Lagerbygning'),
  ('da', 'doliu', 'Sørgetid'),
  ('da', 'dovleci', 'Græskar'),
  ('da', 'echipaj', 'Besætning'),
  ('da', 'eminescu', 'Eminescu'),
  ('da', 'eseu', 'Essay'),
  ('da', 'fântână', 'Brønd'),
  ('da', 'fantasy urban', 'Urban fantasy'),
  ('da', 'far', 'Fyrtårn'),
  ('da', 'fathers and daughters', 'Fædre og døtre'),
  ('da', 'fereastră', 'Vindue'),
  ('da', 'first friendship', 'Første venskab'),
  ('da', 'frați', 'Søskende'),
  ('da', 'frică', 'Frygt'),
  ('da', 'furtună', 'Storm'),
  ('da', 'gară', 'Banegård'),
  ('da', 'ghost story', 'Spøgelseshistorie'),
  ('da', 'gothic', 'Gotisk'),
  ('da', 'haine', 'Tøj'),
  ('da', 'hartă', 'Et landkort'),
  ('da', 'hărți', 'Landkort'),
  ('da', 'iarnă', 'Vinterdage'),
  ('da', 'insomnie', 'Søvnløshed'),
  ('da', 'întoarcere acasă', 'Hjemkomst'),
  ('da', 'inundație', 'Oversvømmelse'),
  ('da', 'lac', 'Sø'),
  ('da', 'late summer', 'Sensommer'),
  ('da', 'legendă', 'Legender'),
  ('da', 'liceu', 'Gymnasiet'),
  ('da', 'mare', 'Ved havet'),
  ('da', 'memorie', 'Hukommelse'),
  ('da', 'mesaje', 'Beskeder'),
  ('da', 'minciună', 'Løgne'),
  ('da', 'moon', 'Månen'),
  ('da', 'noapte', 'Nat'),
  ('da', 'oraș mic', 'Livet i en provinsby'),
  ('da', 'oxigen', 'Ilt'),
  ('da', 'pană de curent', 'Strømafbrydelse'),
  ('da', 'părinți', 'Forældre'),
  ('da', 'paznic', 'Vagt'),
  ('da', 'pescari', 'Fiskere'),
  ('da', 'pisici', 'Katte'),
  ('da', 'plecare', 'Afrejse'),
  ('da', 'ploaie', 'Regn'),
  ('da', 'poetry', 'Poesi'),
  ('da', 'poezie', 'Digt'),
  ('da', 'poveste', 'Fortælling'),
  ('da', 'prieteni', 'Venner'),
  ('da', 'prima dragoste', 'Første kærlighed'),
  ('da', 'prima iubire', 'Forelsket for første gang'),
  ('da', 'proză poetică', 'Poetisk prosa'),
  ('da', 'radio', 'Radio'),
  ('da', 'răsărit', 'Solopgang'),
  ('da', 'râu', 'Flod'),
  ('da', 'robot', 'Robot'),
  ('da', 'sat de baltă', 'Landsby i vådområdet'),
  ('da', 'schiță', 'Prosaskitse'),
  ('da', 'secetă', 'Tørke'),
  ('da', 'singurătate', 'At være alene'),
  ('da', 'sisters and brothers', 'Søstre og brødre'),
  ('da', 'small town', 'Provinsby'),
  ('da', 'stație orbitală', 'Rumstation'),
  ('da', 'stradă', 'Gade'),
  ('da', 'supraviețuire', 'Overlevelse'),
  ('da', 'tată', 'Far'),
  ('da', 'toamnă', 'Efterår'),
  ('da', 'tramvai', 'Sporvogn'),
  ('da', 'tren de noapte', 'Nattog'),
  ('da', 'vacanță', 'Ferie'),
  ('da', 'vară', 'Sommer'),
  ('da', 'viitor apropiat', 'Nær fremtid'),
  ('da', 'winter', 'Vinter')
) as given (language_code, stored_name, name)
join public.tags on tags.normalised_name = public.normalise_tag(given.stored_name)
on conflict do nothing;

/* ---------- 3. The languages open ---------- */

do $$
declare
  language_code text;
  target public.languages;
  moderator_count integer;
  missing_names text;
  -- Everything that is missing, in words; empty when the language may open.
  problems text[];
begin
  foreach language_code in array array['sv', 'nb', 'da'] loop
    problems := array[]::text[];
    select * into target from public.languages
    where languages.code = language_code and languages.is_interface for update;
    if target.id is null then
      raise exception 'The site has no interface language %.', language_code;
    end if;
    -- Staff opened it before this file ran: its checks passed then, and there is nothing to change.
    continue when target.status = 'open';

    -- Check 1: a moderator reads the language, or staff can have a report translated.
    -- Counted here, because language_moderator_counts() answers signed-in staff only.
    select count(distinct staff_languages.user_id) into moderator_count
    from public.staff_languages
    join public.staff_roles on staff_roles.user_id = staff_languages.user_id
    where staff_languages.language_code = target.code
      and staff_roles.role in ('owner', 'admin', 'moderator');
    if moderator_count = 0 and not public.reports_can_be_translated() then
      problems := problems || 'no moderator reads it, and staff can''t have a report translated'::text;
    end if;

    -- Check 2: every approved tag, genre and mood has a name. The message names the first twenty.
    select string_agg(missing.kind || ' ' || missing.english, ', ') into missing_names
    from (select names.kind, names.english from public.names_missing_in(language_code) as names
          where not names.is_waiting order by names.kind, names.english limit 20) as missing;
    if missing_names is not null then
      problems := problems || ('names are missing: ' || missing_names);
    end if;

    -- The three yeses on the report texts, recorded before check 3 asks for them.
    if not target.are_report_texts_checked then
      update public.languages set are_report_texts_checked = true where id = target.id;
      insert into public.audit_log
        (actor, action, target_type, target_id, reason, before_values, after_values)
      values ('system', 'settings.language_report_texts', 'languages', language_code,
        'S1-E18-22: languages, safety and legal each said yes on 23 and 24 December 2026.',
        jsonb_build_object('checked', false), jsonb_build_object('checked', true));
    end if;

    -- Check 3: the word lists, the help numbers and the checked report texts. It answers with an
    -- error, and only its own kind of error counts as "missing" here.
    begin
      perform public.require_language_safety(language_code);
    exception when check_violation then
      problems := problems || sqlerrm;
    end;

    -- Something is missing: the language stays closed, the release goes on and its log says why.
    if cardinality(problems) > 0 then
      raise warning 'S1-E18-22: % stays closed: %', language_code, array_to_string(problems, '; ');
      continue;
    end if;

    update public.languages set status = 'open' where id = target.id;
    insert into public.audit_log
      (actor, action, target_type, target_id, reason, before_values, after_values)
    values ('system', 'settings.language_status', 'languages', language_code,
      'S1-E18-22: opened by a release, after the same checks as the Settings page.',
      jsonb_build_object('status', target.status), jsonb_build_object('status', 'open'));
  end loop;
end;
$$;

-- The sitemap's copy, so search engines hear about the new addresses now and not at the next hour.
select public.refresh_sitemap_rows();
