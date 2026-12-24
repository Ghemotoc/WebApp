/*
 * Migration: two ready answers name what is on the site, and four are added (story S1-E11-57).
 *
 * Why: the answer about a password named a button the log-in page doesn't have, and the one about
 * reports gave 112, which works in the EU only. Support had no answer for a parent's email that
 * didn't arrive, free Pro, deleting an account or a wrong date of birth, four common questions.
 * What it changes: rows of support_canned_replies, which staff edit in Support › Canned replies. An
 * answer staff already changed or wrote again keeps their words.
 * Words: the MEMBER CARE thread, 23 Dec 2026. "Deleted account" is the name the forum shows
 * (S1-E14-14); a wrong date of birth is corrected as S1-E2-28 built it.
 * To change on 1 Feb 2027: the sentence about 12 months in "Free Pro", when that offer is over.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: support staff,
 * who insert an answer into a ticket (src/features/staff).
 * Guarded by supabase/tests/database/612-ready-answers.test.sql.
 */

-- Step 1: the two corrections. updated_by_user_id is empty until staff save an answer, and only the
-- exact old words are replaced.
update public.support_canned_replies as replies
set body_en = replace(replies.body_en, changes.old_en, changes.new_en),
    body_ro = replace(replies.body_ro, changes.old_ro, changes.new_ro)
from (values
  ('Resetting a password',
   'press “Forgot your password?”', 'press “Forgot the password?”',
   'apasă „Ți-ai uitat parola?”', 'apasă „Ai uitat parola?”'),
  ('Reporting goes through Report',
   'If someone is in danger, call 112.',
   'If someone is in danger, call the local emergency number. In the EU it is 112.',
   'Dacă cineva este în pericol, sună la 112.',
   'Dacă cineva este în pericol, sună la numărul local de urgență. În UE este 112.')
) as changes (title, old_en, new_en, old_ro, new_ro)
where replies.title = changes.title and replies.updated_by_user_id is null;

-- Step 2: the four new answers, with fixed ids so running this twice adds nothing.
insert into public.support_canned_replies (id, title, body_ro, body_en) values
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e06', 'A parent’s email did not arrive',
   E'Bună, {{name}},\n\nRoagă părintele sau tutorele să caute întâi în folderul de spam. Dacă emailul nu e acolo, conectează-te, verifică adresa și apasă „Trimite emailul din nou”. Între timp poți citi. Dacă nu vine niciun răspuns în 14 zile, contul și datele lui se șterg.',
   E'Hi {{name}},\n\nAsk the parent or guardian to look in the spam folder first. If the email is not there, log in, check the address and press “Send the email again”. Reading works while you wait. If no answer comes within 14 days, the account and its data are deleted.'),
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e07', 'Free Pro',
   E'Bună, {{name}},\n\nCine intră printr-o invitație primește Pro gratuit 24 de luni. Oricine altcineva se alătură până la 31 ianuarie 2027 îl primește gratuit 12 luni. Pro se adaugă la crearea contului, deci nu ai de scris niciun cod. Deschide Setări și găsește Plan ca să vezi planul și data la care se termină.',
   E'Hi {{name}},\n\nPeople who join through an invitation get Pro free for 24 months. Everyone else who joins by 31 January 2027 gets it free for 12 months. Pro is added when the account is made, so there is no code to type. Open Settings and find Plan to see the plan and the date it ends.'),
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e08', 'Deleting an account',
   E'Bună, {{name}},\n\nDeschide Setări, găsește „Șterge contul” și urmează pașii. Contul se închide imediat și se șterge definitiv după 14 zile. Conectează-te înainte de termen ca să anulezi. Descarcă întâi datele și poveștile ca să păstrezi o copie. Postările din forum rămân sub „Cont șters”.',
   E'Hi {{name}},\n\nOpen Settings, find “Delete account” and follow the steps. The account closes right away and is deleted for good 14 days later. Log in before then to cancel. Download the data and stories first to keep a copy. Forum posts stay under “Deleted account”.'),
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e09', 'A wrong date of birth',
   E'Bună, {{name}},\n\nMembrii nu pot schimba singuri data nașterii. Scrie-ne data corectă în această cerere. O corectăm după ce ne convingem că data nouă e cea reală. Dacă avem nevoie de un document care o arată, îl cerem aici.',
   E'Hi {{name}},\n\nMembers can’t change the date of birth themselves. Tell us the right date in this request. We correct it once we’re satisfied the new date is right. If we need a document that shows it, we ask for it here.')
on conflict (id) do nothing;
