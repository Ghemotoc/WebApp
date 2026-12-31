-- Database tests for the Plans page at /c/plans and the offer banner for visitors (bundle PLANS-1,
-- boards A10b and A10c of the website new look; Robert, 12 Dec 2026).
-- What it proves:
-- - the banner's lines are seeded in English and Romanian, ending at 23:59 Romanian time on
--   31 January 2027, with the offer_banner flag beside them;
-- - /c/plans is published with its Plan cards and Plan table and passes the publish checks;
-- - offer_banner_now() gives a visitor the banner's live line (English for a language with none,
--   nothing once it ended), and the join prompt never shows a banner line, nor the banner a join
--   prompt line; the internal promotion_line_now() is not callable from outside;
-- - join_prompt_promotions_select_staff still lets only staff with the website area read the
--   lines, the banner's included;
-- - only staff with the website area save a banner line; a change keeps its placement; an
--   unknown placement is refused;
-- - the publish checks refuse broken Plan cards and Plan table lines, and languages that differ.
-- Personas: adult_writer (…01), admin (…09), support (…11). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(30);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or 'ok' when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return 'ok';
exception when others then
  return sqlstate;
end;
$$;
-- A line's placement, read past row-level security.
create function pg_temp.placement_of(line_id uuid) returns text language sql security definer as $$
  select placement from public.join_prompt_promotions where id = line_id;
$$;
-- A Plan table block with the rows given in each language and two plans in each.
create function pg_temp.table_block(english_rows text, romanian_rows text) returns jsonb
language sql as $$
  select jsonb_build_object('id', 't', 'kind', 'plan_table',
    'en', jsonb_build_object('heading', 'Plans', 'columns', E'Free | Open\nPro | Soon', 'rows', english_rows),
    'ro', jsonb_build_object('heading', 'Planuri', 'columns', E'Gratuit | Deschis\nPro | Curând', 'rows', romanian_rows));
$$;
-- A Plan cards block with the cards given in each language.
create function pg_temp.cards_block(english_plans text, romanian_plans text) returns jsonb
language sql as $$
  select jsonb_build_object('id', 'c', 'kind', 'plan_cards',
    'en', jsonb_build_object('heading', 'Plans', 'plans', english_plans),
    'ro', jsonb_build_object('heading', 'Planuri', 'plans', romanian_plans));
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. What the migration seeds ---------- */

select is(
  (select ends_at from public.join_prompt_promotions
   where placement = 'offer_banner' and language_code = 'en'),
  timestamp '2027-01-31 23:59:00' at time zone 'Europe/Bucharest',
  'the offer banner ends at 23:59 Romanian time on 31 January 2027');
select is(
  (select words from public.join_prompt_promotions
   where placement = 'offer_banner' and language_code = 'ro'),
  'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni de la deschiderea planurilor.',
  'and has its Romanian line');
select is(
  (select words from public.join_prompt_promotions
   where placement = 'offer_banner' and language_code = 'en'),
  'Join by 31 January 2027: Pro free for 12 months once plans open.',
  'both lines say that the 12 months start when plans open (S1-E2-33; Robert, 28 Dec 2026)');
select ok(exists (select 1 from public.feature_flags where key = 'offer_banner'),
  'the offer_banner flag exists, so staff can switch the banner off');

select pg_temp.sign_out();
select is(public.landing_page('plans') #>> '{content,blocks,1,kind}', 'plan_cards',
  'a visitor reads /c/plans, with the plan cards after the hero');
select is(public.landing_page('plans') #>> '{content,blocks,2,kind}', 'plan_table',
  'and the plans side by side after them');
reset role;
select is(public.landing_page_problems('information', public.landing_page('plans') -> 'content'),
  '{}'::text[], 'the seeded page passes every publish check');

/* ---------- 2. What a visitor reads ---------- */

-- From here the test writes its own lines, so it passes after the seeded ones end too.
delete from public.join_prompt_promotions;
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at) values
  ('join_prompt', 'en', 'Prompt line.', now() - interval '1 day', null),
  ('offer_banner', 'en', 'Banner line.', now() - interval '1 day', now() + interval '1 day'),
  ('offer_banner', 'ro', 'Linie încheiată.', now() - interval '2 days', now() - interval '1 day');

select pg_temp.sign_out();
select is(public.offer_banner_now('en'), 'Banner line.',
  'a visitor reads the banner line live now in English');
select is(public.offer_banner_now('sv'), 'Banner line.',
  'a language with no banner line of its own reads the English one');
select is(public.offer_banner_now('ro'), null,
  'a language whose banner line ended shows no banner: it hides itself after its end date');
