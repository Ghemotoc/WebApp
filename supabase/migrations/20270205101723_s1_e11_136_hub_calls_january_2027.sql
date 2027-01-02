/*
 * Migration: seven calls for submissions on the Writers' hub (story S1-E11-136; NEWS thread Clara,
 * 2 Jan 2027). Each was read on the organiser's own page (NEWS "Opportunities" list).
 *
 * Why a migration: nobody has to type them in on the staff page. Staff change or delete them at
 * /staff/hub like any other call (GAPS-12d). A call leaves the hub by itself after its last day.
 * Why is_paid is true on four: the organiser pays money for the work, so the hub shows those calls
 * only to members of 18 and over (Laura, LEGAL, 1 Jan 2027, for The Masters Review and Kept; Jim
 * Baen pays its winner by the word; Writers of the Future pays cash prizes and asks for an address
 * and a phone number with no word about a parent: Nora, SAFETY, 2 Jan 2027).
 * Who runs it: Supabase's GitHub integration when main changes. Running it again adds nothing.
 */
insert into public.submission_calls
  (title_ro, title_en, details_ro, details_en, link_url, closes_on, is_paid)
select *
from (values
  ('Programul pentru prozatori Oxbelly 2027',
   'Oxbelly Fiction Writers Program 2027',
   'O tabără de scriere în Grecia, 1–9 iulie, cu cheltuielile acoperite. Pentru prozatori de peste 18 ani, din orice țară, cu un fragment nepublicat în engleză. Înscrierea e gratuită.',
   'A writing retreat in Greece, July 1–9, costs covered. For fiction writers of 18 and over, from any country, with an unpublished sample in English. Free to apply.',
   'https://www.oxbelly.com/fiction-writers-program',
   date '2027-01-12', false),
  ('Premiul Aurora pentru scriitori 2027',
   'Aurora Prize for Writing 2027',
   'Proză scurtă și poezie în engleză, din orice țară, de la 18 ani. 500 £ pentru câștigătorul fiecărei categorii. Taxă: 9 £ prima înscriere, 7 £ fiecare în plus. Fără texte scrise de AI.',
   'Short fiction and poetry in English, from any country, ages 18 and over. £500 for each category winner. Fee: £9 for the first entry, £7 for each extra one. No AI writing.',
   'https://writingeastmidlands.co.uk/for-writers/aurora-prize-for-writing/',
   date '2027-01-13', false),
  ('Concursul anual Story Unlikely',
   'Story Unlikely annual contest',
   'O povestire în engleză de maximum 5.000 de cuvinte. Gratuit, de la 18 ani. Premii: 2.500, 1.000 și 500 $. Atenție: nu o poți retrage sau trimite în altă parte până pe 31 mai. Fără AI.',
   'A story in English, up to 5,000 words. Free, ages 18 and over. Prizes: $2,500, $1,000 and $500. Note: you cannot withdraw it or send it elsewhere until May 31. No AI.',
   'https://www.storyunlikely.com/#contest',
   date '2027-01-14', false),
  ('Premiul Jim Baen pentru povestire 2027',
   'Jim Baen Memorial Short Story Award 2027',
   'O povestire în engleză de maximum 8.000 de cuvinte despre oameni în spațiu în viitorul apropiat. Gratuit. Câștigătorul e publicat și plătit cu 0,08 $ pe cuvânt. Fără AI.',
   'A story in English, up to 8,000 words, about people in space in the near future. Free. The winner is published and paid $0.08 a word. No AI.',
   'https://www.baen.com/contest-jbmssa',
   date '2027-01-31', true),
  ('Premiul de iarnă The Masters Review pentru scriitori noi',
   'The Masters Review Winter Short Story Award for New Writers',
   'Povestiri în engleză de la scriitori noi. Premiu: 3.000 $. Taxă: 20 $. Păstrezi drepturile; revista are prima publicare, exclusiv, trei luni. Fără ajutor de la AI, nici la traducere.',
   'Stories in English by new writers. Top prize $3,000. Fee: $20. You keep the copyright; the journal gets first publication, exclusive for three months. No AI help, translation included.',
   'https://mastersreview.com/winter-short-story-award-for-new-writers/',
   date '2027-01-31', true),
  ('Antologia de horror literar „Kept”',
   'Kept: a literary horror anthology',
   'Horror literar pe tema „Kept”, în engleză, 2.000–6.000 de cuvinte, doar texte noi. Gratuit. Plătește între 100 și 500 $. Citește contractul înainte să semnezi.',
   'Literary horror on the theme “Kept”, in English, 2,000 to 6,000 words, new work only. Free. Pays $100 to $500. Read the contract before you sign.',
   'https://edgeandbusby.com/kept',
   date '2027-03-01', true),
  ('Writers of the Future, trimestrul 1 din 2027',
   'Writers of the Future, 2027 first quarter',
   'Science fiction și fantasy în engleză, până la 17.000 de cuvinte, de la scriitori la început. Gratuit. Premii: 1.000, 750 și 500 $. Păstrezi drepturile. Fără AI.',
   'Science fiction and fantasy in English, up to 17,000 words, by new writers. Free. Prizes: $1,000, $750 and $500. You keep the rights. No AI.',
   'https://writersofthefuture.com/contest-rules-writers/',
   date '2027-03-31', true)
) as new_calls (title_ro, title_en, details_ro, details_en, link_url, closes_on, is_paid)
-- The organiser's address tells a call that is already on the list.
where not exists (
  select 1 from public.submission_calls where submission_calls.link_url = new_calls.link_url
);
