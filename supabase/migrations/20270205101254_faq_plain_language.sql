-- LEGAL-PLAIN-1 (FAQ part): five questions answered in plain, full sentences that match the
-- published Terms 1.6, Privacy notice 1.5 and Community guidelines 1.3 (Robert, 18 Dec 2026,
-- 20:57 UTC, card "Approve legal wording fixes: Terms 1.6, Privacy 1.5, Guidelines 1.3 and 5 FAQ
-- answers").
--
-- What it changes, and why:
-- The halved answers of LANDING-FIX-1a (20270205101129) used colons and fragments ("A full date
-- of birth at joining."), which a reader has to piece together. Each answer now says who does
-- what in a full sentence (plain-cause-and-effect: one idea a sentence, no colon as a connector)
-- and says only what the legal pages say (DoD, Privacy: the website never promises more than the
-- published legal pages; FAQ-LEGAL-1). No answer names a fixed joining age (Robert, 10 Dec 2026).
-- The questions, their order and their legal marks stay as they are.
--
-- Who runs it: Supabase's GitHub integration when main changes. What it calls:
-- public.cms_live_versions('question') to find each live answer. Who reads the result: the FAQ
-- on the home page and Help, through the published CMS views.
-- "Is it free?" from 1 Feb 2027 (the version without the offer) is left as it is.

/*
 * pg_temp.publish_answer: publishes, from today, a new version of one live question with a new
 * answer; the question, its place and its legal mark stay. A temporary function.
 * Inputs: the entry key, the language and the new answer. Nothing happens when the question isn't
 * live or already has this answer, so running it twice adds nothing.
 */
create function pg_temp.publish_answer(wanted_key text, wanted_language text, new_answer text)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select live.content_kind, live.entry_key, live.market_code, live.language_code,
    jsonb_set(live.content, array['answer'], to_jsonb(new_answer)),
    'published', public.romania_today(), clock_timestamp()
  from public.cms_live_versions('question') as live
  where live.entry_key = wanted_key
    and live.language_code = wanted_language
    and live.content ->> 'answer' is distinct from new_answer;
$$;

-- Step 1: publish the five answers in English and Romanian.
select pg_temp.publish_answer(answers.entry_key, answers.language_code, answers.answer)
from (values
  ('is-it-free', 'en', $t$Yes. Reading, writing and comments stay free. Join by 31 January 2027 and Pro is free for 12 months, or 24 with an invite link.$t$),
  ('is-it-free', 'ro', $t$Da. Cititul, scrisul și comentariile rămân gratuite. Te înscrii până pe 31 ianuarie 2027 și ai Pro gratuit 12 luni, sau 24 cu un link de invitație.$t$),
  ('who-can-join', 'en', $t$Anyone old enough in their country can join, and the age differs by country. Below it, a parent or guardian agrees first. The UK, Australia and Brazil add an age check.$t$),
  ('who-can-join', 'ro', $t$Se poate înscrie oricine are vârsta potrivită în țara sa, iar vârsta diferă de la o țară la alta. Sub ea, un părinte sau tutore își dă acordul întâi. Regatul Unit, Australia și Brazilia adaugă o verificare a vârstei.$t$),
  ('age-check', 'en', $t$You give your full date of birth when you join. A false date closes the account. The UK, Australia and Brazil add an age check.$t$),
  ('age-check', 'ro', $t$Îți dai data completă a nașterii când te înscrii. O dată falsă închide contul. Regatul Unit, Australia și Brazilia adaugă o verificare a vârstei.$t$),
  ('keeping-safe', 'en', $t$A person reads every report and explains the decision. Ratings hide stories above a reader’s age. Adults can never message under-16s.$t$),
  ('keeping-safe', 'ro', $t$Un om citește fiecare raportare și explică decizia. Clasificările ascund poveștile peste vârsta cititorului. Adulții nu le pot scrie niciodată celor sub 16 ani.$t$),
  ('how-do-ads-work', 'en', $t$There are no ads now. If they come back, they will never be personalised and never appear in a story or a class.$t$),
  ('how-do-ads-work', 'ro', $t$Acum nu sunt reclame. Dacă revin, nu vor fi niciodată personalizate și nu vor apărea niciodată într-o poveste sau la clasă.$t$)
) as answers (entry_key, language_code, answer);

-- Step 2: remove the temporary function.
drop function pg_temp.publish_answer(text, text, text);
