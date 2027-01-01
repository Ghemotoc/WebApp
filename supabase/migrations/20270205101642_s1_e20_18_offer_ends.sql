/*
 * Migration: the texts that stop offering free Pro on 1 February 2027 (story S1-E20-18; Oscar,
 * 31 December 2026).
 *
 * Why: everyone who joins by 31 January 2027 gets Pro free for 12 months (Robert, 12 Dec 2026,
 * OFFER-1). From 1 February, 00:00 Romanian time, no page may invite anyone to join for it.
 * What it does:
 *   1. The offer's lines (the banner, the closing line and the prompt to join) end at that moment.
 *      Ten of them ended an hour later and ten a minute earlier.
 *   2. The Help page "Plans and free Pro" gets a version that starts on 1 February in ten
 *      languages: "who joins by" becomes "who joined by".
 *   3. Support's ready answer "Free Pro" has no start date of its own, so a job changes its one
 *      sentence when the day comes, and then removes itself.
 * Already in place: "Is it free?" (S1-E2-33) and the Plans page (S1-E20-14) have a version from
 *   1 February, and the website's own lines read the same moment from earlyMemberOffer.ts.
 * Words: Arthur (English) and Robin (nine languages), 1 January 2027.
 * Errors: raises check_violation when a Help page would not pass the checks that Publish runs.
 * Tested in: supabase/tests/database/744-offer-ends.test.sql.
 */

/* ---------- 1. The offer's lines end with the offer ---------- */

-- Only lines that still end around that midnight, so an end that staff moved stays as it is.
update public.join_prompt_promotions
set ends_at = timestamptz '2027-02-01 00:00:00+02'
where ends_at in (timestamptz '2027-01-31 21:59:00+00', timestamptz '2027-01-31 22:59:00+00');

/* ---------- 2. The Help page from 1 February ---------- */

create temporary table help_lines (language_code text primary key, old_line text not null, new_line text not null);
insert into help_lines (language_code, old_line, new_line) values
  ('en', '- Everyone who joins by 31 January 2027 gets it free for 12 months once plans open.', '- Everyone who joined by 31 January 2027 gets it free for 12 months once plans open.'),
  ('ro', '- Oricine se alătură până la 31 ianuarie 2027 îl primește gratuit 12 luni de la deschiderea planurilor.', '- Oricine s-a alăturat până la 31 ianuarie 2027 îl primește gratuit 12 luni de la deschiderea planurilor.'),
  ('sv', '- Alla som går med senast den 31 januari 2027 får det gratis i 12 månader när abonnemangen öppnar.', '- Alla som gick med senast den 31 januari 2027 får det gratis i 12 månader när abonnemangen öppnar.'),
  ('nb', '- Alle som blir med senest 31. januar 2027, får det gratis i 12 måneder når abonnementene åpner.', '- Alle som ble med senest 31. januar 2027, får det gratis i 12 måneder når abonnementene åpner.'),
  ('da', '- Alle, der bliver medlem senest 31. januar 2027, får det gratis i 12 måneder, når abonnementerne åbner.', '- Alle, der blev medlem senest 31. januar 2027, får det gratis i 12 måneder, når abonnementerne åbner.'),
  ('de', '- Alle, die sich bis zum 31. Januar 2027 registrieren, bekommen es 12 Monate kostenlos, sobald die Tarife starten.', '- Alle, die sich bis zum 31. Januar 2027 registriert haben, bekommen es 12 Monate kostenlos, sobald die Tarife starten.'),
  ('fr', '- Toutes les personnes qui s’inscrivent au plus tard le 31 janvier 2027 le reçoivent gratuitement pendant 12 mois dès l’ouverture des formules.', '- Toutes les personnes qui se sont inscrites au plus tard le 31 janvier 2027 le reçoivent gratuitement pendant 12 mois dès l’ouverture des formules.'),
  ('es', '- Todas las personas que se registran a más tardar el 31 de enero de 2027 lo reciben gratis durante 12 meses cuando abran los planes.', '- Todas las personas que se registraron a más tardar el 31 de enero de 2027 lo reciben gratis durante 12 meses cuando abran los planes.'),
  ('it', '- Chiunque si iscriva entro il 31 gennaio 2027 lo ha gratis per 12 mesi dall’apertura dei piani.', '- Chiunque si sia iscritto entro il 31 gennaio 2027 lo ha gratis per 12 mesi dall’apertura dei piani.'),
  ('pt', '- Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses a partir da abertura dos planos.', '- Quem criou a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses a partir da abertura dos planos.');

