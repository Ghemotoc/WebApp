-- COOK-0: three more Non-fiction genres for books people cook, make or fix things from (Robert,
-- 13 Dec 2026, logged in the master plan's Decision log; build brief "Build plan for February
-- 2027").
--
-- Why:
-- - Recipe and how-to books stay inside Non-fiction for now (Robert, 13 Dec 2026), so they need a
--   home among the genres from day one, before the recipe and how-to chapter layouts (COOK-1 to
--   COOK-QA, February 2027, behind the recipe_templates flag).
-- - Cookery is for books people cook from. "Food and drink" (food_writing) stays as it is: it
--   covers writing about food. A book may carry both.
-- - All three are all-ages genres at the end of the Non-fiction group (positions 628 to 630), so
--   the list grows from 170 to 173.
-- Who reads it: the genre picker (api/genres.ts), story_list_genres() and browse_stories(), and
-- set_my_story_genres(), which checks a story's genres against this table. Nothing else changes:
-- the table's policies and grants (S1-E3-01) already cover new rows.

insert into public.genres (position, group_key, slug, name_en, name_ro, minimum_rating) values
  (628, 'nonfiction', 'cookery', 'Cookery', 'Bucătărie', 'all_ages'),
  (629, 'nonfiction', 'crafts_and_making', 'Crafts and making', 'Meșteșuguri', 'all_ages'),
  (630, 'nonfiction', 'home_and_garden', 'Home and garden', 'Casă și grădină', 'all_ages')
on conflict (slug) do nothing;
