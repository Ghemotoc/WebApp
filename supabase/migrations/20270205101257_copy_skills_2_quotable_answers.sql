-- COPY-SKILLS-2: the answers on the public pages rewritten as short passages a search engine or an
-- AI assistant can quote on their own (Robert, 18 Dec 2026, 21:30 UTC, card "Which website skills
-- pass changes should I build?": "All seven"; item 5 of the WEB skills pass plan). Skills used:
-- search-and-content-lead (Gotch, 2026: answer first, self-contained passages), copywriter (Bly,
-- 2020: proof next to each claim), plain-cause-and-effect (one idea a sentence).
--
-- What it changes, and why:
-- 1. The "Before you start" questions on /c/write, /c/read, /c/together, /c/teachers and /c/plans:
--    each answer starts with the answer, names {{productName}}, the writer or the member instead of
--    "it" or "we", and links the page that backs a legal claim (Terms of use, Privacy notice, Plans).
--    No count is invented. The questions themselves stay.
-- 2. /c/plans keeps its second version from 1 Feb 2027 (without the offer sentence) in step.
-- 3. /c/write, first card: "Under one pen name. Drafts stay private." (DESIGN canvas, 18 Dec 2026).
-- 4. Five FAQ answers the legal update of today left alone (who owns a story, AI training, class
--    spaces, reading without an account, Pro and Premium) get the same treatment. Pro and Premium no
--    longer promise offline chapters, which come only with the apps (as /c/plans says).
--    The five answers Robert approved on today's legal card stay word for word.
-- Who runs it: Supabase's GitHub integration when main changes. What it calls: the same checks as
-- Publish in the editor (landing_page_problems()). Who reads the result: the landing pages, the
-- home page questions and Help.

/*
 * pg_temp.lay_out_page: publishes, from today, a new version of one landing page made from its
 * live version with a few changes, so staff edits since LANDING-FIX-1a stay. A temporary
 * function, gone when the migration's session ends.
 * Inputs: the page's address after /c/ and the changes, in order, each one of:
 *   {"after": "<block id>", "block": {…}}    adds the block after that one (before the last
 *                                            block when staff removed it)
 *   {"replace": "<block id>", "block": {…}}  puts the block in that one's place (before the last
 *                                            block when staff removed it)
 *   {"drop": "<block id>"}                   removes the block, if it is still there
 *   {"merge": "<block id>", "fields": {…}}   lays the fields over the block ("kind", or the words
 *                                            of "en" and "ro"), if it is still there
 * It does nothing when the page doesn't exist or has no live version. A block the page already
 * holds word for word is not added again, and no version is added when one with exactly this
 * content already starts today, so running it twice adds nothing.
 * Errors: raises check_violation when the new content would not pass Publish in the editor.
 */
create function pg_temp.lay_out_page(page_slug text, changes jsonb)
returns void
language plpgsql
as $$
declare
  found_page_id uuid;
  page_content jsonb;
  blocks jsonb;
  change jsonb;
  target_id text;
  place integer;
  content_problems text[];
begin
  -- Step 1: the page and its live version; nothing to do without them.
  select pages.id, live.content into found_page_id, page_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = page_slug and live.id is not null;
  if found_page_id is null then
    return;
  end if;
  blocks := page_content -> 'blocks';
  -- Step 2: each change in order, finding its block by id (positions start at 0).
  for change in select value from jsonb_array_elements(changes) loop
    -- A block the page already holds, word for word, is not added again (a second run).
    if change ? 'block' and blocks @> jsonb_build_array(change -> 'block') then
      continue;
    end if;
    target_id := coalesce(change ->> 'after', change ->> 'replace', change ->> 'drop', change ->> 'merge');
    select (each_block.place - 1)::integer into place
    from jsonb_array_elements(blocks) with ordinality as each_block (value, place)
    where each_block.value ->> 'id' = target_id;
    if change ? 'after' or change ? 'replace' then
      -- A block staff removed: the new one goes before the page's last block (its call to action).
      if place is null then
        blocks := jsonb_insert(blocks, array[(jsonb_array_length(blocks) - 1)::text], change -> 'block');
      elsif change ? 'after' then
        blocks := jsonb_insert(blocks, array[place::text], change -> 'block', true);
      else
        blocks := jsonb_set(blocks, array[place::text], change -> 'block');
      end if;
    elsif place is not null and change ? 'drop' then
      blocks := blocks - place;
    elsif place is not null and change ? 'merge' then
      blocks := jsonb_set(blocks, array[place::text],
        (blocks -> place) || ((change -> 'fields') - 'en' - 'ro')
        || jsonb_build_object(
             'en', coalesce(blocks -> place -> 'en', '{}'::jsonb) || coalesce(change #> '{fields,en}', '{}'::jsonb),
             'ro', coalesce(blocks -> place -> 'ro', '{}'::jsonb) || coalesce(change #> '{fields,ro}', '{}'::jsonb)));
    end if;
  end loop;
  page_content := jsonb_set(page_content, '{blocks}', blocks);
  -- Step 3: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 4: one published version from today, unless it is already there.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  select found_page_id, page_content, 'published', public.romania_today(), clock_timestamp()
  where not exists (
    select 1 from public.landing_page_versions as versions
    where versions.page_id = found_page_id and versions.show_from = public.romania_today()
      and versions.content = page_content);
end;
$$;

-- Step 1: the questions on each landing page, and the first /c/write card.
select pg_temp.lay_out_page('write', $json$[
 {
  "merge": "write-questions",
  "fields": {
   "en": {
    "items": [
     {
      "question": "Is writing free?",
      "answer": "Yes, writing on {{productName}} is free. Until plans start, every member also gets Premium free. [See plans](/c/plans)"
     },
     {
      "question": "Who owns the story?",
      "answer": "The writer owns the story. {{productName}} may only show it, and only until the writer deletes it. [Terms of use](/legal/terms)"
     },
     {
      "question": "Who can read it?",
      "answer": "Any reader old enough for the story’s rating can read it. Adult stories never reach readers under 18."
     }
    ]
   },
   "ro": {
    "items": [
     {
      "question": "Scrisul e gratuit?",
      "answer": "Da, scrisul pe {{productName}} e gratuit. Până pornesc planurile, fiecare membru are și Premium gratuit. [Vezi planurile](/c/plans)"
     },
     {
      "question": "Al cui e povestea?",
      "answer": "Povestea îi aparține scriitorului. {{productName}} doar o arată, și doar până când scriitorul o șterge. [Termenii de utilizare](/legal/terms)"
     },
     {
      "question": "Cine o poate citi?",
      "answer": "O poate citi orice cititor care are vârsta potrivită pentru clasificarea poveștii. Poveștile pentru adulți nu ajung niciodată la cititori sub 18 ani."
     }
    ]
   }
  }
 },
 {
  "merge": "write-cards",
  "fields": {
   "en": {
    "entries": [
     {
      "title": "Every story on one profile.",
      "body": "Under one pen name. Drafts stay private."
     },
     {
      "title": "Readers who come back.",
      "body": "Followers get each new chapter."
     },
     {
      "title": "Nothing gets lost.",
      "body": "Saves as you type, on every device."
     },
     {
      "title": "Every right stays with the writer.",
      "body": "No selling. No AI training."
     }
    ]
   },
   "ro": {
    "entries": [
     {
      "title": "Toate poveștile pe un singur profil.",
      "body": "Sub un singur pseudonim. Ciornele rămân private."
     },
     {
      "title": "Cititori care revin.",
      "body": "Cei care te urmăresc primesc fiecare capitol nou."
     },
     {
      "title": "Nu se pierde nimic.",
      "body": "Se salvează pe măsură ce scrii, pe orice dispozitiv."
     },
     {
      "title": "Toate drepturile rămân la scriitor.",
      "body": "Nu vindem. Nu antrenăm AI."
     }
    ]
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('read', $json$[
 {
  "merge": "read-questions",
  "fields": {
   "en": {
    "items": [
     {
      "question": "Is reading free?",
      "answer": "Yes. Every story and every classic on {{productName}} is free to read."
     },
     {
      "question": "Are there ads?",
      "answer": "No, {{productName}} shows no ads now. If ads come back, they will never be personalised and never appear in a story."
     },
     {
      "question": "Is it safe for younger readers?",
      "answer": "Yes. A story rated above a reader’s age never shows to that reader. Any reader can report a chapter, and a person reads every report."
     }
    ]
   },
   "ro": {
    "items": [
     {
      "question": "Cititul e gratuit?",
      "answer": "Da. Orice poveste și orice clasic de pe {{productName}} se citește gratuit."
     },
     {
      "question": "Sunt reclame?",
      "answer": "Nu, {{productName}} nu are reclame acum. Dacă revin, nu vor fi niciodată personalizate și nu vor apărea niciodată într-o poveste."
     },
     {
      "question": "E sigur pentru cititorii mai tineri?",
      "answer": "Da. O poveste clasificată peste vârsta cititorului nu i se arată niciodată. Orice cititor poate raporta un capitol, iar un om citește fiecare raportare."
     }
    ]
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('together', $json$[
 {
  "merge": "together-questions",
  "fields": {
   "en": {
    "items": [
     {
      "question": "Who can message me?",
      "answer": "You choose who can message you: everyone, people you follow or nobody. Adults can never message under-16s."
     },
     {
      "question": "Who moderates?",
      "answer": "The {{productName}} team moderates, together with each space’s own moderators. A person reads every report, and no machine filters what people write."
     },
     {
      "question": "Is it free?",
      "answer": "Yes. Comments, forums, spaces and messages on {{productName}} are free."
     }
    ]
   },
   "ro": {
    "items": [
     {
      "question": "Cine îmi poate scrie?",
      "answer": "Tu alegi cine îți poate scrie: oricine, cei pe care îi urmărești sau nimeni. Adulții nu le pot scrie niciodată celor sub 16 ani."
     },
     {
      "question": "Cine moderează?",
      "answer": "Echipa {{productName}} moderează, împreună cu moderatorii fiecărui spațiu. Un om citește fiecare raportare și niciun program nu filtrează ce scriu oamenii."
     },
     {
      "question": "E gratuit?",
      "answer": "Da. Comentariile, forumurile, spațiile și mesajele de pe {{productName}} sunt gratuite."
     }
    ]
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('teachers', $json$[
 {
  "merge": "teachers-questions",
  "fields": {
   "en": {
    "items": [
     {
      "question": "Is it free for state schools?",
      "answer": "No. Every school, state or private, pays for a class space licence. The licence keeps ads out of class and pupils’ data unsold."
     },
     {
      "question": "What does it cost?",
      "answer": "The price depends on the school. Write to the {{productName}} team for a quote."
     },
     {
      "question": "Where is pupils’ data kept?",
      "answer": "Pupils’ data stays in the EU, on servers in Ireland, under a data processing agreement. [Privacy notice](/legal/privacy)"
     }
    ]
   },
   "ro": {
    "items": [
     {
      "question": "E gratuit pentru școlile de stat?",
      "answer": "Nu. Fiecare școală, de stat sau privată, plătește o licență pentru spațiul de clasă. Licența ține reclamele departe de clasă, iar datele elevilor nu se vând."
     },
     {
      "question": "Cât costă?",
      "answer": "Prețul depinde de școală. Scrie echipei {{productName}} pentru o ofertă."
     },
     {
      "question": "Unde sunt păstrate datele elevilor?",
      "answer": "Datele elevilor rămân în UE, pe servere din Irlanda, cu un acord de prelucrare a datelor. [Nota de confidențialitate](/legal/privacy)"
     }
    ]
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('plans', $json$[
 {
  "merge": "plans-questions",
  "fields": {
   "en": {
    "items": [
     {
      "question": "How much will Pro and Premium cost?",
      "answer": "Prices aren’t set yet, and nobody pays now. {{productName}} publishes the prices before any plan starts."
     },
     {
      "question": "What happens when the tryout ends?",
      "answer": "Each member stays on Free or picks a plan. Members who join by 31 January 2027 get Pro free for 12 months, or 24 with an invite link."
     },
     {
      "question": "Do pupils pay?",
      "answer": "No. Pupils of a school with a class space get Premium free."
     }
    ]
   },
   "ro": {
    "items": [
     {
      "question": "Cât vor costa Pro și Premium?",
      "answer": "Prețurile nu sunt stabilite încă și nimeni nu plătește acum. {{productName}} publică prețurile înainte să pornească vreun plan."
     },
     {
      "question": "Ce se întâmplă când se termină perioada de probă?",
      "answer": "Fiecare membru rămâne pe Gratuit sau alege un plan. Cine se înscrie până pe 31 ianuarie 2027 are Pro gratuit 12 luni, sau 24 cu un link de invitație."
     },
     {
      "question": "Elevii plătesc?",
      "answer": "Nu. Elevii unei școli cu spațiu de clasă primesc Premium gratuit."
     }
    ]
   }
  }
 }
]$json$::jsonb);

drop function pg_temp.lay_out_page(text, jsonb);

-- Step 2: /c/plans from 1 Feb 2027 (not live yet, so changed where it stands): the same questions,
-- without the offer sentence.
update public.landing_page_versions as versions
set content = jsonb_set(versions.content, '{blocks}', (
    select jsonb_agg(case when block ->> 'id' = 'plans-questions'
      then block || jsonb_build_object(
        'en', (block -> 'en') || jsonb_build_object('items', $json$[{"question": "How much will Pro and Premium cost?", "answer": "Prices aren’t set yet, and nobody pays now. {{productName}} publishes the prices before any plan starts."}, {"question": "What happens when the tryout ends?", "answer": "Each member stays on Free or picks a plan."}, {"question": "Do pupils pay?", "answer": "No. Pupils of a school with a class space get Premium free."}]$json$::jsonb),
        'ro', (block -> 'ro') || jsonb_build_object('items', $json$[{"question": "Cât vor costa Pro și Premium?", "answer": "Prețurile nu sunt stabilite încă și nimeni nu plătește acum. {{productName}} publică prețurile înainte să pornească vreun plan."}, {"question": "Ce se întâmplă când se termină perioada de probă?", "answer": "Fiecare membru rămâne pe Gratuit sau alege un plan."}, {"question": "Elevii plătesc?", "answer": "Nu. Elevii unei școli cu spațiu de clasă primesc Premium gratuit."}]$json$::jsonb))
      else block end order by place)
    from jsonb_array_elements(versions.content -> 'blocks') with ordinality as each_block (block, place)))
from public.landing_pages as pages
where pages.id = versions.page_id
  and pages.slug = 'plans'
  and versions.status = 'published'
  and versions.show_from = date '2027-02-01';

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

-- Step 3: five FAQ answers, in English and Romanian.
select pg_temp.publish_answer(answers.entry_key, answers.language_code, answers.answer)
from (values
  ('who-owns-my-story', 'en', $t$The writer owns the story. Publishing on {{productName}} only gives {{productName}} permission to show it, and that permission ends when the writer deletes it. The writer can publish the same story anywhere else too. [Terms of use](/legal/terms)$t$),
  ('who-owns-my-story', 'ro', $t$Povestea îi aparține scriitorului. Publicarea pe {{productName}} îi dă lui {{productName}} doar permisiunea s-o arate, iar permisiunea se încheie când scriitorul o șterge. Scriitorul poate publica aceeași poveste și oriunde altundeva. [Termenii de utilizare](/legal/terms)$t$),
  ('ai-training', 'en', $t$No. {{productName}} never uses stories to train AI and never sells them. The site also tells AI crawlers not to collect story chapters, as the Terms of use say. [Terms of use](/legal/terms)$t$),
  ('ai-training', 'ro', $t$Nu. {{productName}} nu folosește niciodată poveștile ca să antreneze AI și nu le vinde. Site-ul le spune și roboților de AI să nu colecteze capitolele, cum spun Termenii de utilizare. [Termenii de utilizare](/legal/terms)$t$),
  ('class-space', 'en', $t$A class space is a private space for one school class. Pupils join with a code from the teacher, and nobody outside the class can see it. Class spaces never show ads.$t$),
  ('class-space', 'ro', $t$Un spațiu de clasă e un spațiu privat pentru o singură clasă. Elevii intră cu un cod de la profesor, iar nimeni din afara clasei nu-l poate vedea. Spațiile de clasă nu au niciodată reclame.$t$),
  ('read-without-account', 'en', $t$Yes. Any public chapter on {{productName}} opens without an account. A free account adds comments, follows and a library.$t$),
  ('read-without-account', 'ro', $t$Da. Orice capitol public de pe {{productName}} se deschide fără cont. Un cont gratuit adaugă comentarii, urmăriri și o bibliotecă.$t$),
  ('pro-and-premium', 'en', E'Pro adds more reading lists, a longer version history and fuller story stats. Premium has no ads and no limits. Offline reading comes with the apps. Until plans start, every member gets every Premium feature free.\n\n[See plans](/c/plans)'),
  ('pro-and-premium', 'ro', E'Pro adaugă mai multe liste de lectură, un istoric al versiunilor mai lung și statistici mai complete. Premium nu are reclame și nici limite. Cititul offline vine odată cu aplicațiile. Până pornesc planurile, fiecare membru are gratuit toate funcțiile Premium.\n\n[Vezi planurile](/c/plans)')
) as answers (entry_key, language_code, answer);

drop function pg_temp.publish_answer(text, text, text);