do $$
declare
  live_row public.cms_versions;
  words record;
  content_problems text[];
begin
  for live_row in
    select * from public.cms_live_versions('help_page') as live where live.entry_key = 'plans-and-free-pro'
  loop
    -- Step 1: only where today's sentence still stands. A page that staff changed keeps its words.
    select * into words from help_lines where help_lines.language_code = live_row.language_code;
    continue when words is null or strpos(live_row.content ->> 'body', words.old_line) = 0;
    -- Step 2: the same page with the one sentence changed, checked the way Publish does.
    live_row.content := live_row.content
      || jsonb_build_object('body', replace(live_row.content ->> 'body', words.old_line, words.new_line));
    content_problems := public.cms_content_problems(live_row);
    if cardinality(content_problems) > 0 then
      raise exception '% in % has problems: %', live_row.entry_key, live_row.language_code, content_problems
        using errcode = 'check_violation';
    end if;
    -- Step 3: a version that starts on 1 February, or today when that day has passed.
    insert into public.cms_versions
      (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
    values (live_row.content_kind, live_row.entry_key, live_row.market_code, live_row.language_code,
      live_row.content, 'published', greatest(date '2027-02-01', public.romania_today()), clock_timestamp());
  end loop;
end;
$$;

drop table help_lines;

/* ---------- 3. Support's ready answer ---------- */

/*
 * end_offer_in_support_answer: changes the sentence about the offer in the ready answer "Free Pro"
 * once the offer has ended, then removes its own job.
 * Input: the moment to act for (now, unless a test gives another one).
 * Returns: how many answers changed; 0 while the offer runs. Errors: none.
 * Internal: pg_cron, every minute of 31 January and 1 February, until the one time it works.
 */
create function public.end_offer_in_support_answer(at_moment timestamptz default now()) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  changed integer;
begin
  -- Step 1: the offer still runs.
  if at_moment < timestamptz '2027-02-01 00:00:00+02' then
    return 0;
  end if;
  -- Step 2: one sentence, only where the old words still stand. Translations of the old answer go,
  -- as they do when staff change it (admin_save_canned_reply), so nobody sends the old words.
  update public.support_canned_replies
  set body_en = replace(body_en, 'Everyone else who joins by 31 January 2027', 'Everyone else who joined by 31 January 2027'),
    body_ro = replace(body_ro, 'Oricine altcineva se alătură până la 31 ianuarie 2027',
      'Oricine altcineva s-a alăturat până la 31 ianuarie 2027'),
    other_languages = '{}'::jsonb
  where deleted_at is null
    and (strpos(body_en, 'Everyone else who joins by 31 January 2027') > 0
      or strpos(body_ro, 'Oricine altcineva se alătură până la 31 ianuarie 2027') > 0);
  get diagnostics changed = row_count;
  -- Step 3: once is enough.
  perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'end-offer-in-support-answer';
  return changed;
end;
$$;

revoke execute on function public.end_offer_in_support_answer(timestamptz) from public, anon, authenticated;
comment on function public.end_offer_in_support_answer(timestamptz) is
  'Internal: changes the sentence about joining by 31 January 2027 in the ready support answer once that day has passed, then removes its own job (S1-E20-18); pg_cron.';

select cron.schedule('end-offer-in-support-answer', '* * 1,31 1,2 *', 'select public.end_offer_in_support_answer()');

-- After 1 February the job would wait a year, so a late release does it at once.
select public.end_offer_in_support_answer();
