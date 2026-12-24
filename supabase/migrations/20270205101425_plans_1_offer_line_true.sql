/*
 * Migration: the offer banner says what the site does (PLANS-1, correction; LEGAL, 23 Dec 2026).
 *
 * Why: the line said "Pro free for 12 months once plans open". grant_sign_up_pro() counts the
 * 12 months from the day a member joins, so the line promised something else. An offer must be
 * described as it is (Directive 2005/29/EC, art. 6).
 * What it changes: the words of the offer_banner lines in join_prompt_promotions, English and
 * Romanian. The home page shows the same line above its Join free button, so it changes too.
 * Tables, functions and policies stay as they are.
 * Who reads it: offer_banner_now(), for visitors. Test: 522-plans-page-offer-banner.test.sql.
 */

-- Step 1: replace the words, only where the line is still the one we wrote. A line staff wrote
-- themselves stays, and a second run changes nothing.
update public.join_prompt_promotions as promotions
set words = corrected.new_words
from (values
  ('en', 'Join by 31 January 2027: Pro free for 12 months once plans open.',
         'Join by 31 January 2027: Pro free for 12 months.'),
  ('ro', 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni, după ce pornesc planurile.',
         'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni.')
) as corrected (language_code, old_words, new_words)
where promotions.placement = 'offer_banner'
  and promotions.language_code = corrected.language_code
  and promotions.words = corrected.old_words;