select is(public.join_prompt_now('en') ->> 'promotion', 'Prompt line.',
  'the join prompt reads only its own line, never the banner''s');
select is(pg_temp.refusal($$ select public.promotion_line_now('offer_banner', 'en') $$), '42501',
  'the internal line lookup is not callable by a visitor');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.offer_banner_now('en'), 'Banner line.',
  'a member may read it too (it holds nothing private); the page shows it to visitors only');

/* ---------- 3. join_prompt_promotions_select_staff, banner lines included ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is((select count(*)::integer from public.join_prompt_promotions where placement = 'offer_banner'), 2,
  'allowed: join_prompt_promotions_select_staff: staff with the website area read the banner lines, ended ones included');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.join_prompt_promotions where placement = 'offer_banner'), 0,
  'denied: join_prompt_promotions_select_staff: a member reads no banner line from the table');

/* ---------- 4. Staff › Website › Offer banner ---------- */

select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'en', 'Mine.', null, now(), null, 'offer_banner') $$), '42501', 'a member can''t save a banner line');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'en', 'Mine.', null, now(), null, 'offer_banner') $$), '42501',
  'nor can a support worker, who has no website area');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(
  (select count(*)::integer from jsonb_array_elements(public.admin_join_prompt_promotions()) as line
   where line ->> 'placement' = 'offer_banner'),
  2, 'staff see which lines are the banner''s');

create temporary table saved_banner as
select public.admin_save_join_prompt_promotion(
  'ro', 'Înscrie-te azi.', null, now() - interval '1 hour', now() + interval '1 week', 'offer_banner') as id;
grant select on saved_banner to authenticated;
select is(public.offer_banner_now('ro'), 'Înscrie-te azi.', 'a saved banner line shows at once');
select is(public.join_prompt_now('ro') ->> 'promotion', 'Prompt line.',
  'and never inside the join prompt');

select public.admin_save_join_prompt_promotion(
  'ro', 'Înscrie-te mâine.', (select id from saved_banner), now() - interval '1 hour');
select is(pg_temp.placement_of((select id from saved_banner)), 'offer_banner',
  'a change made without a placement keeps the line on the banner');
select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'en', 'Words.', null, now(), null, 'pop_up') $$), '23514', 'an unknown placement is refused');

/* ---------- 5. The publish checks of the plan blocks ---------- */

reset role;
select is(public.landing_plan_card_count(E'## Free | Open\nRead\n## Pro\nMore'), 2,
  'two cards, each with a line, count as two');
select is(public.landing_plan_card_count(E'## Free\n## Pro\nMore'), -1,
  'a card with no line under it is broken');
select is(public.landing_plan_problems(pg_temp.cards_block(E'## Free\nRead', E'## Gratuit\nCitești'), 'blocks.1'),
  array['blocks.1.ro.plans:bad_format', 'blocks.1.en.plans:bad_format'],
  'one card is too few, in each language');
select is(public.landing_plan_problems(pg_temp.cards_block(
    E'## Free\nRead\n## Pro\nMore\n## Premium\nAll', E'## Gratuit\nCitești\n## Pro\nMai mult'), 'blocks.1'),
  array['blocks.1:plans_unequal'], 'both languages need the same number of cards');
select is(public.landing_plan_problems(pg_temp.table_block(
    E'# Reading\nRead aloud | Listen | ✓ | ✓', E'# Citit\nCitire | Asculți | ✓ | ✓'), 'blocks.2'),
  '{}'::text[], 'a group and a feature with one value per plan pass');
select is(public.landing_plan_problems(pg_temp.table_block(
    E'# Reading\nRead aloud | Listen | ✓', E'# Citit\nCitire | Asculți | ✓ | ✓'), 'blocks.2'),
  array['blocks.2.en.rows:bad_format', 'blocks.2:rows_unequal'],
  'a feature missing a value is refused, and the languages then differ');
select is(public.landing_plan_problems(pg_temp.table_block(
    E'Read aloud | Listen | ✓ | ✓ | A tip', E'# Citit\nCitire | Asculți | ✓ | ✓'), 'blocks.2'),
  array['blocks.2:rows_unequal'], 'the rows must be in the same groups in both languages');
select ok('blocks.2.en.rows:bad_format' = any(public.landing_page_problems('information',
    jsonb_set(public.landing_page('plans') -> 'content', '{blocks,2,en,rows}', to_jsonb('# Reading only'::text)))),
  'Publish refuses a Plans page whose table has no feature');

select * from finish();
rollback;
