-- LANDING-FIX-1a: the landing pages' copy halved, no eyebrows, a real classics count and the
-- 31 January offer line above the last Join free (Robert, 14 Dec 2026, 09:15 UTC: "i approve the
-- new landing pages"; doc "Landing pages: proposed changes", tab "Copy halved: every sentence";
-- website canvas V109, boards A02, A10b and A10d to A10g).
--
-- What it changes, and why:
-- 1. landing_classics_count(): how many classics a visitor can open, so copy says "4,475
--    classics" instead of "thousands" ({{classicsCount}}, filled by lib/classicsCount.ts). The
--    classics table itself stays staff-only; this returns one number and nothing else.
-- 2. cms_home_page_problems(): the home page's small line above the title becomes optional.
--    Robert, 14 Dec 2026, 09:17 UTC: "I don't like eyebrow unless they add something valuable,
--    so I'd rather not have them anywhere." Every other check stays word for word (NEWLOOK-3b).
-- 3. New published versions of /c/write, /c/read, /c/together, /c/teachers and /c/plans from
--    today: every sentence about half as long, benefit first; no kickers; no invented activity
--    ("12 readers left a note", "38 replies"); the sign-up line names only the live ways in
--    (Google, Microsoft, Discord, email; Apple is off); hero titles end in a full stop and the
--    raspberry line is its own sentence; Together asks "Who can message me?" first; Classes
--    shows a term in four weeks and the facts a head teacher asks first; Plans drops the Read
--    aloud row (no read-aloud in the reader yet) and says offline comes "once the apps are out".
--    The call to action on Write and Together carries "offer_line": the live offer banner line
--    (until 31 Jan 2027) shows above Join free for visitors and hides itself after its end date.
--    Plans gets a second version from 1 Feb 2027 without the offer sentence in its intro.
--    Layouts stay as they are: each page's own hero and signature section is LANDING-FIX-1b.
-- 4. The home page in English and Romanian (a seeded version is changed in place, as HEADLINE-1
--    did): no line above the title, the facts line "Notes on any line · No AI training on
--    stories · Free to join" (Robert canvas comment, 14 Dec 2026, 09:06 UTC), the halved tab
--    texts (the Write tab keeps the full sentence with "today": Robert, 14 Dec 2026, 09:19 UTC),
--    steps and "What you get, free".
-- 5. New versions of eight questions, halved. "Who can join?" and "How do you check age?" now say
--    the UK, Australia and Brazil "add an age check": since DIDIT-LIVE (#858) sign-up there is
--    open, so "opens once the age check is ready" no longer holds. "Is it free?" keeps its
--    1 February 2027 version without the offer line, halved too.
-- Every new version is checked with the same rules as Publish in the editor, and is published as
-- a seeded version (no staff author), so staff can change any of it in the editors afterwards.
-- Who reads it: landing_page(), website_content() and the home page; the app fills the tokens.

/* ---------- 1. The classics count ---------- */

/**
 * landing_classics_count: how many classics a visitor can open today, for "{{classicsCount}}" in
 * landing page and home page copy (LANDING-FIX-1a; doc finding: say a number, not "thousands").
 * Counts the classics (stories with a classic author, as the Discover classics shelf does,
 * AUDIT-2) that are published, public, not deleted and not hidden by the moderation team.
 * Security definer so the number covers every classic whatever the reader may open in one
 * country; it returns a count and nothing about any story.
 * Inputs: none. Returns: the count, or null when there is none yet (the copy then says
 * "thousands of"). Errors: none.
 */
create or replace function public.landing_classics_count()
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select nullif(count(*), 0)::bigint
  from public.stories
  where stories.classic_author_id is not null
    and stories.deleted_at is null
    and stories.visibility = 'public'
    and stories.first_published_at is not null
    and not public.is_moderated_away('story', stories.id);
$$;

comment on function public.landing_classics_count() is
  'How many classics a visitor can open, for {{classicsCount}} in landing and home page copy; null when there are none (LANDING-FIX-1a).';
revoke all on function public.landing_classics_count() from public;
grant execute on function public.landing_classics_count() to anon, authenticated;

/* ---------- 2. The home page's line above the title is optional ---------- */

/**
 * cms_home_page_problems: the home page's field checks (S1-E11-06 criterion 5), for the landing
 * in the new look (NEWLOOK-3b, board A02). Internal. Since LANDING-FIX-1a the small line above the
 * title (eyebrow) may be empty; only its length is checked (Robert, 14 Dec 2026, 09:17 UTC).
 * Inputs: page, the content. Returns: the problems, 'field:problem', in the editor's order.
 * Errors: none. Where it fits: cms_content_problems() → admin_publish_cms_version().
 */
create or replace function public.cms_home_page_problems(page jsonb)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
  headline text := coalesce(page ->> 'headlineFirst', '') || ' ' || coalesce(page ->> 'headlineSecond', '');
begin
  -- Step 1: the hero. The line above the title is optional (LANDING-FIX-1a). The two headline
  -- lines share 60 characters since the new look; the word once underlined is no longer checked.
  if char_length(coalesce(page ->> 'eyebrow', '')) > 50 then problems := problems || 'eyebrow:too_long'::text; end if;
  problems := problems
    || public.cms_text_problem(page ->> 'headlineFirst', 'headlineFirst', 60)
    || public.cms_text_problem(page ->> 'headlineSecond', 'headlineSecond', 60);
  if char_length(btrim(headline)) > 60 then problems := problems || 'headlineSecond:too_long'::text; end if;
  problems := problems || public.cms_text_problem(page ->> 'lede', 'lede', 170)
    || public.cms_text_problem(page ->> 'primaryButton', 'primaryButton', 20)
    || public.cms_text_problem(page ->> 'secondaryButton', 'secondaryButton', 20);
  -- Step 2: the note under the buttons and the facts line, each optional.
  if char_length(coalesce(page ->> 'heroNote', '')) > 160 then problems := problems || 'heroNote:too_long'::text; end if;
  if char_length(coalesce(page ->> 'factsLine', '')) > 160 then problems := problems || 'factsLine:too_long'::text; end if;
  -- Step 3: the optional blocks, in the page's order.
  problems := problems
    || public.cms_landing_parts_problems(coalesce(page -> 'storyParts', '{}'::jsonb))
    || public.cms_landing_lists_problems(page);
  -- Step 4: the questions heading.
  problems := problems || public.cms_text_problem(page ->> 'questionsHeading', 'questionsHeading', 60);
  -- Step 5: the parts the new landing no longer draws, while a page still holds them.
  problems := problems || public.cms_home_retired_problems(page);
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_home_page_problems(jsonb) is
  'Internal: the home page''s field checks (S1-E11-06) for the landing in the new look: the hero (its line above the title optional since LANDING-FIX-1a), the optional note and facts line, the tabs, three steps and why people stay (NEWLOOK-3b).';
revoke execute on function public.cms_home_page_problems(jsonb) from public, anon, authenticated;

/* ---------- 3. The five landing pages ---------- */

/**
 * pg_temp.publish_landing_copy: publishes a new version of one information landing page, live
 * from the given day. A temporary function, gone when the migration's session ends.
 * Inputs: the page's address after /c/, the content and the first day it shows.
 * It does nothing when the page doesn't exist (staff deleted it), and nothing when a version with
 * exactly this content already starts that day, so running it twice adds nothing.
 * Errors: raises check_violation when the content would not pass Publish in the editor, so a copy
 * mistake stops the migration instead of reaching the site.
 */
create function pg_temp.publish_landing_copy(page_slug text, page_content jsonb, first_day date)
returns void
language plpgsql
as $$
declare
  content_problems text[];
begin
  -- Step 1: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 2: one published version, unless the page is gone or already has it.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  select pages.id, page_content, 'published', first_day, clock_timestamp()
  from public.landing_pages as pages
  where pages.slug = page_slug
    and not exists (
      select 1 from public.landing_page_versions as versions
      where versions.page_id = pages.id and versions.show_from = first_day
        and versions.content = page_content);
end;
$$;

/* Write (/c/write, board A10d). */
select pg_temp.publish_landing_copy('write', $json${
 "theme": "plum",
 "search": {
  "hidden": false,
  "en": {
   "title": "Write and publish stories online, free",
   "description": "Write stories, poems and essays online, one chapter at a time. Every word saves as you type. Readers follow the story and comment on the lines they liked."
  },
  "ro": {
   "title": "Scrie și publică povești online, gratuit",
   "description": "Scrie povești, poezii și eseuri online, câte un capitol pe rând. Fiecare cuvânt se salvează. Cititorii urmăresc povestea și comentează rândurile care le-au plăcut."
  }
 },
 "blocks": [
  {
   "id": "write-hero",
   "kind": "hero",
   "link": "/write/new",
   "showcase": "editor",
   "en": {
    "title": "Write stories online, one chapter at a time.",
    "title_accent": "Find the people who want to read them.",
    "intro": "Post one chapter at a time. Readers follow and note the lines that work.",
    "button_label": "Join free",
    "member_button_label": "Start a story",
    "showcase_alt": "The editor, with a reader’s comment on a paragraph",
    "showcase_status": "Saved · 2,140 words",
    "showcase_title": "Chapter 4 · The forty-first voice",
    "showcase_text": "> The choir counted forty voices every night. Tonight, in the deepest gallery, Ana heard forty-one, and the last one knew her name",
    "showcase_lines": "bookfox: Read it on the bus. This line made me laugh out loud.",
    "showcase_meta": "Goes up Friday, 18:00"
   },
   "ro": {
    "title": "Scrie povești online, câte un capitol pe rând.",
    "title_accent": "Găsește oamenii care vor să le citească.",
    "intro": "Publici câte un capitol pe rând. Cititorii urmăresc povestea și notează rândurile care merg.",
    "button_label": "Înscrie-te gratuit",
    "member_button_label": "Începe o poveste",
    "showcase_alt": "Editorul, cu comentariul unui cititor pe un paragraf",
    "showcase_status": "Salvat · 2.140 de cuvinte",
    "showcase_title": "Capitolul 4 · Al patruzeci și unulea glas",
    "showcase_text": "> Corul număra patruzeci de glasuri în fiecare noapte. În seara asta, în galeria cea mai adâncă, Ana a auzit patruzeci și unu, iar ultimul îi știa numele",
    "showcase_lines": "bookfox: Am citit-o în autobuz. Rândul ăsta m-a făcut să râd în hohote.",
    "showcase_meta": "Apare vineri, la 18:00"
   }
  },
  {
   "id": "write-try",
   "kind": "try_editor",
   "en": {
    "heading": "Try the editor",
    "body": "Type a paragraph. Pick prose, a poem or a play. Nothing is saved.",
    "button_label": "Join free to write for real"
   },
   "ro": {
    "heading": "Încearcă editorul",
    "body": "Scrie un paragraf. Alege proză, poezie sau piesă. Nu se salvează nimic.",
    "button_label": "Înscrie-te ca să scrii de-adevăratelea"
   }
  },
  {
   "id": "write-cards",
   "kind": "cards",
   "en": {
    "heading": "What you get from chapter one",
    "entries": [
     {
      "title": "Every story on one profile.",
      "body": "A pen name. Drafts stay private."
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
    "heading": "Ce primești de la primul capitol",
    "entries": [
     {
      "title": "Toate poveștile pe un singur profil.",
      "body": "Un pseudonim. Ciornele rămân private."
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
  },
  {
   "id": "write-steps",
   "kind": "steps",
   "en": {
    "heading": "Start in 3 steps",
    "entries": [
     {
      "title": "Join free",
      "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."
     },
     {
      "title": "Name the story",
      "body": "A cover appears on its own."
     },
     {
      "title": "Write chapter one",
      "body": "Publish today, or keep it private."
     }
    ]
   },
   "ro": {
    "heading": "Începe în 3 pași",
    "entries": [
     {
      "title": "Înscrie-te gratuit",
      "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."
     },
     {
      "title": "Dă-i un nume poveștii",
      "body": "Coperta apare singură."
     },
     {
      "title": "Scrie primul capitol",
      "body": "Publică-l azi sau păstrează-l privat."
     }
    ]
   }
  },
  {
   "id": "write-questions",
   "kind": "questions",
   "en": {
    "heading": "Before you start",
    "items": [
     {
      "question": "Is writing free?",
      "answer": "Yes. And Premium is open to everyone until plans start. [See plans](/c/plans)"
     },
     {
      "question": "Who owns the story?",
      "answer": "The writer. Publishing only lets {{productName}} show it, until it is deleted."
     },
     {
      "question": "Who can read it?",
      "answer": "Anyone old enough for its rating. Adult stories never reach readers under 18."
     }
    ]
   },
   "ro": {
    "heading": "Înainte să începi",
    "items": [
     {
      "question": "Scrisul e gratuit?",
      "answer": "Da. Iar Premium e deschis tuturor până pornesc planurile. [Vezi planurile](/c/plans)"
     },
     {
      "question": "Al cui e povestea?",
      "answer": "A scriitorului. Publicarea îi permite lui {{productName}} doar s-o arate, până e ștearsă."
     },
     {
      "question": "Cine o poate citi?",
      "answer": "Oricine are vârsta potrivită pentru clasificarea ei. Poveștile pentru adulți nu ajung la cititori sub 18 ani."
     }
    ]
   }
  },
  {
   "id": "write-end",
   "kind": "call_to_action",
   "link": "/sign-up",
   "en": {
    "heading": "Post chapter one",
    "body": "",
    "button_label": "Join free"
   },
   "ro": {
    "heading": "Publică primul capitol",
    "body": "",
    "button_label": "Înscrie-te gratuit"
   },
   "offer_line": true
  }
 ]
}$json$::jsonb,
  public.romania_today());

/* Read (/c/read, board A10e): the steps go; classics need no account. */
select pg_temp.publish_landing_copy('read', $json${
 "theme": "plum",
 "search": {
  "hidden": false,
  "en": {
   "title": "Read stories and free classics online",
   "description": "Read stories and free classics online. Each chapter opens where you stopped, so a ride is enough. First chapters need no account."
  },
  "ro": {
   "title": "Citește povești și clasici gratuiți online",
   "description": "Citește povești și clasici gratuiți online. Fiecare capitol se deschide unde te-ai oprit, așa că ajunge un drum. Primele capitole nu cer cont."
  }
 },
 "blocks": [
  {
   "id": "read-hero",
   "kind": "hero",
   "link": "/discover",
   "button_direct": true,
   "showcase": "reader",
   "en": {
    "title": "Read stories online, free.",
    "title_accent": "For the ride in and the ride home.",
    "intro": "Stop at any line. Pick up there tomorrow.",
    "button_label": "Start reading",
    "showcase_alt": "The reader at night, with the text size bar",
    "showcase_label": "The Salt Mine Choir · Chapter 3",
    "showcase_text": "They went down at nine, when the tourists had gone and the lamps hummed in the salt.\n\n> “Count with me,” said the choir master. Thirty-nine, forty, and then a breath where no breath should be.\n\nAna did not turn round. Nobody ever turned round.",
    "showcase_meta": "62% · the place is kept for next time"
   },
   "ro": {
    "title": "Citește povești online, gratuit.",
    "title_accent": "Pentru drumul dus și drumul întors.",
    "intro": "Te oprești la orice rând. Continui de acolo mâine.",
    "button_label": "Începe să citești",
    "showcase_alt": "Cititorul noaptea, cu bara pentru mărimea textului",
    "showcase_label": "Corul din salină · Capitolul 3",
    "showcase_text": "Au coborât la nouă, după ce plecaseră turiștii și lămpile bâzâiau în sare.\n\n> „Numărați cu mine”, a spus dirijorul. Treizeci și nouă, patruzeci și apoi o suflare acolo unde nu trebuia să fie nicio suflare.\n\nAna nu s-a întors. Nimeni nu se întorcea vreodată.",
    "showcase_meta": "62% · locul rămâne păstrat pentru data viitoare"
   }
  },
  {
   "id": "read-first",
   "kind": "first_chapter",
   "en": {
    "heading": "Read a first chapter now",
    "body": "A random first chapter, free and complete. Not for you? Another one is a tap away.",
    "button_label": "Read chapter 1"
   },
   "ro": {
    "heading": "Citește acum un prim capitol",
    "body": "Un prim capitol la întâmplare, gratuit și complet. Nu e pentru tine? Altul e la o atingere distanță.",
    "button_label": "Citește capitolul 1"
   }
  },
  {
   "id": "read-quote",
   "kind": "quote",
   "en": {
    "quote": "“Christmas won’t be Christmas without any presents,” grumbled Jo, lying on the rug.",
    "source": "Louisa May Alcott · Little Women, 1868",
    "note": "The first line of a classic, free and complete, one tap from here."
   },
   "ro": {
    "quote": "„Crăciunul nu e Crăciun fără cadouri”, bombăni Jo, întinsă pe covor.",
    "source": "Louisa May Alcott · Micuțele doamne, 1868",
    "note": "Primul rând al unui clasic, gratuit și complet, la o atingere de aici."
   }
  },
  {
   "id": "read-cards",
   "kind": "cards",
   "en": {
    "heading": "Made for a short ride",
    "entries": [
     {
      "title": "Back at the same line.",
      "body": "Close it at your stop. It waits at the same line."
     },
     {
      "title": "The next chapter is waiting.",
      "body": "Follow a story. New chapters wait for you."
     },
     {
      "title": "Something for every ride.",
      "body": "New chapters and {{classicsCount}} classics. Filter by genre or language."
     },
     {
      "title": "Easy on the eyes.",
      "body": "Night mode and bigger text, one tap."
     }
    ]
   },
   "ro": {
    "heading": "Făcut pentru un drum scurt",
    "entries": [
     {
      "title": "Înapoi la același rând.",
      "body": "O închizi la stația ta. Te așteaptă la același rând."
     },
     {
      "title": "Următorul capitol te așteaptă.",
      "body": "Urmărești o poveste. Capitolele noi te așteaptă."
     },
     {
      "title": "Ceva pentru fiecare drum.",
      "body": "Capitole noi și {{classicsCount}} clasici. Filtrezi după gen sau limbă."
     },
     {
      "title": "Ușor pentru ochi.",
      "body": "Modul de noapte și textul mai mare, la o atingere."
     }
    ]
   }
  },
  {
   "id": "read-classics",
   "kind": "text",
   "en": {
    "heading": "Free classics, in the language they were written in",
    "body": "{{classicsCount}} classics, complete, in their own language."
   },
   "ro": {
    "heading": "Clasici gratuiți, în limba în care au fost scriși",
    "body": "{{classicsCount}} clasici, compleți, în limba lor."
   }
  },
  {
   "id": "read-questions",
   "kind": "questions",
   "en": {
    "heading": "Before you start",
    "items": [
     {
      "question": "Is reading free?",
      "answer": "Yes. Every story and every classic."
     },
     {
      "question": "Are there ads?",
      "answer": "Not now. When ads come back, they are never personalised."
     },
     {
      "question": "Is it safe for younger readers?",
      "answer": "Stories rated above a reader’s age never show. Anyone can report a chapter."
     }
    ]
   },
   "ro": {
    "heading": "Înainte să începi",
    "items": [
     {
      "question": "Cititul e gratuit?",
      "answer": "Da. Fiecare poveste și fiecare clasic."
     },
     {
      "question": "Sunt reclame?",
      "answer": "Nu acum. Când revin, nu sunt niciodată personalizate."
     },
     {
      "question": "E sigur pentru cititorii mai tineri?",
      "answer": "Poveștile peste vârsta cititorului nu i se arată. Oricine poate raporta un capitol."
     }
    ]
   }
  },
  {
   "id": "read-end",
   "kind": "call_to_action",
   "link": "/discover",
   "en": {
    "heading": "Find something for tomorrow’s ride",
    "body": "Classics need no account. Join to follow stories.",
    "button_label": "Start reading"
   },
   "ro": {
    "heading": "Găsește ceva pentru drumul de mâine",
    "body": "Clasicii nu cer cont. Te înscrii ca să urmărești povești.",
    "button_label": "Începe să citești"
   }
  }
 ]
}$json$::jsonb,
  public.romania_today());

/* Together (/c/together, board A10f): questions before the steps. */
select pg_temp.publish_landing_copy('together', $json${
 "theme": "plum",
 "search": {
  "hidden": false,
  "en": {
   "title": "A community to talk about stories and writing",
   "description": "Comment on a paragraph, talk books in forums, start a space for a genre and message people you follow. A person reads every report."
  },
  "ro": {
   "title": "Comunitate de cititori și scriitori",
   "description": "Comentează un paragraf, vorbește despre cărți pe forum, deschide un spațiu pentru un gen și scrie-le celor pe care îi urmărești. Un om citește fiecare raport."
  }
 },
 "blocks": [
  {
   "id": "together-hero",
   "kind": "hero",
   "link": "/forums",
   "showcase": "forum",
   "en": {
    "title": "Talk about stories, line by line.",
    "title_accent": "With everyone reading them.",
    "intro": "Finished a chapter? Comment, start a thread or open a space.",
    "button_label": "Join free",
    "member_button_label": "See forums",
    "showcase_alt": "A forum thread where the writer replies",
    "showcase_label": "Together › Mystery",
    "showcase_title": "Who is the forty-first voice? (chapter 3 spoilers)",
    "showcase_text": "“Thirty-nine, forty, and then a breath where no breath should be.”",
    "showcase_lines": "bookfox: Didn’t see that coming. Who is the forty-first?\n> inkwolf · Writer: Chapter 6 is out on Friday.\nteo_ink: I think it’s the lamp keeper.",
    "showcase_meta": "Report · Reply · Follow thread",
    "note": "Any line starts a conversation."
   },
   "ro": {
    "title": "Vorbește despre povești, rând cu rând.",
    "title_accent": "Cu toți cei care le citesc.",
    "intro": "Ai terminat un capitol? Comentezi, pornești o discuție sau deschizi un spațiu.",
    "button_label": "Înscrie-te gratuit",
    "member_button_label": "Vezi forumurile",
    "showcase_alt": "O discuție pe forum în care răspunde autorul",
    "showcase_label": "Împreună › Mister",
    "showcase_title": "Cine e al patruzeci și unulea glas? (spoilere din capitolul 3)",
    "showcase_text": "„Treizeci și nouă, patruzeci și apoi o suflare acolo unde nu trebuia să fie nicio suflare.”",
    "showcase_lines": "bookfox: Nu mă așteptam. Cine e al patruzeci și unulea?\n> inkwolf · Autor: Capitolul 6 apare vineri.\nteo_ink: Cred că e paznicul lămpilor.",
    "showcase_meta": "Raportează · Răspunde · Urmărește discuția",
    "note": "Orice rând pornește o discuție."
   }
  },
  {
   "id": "together-cards",
   "kind": "cards",
   "en": {
    "heading": "Where the talking happens",
    "entries": [
     {
      "title": "Comment on the exact line.",
      "body": "The writer sees what worked."
     },
     {
      "title": "Forums for every kind of reader.",
      "body": "Genres, tips and book talk."
     },
     {
      "title": "Spaces for one book, series or group.",
      "body": "Decide who posts."
     },
     {
      "title": "A person reads every report.",
      "body": "Report anything, no account needed."
     }
    ]
   },
   "ro": {
    "heading": "Unde se discută",
    "entries": [
     {
      "title": "Comentezi exact rândul.",
      "body": "Scriitorul vede ce a mers."
     },
     {
      "title": "Forumuri pentru orice cititor.",
      "body": "Genuri, sfaturi și discuții despre cărți."
     },
     {
      "title": "Spații pentru o carte, o serie sau un grup.",
      "body": "Decizi cine postează."
     },
     {
      "title": "Un om citește fiecare raportare.",
      "body": "Raportezi orice, fără cont."
     }
    ]
   }
  },
  {
   "id": "together-questions",
   "kind": "questions",
   "en": {
    "heading": "Before you join in",
    "items": [
     {
      "question": "Who can message me?",
      "answer": "You choose: everyone, people you follow or nobody. Adults can’t message under-16s."
     },
     {
      "question": "Who moderates?",
      "answer": "Our team, plus each space’s own moderators. No machine filters what people write."
     },
     {
      "question": "Is it free?",
      "answer": "Yes. Comments, forums, spaces and messages cost nothing."
     }
    ]
   },
   "ro": {
    "heading": "Înainte să intri în discuție",
    "items": [
     {
      "question": "Cine îmi poate scrie?",
      "answer": "Tu alegi: oricine, cei pe care îi urmărești sau nimeni. Adulții nu le pot scrie celor sub 16 ani."
     },
     {
      "question": "Cine moderează?",
      "answer": "Echipa noastră, plus moderatorii fiecărui spațiu. Niciun program nu filtrează ce scriu oamenii."
     },
     {
      "question": "E gratuit?",
      "answer": "Da. Comentariile, forumurile, spațiile și mesajele nu costă nimic."
     }
    ]
   }
  },
  {
   "id": "together-steps",
   "kind": "steps",
   "en": {
    "heading": "Start in 3 steps",
    "entries": [
     {
      "title": "Join free",
      "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."
     },
     {
      "title": "Pick a forum or a space",
      "body": "By genre, by book or by writing group."
     },
     {
      "title": "Post a first comment",
      "body": "One line is enough."
     }
    ]
   },
   "ro": {
    "heading": "Începe în 3 pași",
    "entries": [
     {
      "title": "Înscrie-te gratuit",
      "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."
     },
     {
      "title": "Alege un forum sau un spațiu",
      "body": "După gen, după carte sau după grupul de scris."
     },
     {
      "title": "Scrie primul comentariu",
      "body": "Un rând e de ajuns."
     }
    ]
   }
  },
  {
   "id": "together-end",
   "kind": "call_to_action",
   "link": "/sign-up",
   "en": {
    "heading": "Join the conversation",
    "body": "",
    "button_label": "Join free"
   },
   "ro": {
    "heading": "Intră în discuție",
    "body": "",
    "button_label": "Înscrie-te gratuit"
   },
   "offer_line": true
  }
 ]
}$json$::jsonb,
  public.romania_today());

/* Classes (/c/teachers, board A10g): a term in four weeks and the facts a head teacher asks first. */
select pg_temp.publish_landing_copy('teachers', $json${
 "theme": "plum",
 "search": {
  "hidden": false,
  "en": {
   "title": "Creative writing for classes, in a private space",
   "description": "Give each class a private writing space. Set assignments with due dates, run competitions without rankings and give certificates. No ads, ever."
  },
  "ro": {
   "title": "Scriere creativă la clasă, într-un spațiu privat",
   "description": "Dă-i fiecărei clase un spațiu privat de scris. Dai teme cu termen, organizezi concursuri fără clasamente și oferi diplome. Fără reclame, niciodată."
  }
 },
 "blocks": [
  {
   "id": "teachers-hero",
   "kind": "hero",
   "link": "/contact",
   "button_direct": true,
   "showcase": "class_space",
   "en": {
    "title": "Creative writing for schools, in a private space.",
    "title_accent": "Pupils write, read and note each other’s lines.",
    "intro": "Every draft in one place. Nothing goes public.",
    "button_label": "Write to us",
    "showcase_alt": "A private class space, teacher’s view",
    "showcase_label": "Year 8 · Creative writing",
    "showcase_status": "Private · 24 pupils",
    "showcase_title": "Task: a ghost story in 500 words",
    "showcase_text": "Due Friday 23:59 · reminder goes out Thursday",
    "showcase_lines": "Wren Moss: Handed in · Tue\nInk & Ivy: Draft, 640 words\nTeo Vale: Handed in · Mon",
    "showcase_meta": "10 class points left to give this week"
   },
   "ro": {
    "title": "Scriere creativă pentru școli, într-un spațiu privat.",
    "title_accent": "Elevii scriu, citesc și notează rândurile colegilor.",
    "intro": "Toate ciornele într-un singur loc. Nimic nu devine public.",
    "button_label": "Scrie-ne",
    "showcase_alt": "Un spațiu de clasă privat, cum îl vede profesorul",
    "showcase_label": "Clasa a VIII-a · Scriere creativă",
    "showcase_status": "Privat · 24 de elevi",
    "showcase_title": "Temă: o poveste cu fantome în 500 de cuvinte",
    "showcase_text": "Termen: vineri, 23:59 · amintirea pleacă joi",
    "showcase_lines": "Wren Moss: Predat · marți\nInk & Ivy: Ciornă, 640 de cuvinte\nTeo Vale: Predat · luni",
    "showcase_meta": "10 puncte de clasă rămase de dat săptămâna asta"
   }
  },
  {
   "id": "teachers-term",
   "kind": "cards",
   "en": {
    "heading": "A term with {{productName}}",
    "entries": [
     {
      "title": "Week 1 · Set up the space",
      "body": "Pupils join with a class code."
     },
     {
      "title": "Week 2 · First assignment",
      "body": "A due date, and a reminder the day before."
     },
     {
      "title": "Week 3 · Peer notes",
      "body": "Notes on lines and weekly points. No rankings."
     },
     {
      "title": "Week 4 · Certificates",
      "body": "Pen names on the certificate. Real names only at export, never stored."
     }
    ]
   },
   "ro": {
    "heading": "Un semestru cu {{productName}}",
    "entries": [
     {
      "title": "Săptămâna 1 · Pregătim spațiul",
      "body": "Elevii intră cu un cod de clasă."
     },
     {
      "title": "Săptămâna 2 · Prima temă",
      "body": "Un termen și o amintire cu o zi înainte."
     },
     {
      "title": "Săptămâna 3 · Note între colegi",
      "body": "Note pe rânduri și puncte săptămânale. Fără clasamente."
     },
     {
      "title": "Săptămâna 4 · Diplome",
      "body": "Pseudonime pe diplomă. Nume reale doar la export, niciodată păstrate."
     }
    ]
   }
  },
  {
   "id": "teachers-facts",
   "kind": "text",
   "en": {
    "heading": "What a head teacher asks first",
    "body": "- **Price.** Priced per school. Ask for a quote.\n- **Pupils’ data.** In the EU (Ireland), under a data agreement.\n- **Ads.** None. Every pupil gets Premium free.\n- **Age and consent.** A date of birth; a parent agrees where the law asks.\n- **Countries.** Schools in Sweden, Denmark, Norway, Romania and Moldova."
   },
   "ro": {
    "heading": "Ce întreabă întâi un director",
    "body": "- **Preț.** Stabilit pentru fiecare școală. Cere o ofertă.\n- **Datele elevilor.** În UE (Irlanda), cu un acord de prelucrare a datelor.\n- **Reclame.** Niciuna. Fiecare elev primește Premium gratuit.\n- **Vârstă și acord.** Data nașterii; un părinte își dă acordul unde cere legea.\n- **Țări.** Școli din Suedia, Danemarca, Norvegia, România și Moldova."
   }
  },
  {
   "id": "teachers-questions",
   "kind": "questions",
   "en": {
    "heading": "Before you write to us",
    "items": [
     {
      "question": "Is it free for state schools?",
      "answer": "No. A licence pays, so no ads and no data sold."
     },
     {
      "question": "What does it cost?",
      "answer": "Priced per school. Ask for a quote."
     },
     {
      "question": "Where is pupils’ data kept?",
      "answer": "In the EU (Ireland), under a data agreement."
     }
    ]
   },
   "ro": {
    "heading": "Înainte să ne scrii",
    "items": [
     {
      "question": "E gratuit pentru școlile de stat?",
      "answer": "Nu. Plătește o licență, deci fără reclame și fără date vândute."
     },
     {
      "question": "Cât costă?",
      "answer": "Prețul se stabilește pentru fiecare școală. Cere o ofertă."
     },
     {
      "question": "Unde sunt păstrate datele elevilor?",
      "answer": "În UE (Irlanda), cu un acord de prelucrare a datelor."
     }
    ]
   }
  },
  {
   "id": "teachers-end",
   "kind": "call_to_action",
   "link": "/contact",
   "en": {
    "heading": "Start a class space",
    "body": "School and number of classes.",
    "button_label": "Write to us"
   },
   "ro": {
    "heading": "Pornește un spațiu de clasă",
    "body": "Școala și numărul de clase.",
    "button_label": "Scrie-ne"
   }
  }
 ]
}$json$::jsonb,
  public.romania_today());

/* Plans (/c/plans, board A10b), until the offer ends. */
select pg_temp.publish_landing_copy('plans', $json${
 "theme": "plum",
 "search": {
  "hidden": false,
  "ro": {
   "title": "Planurile Gratuit, Pro și Premium",
   "description": "Compară Gratuit, Pro și Premium. Cititul și scrisul rămân gratuite. Pro și Premium vin în curând, iar în perioada de probă fiecare membru are Premium."
  },
  "en": {
   "title": "Free, Pro and Premium plans",
   "description": "Compare Free, Pro and Premium. Reading and writing stay free. Pro and Premium are coming soon, and every member gets Premium during the tryout."
  }
 },
 "blocks": [
  {
   "id": "plans-hero",
   "kind": "hero",
   "link": "/discover",
   "ro": {
    "title": "Planurile Gratuit, Pro și Premium.",
    "title_accent": "Pro și Premium vin în curând.",
    "intro": "Planul Gratuit rămâne gratuit. Premium e deschis tuturor deocamdată. Înscrie-te până pe 31 ianuarie: Pro gratuit 12 luni.",
    "button_label": "Înscrie-te gratuit",
    "member_button_label": "Înapoi la citit"
   },
   "en": {
    "title": "Free, Pro and Premium plans.",
    "title_accent": "Pro and Premium are coming soon.",
    "intro": "Free stays free. Premium is open to everyone for now. Join by 31 January: Pro free for 12 months.",
    "button_label": "Join free",
    "member_button_label": "Back to reading"
   }
  },
  {
   "id": "plans-cards",
   "kind": "plan_cards",
   "ro": {
    "heading": "Ce oferă fiecare plan",
    "plans": "## Gratuit | Deschis acum\nCitești, scrii și comentezi\nIntri pe forumuri și în spații\n3 rafturi a câte 10 povești\nStatistici pe 30 de zile\nIstoricul versiunilor pe 14 zile\n## Pro | În curând | Tot ce are Gratuit, plus:\n10 rafturi, fără limită de povești\n30 de capitole offline, când apar aplicațiile\nStatistici pe 12 luni, cu citirea până la capăt și țări\nIstoricul versiunilor pe 30 de zile\nStory Atlas pentru 2 serii\n## Premium | Deschis tuturor membrilor în perioada de probă | Tot ce are Pro, plus:\nFără reclame\nRafturi fără limită\nCapitole offline fără limită\nStory Atlas pentru fiecare serie\nIstoricul complet al versiunilor\nToate statisticile, cu descărcare CSV"
   },
   "en": {
    "heading": "What each plan gives",
    "plans": "## Free | Open now\nRead, write and comment\nJoin forums and spaces\n3 bookshelves of 10 stories\nStats for 30 days\nVersion history for 14 days\n## Pro | Coming soon | Everything in Free, plus:\n10 bookshelves, no story limit\n30 chapters offline, once the apps are out\nStats for 12 months, with read-through and countries\nVersion history for 30 days\nStory Atlas for 2 series\n## Premium | Open to every member in the tryout | Everything in Pro, plus:\nNo ads\nBookshelves with no limit\nOffline chapters with no limit\nStory Atlas for every series\nFull version history\nEvery stat, with a CSV download"
   }
  },
  {
   "id": "plans-table",
   "kind": "plan_table",
   "ro": {
    "heading": "Planurile, unul lângă altul",
    "columns": "Gratuit | Deschis acum\nPro | În curând\nPremium | Deschis tuturor membrilor în perioada de probă",
    "rows": "# Citit\nPovești și clasici | Povești noi și {{classicsCount}} clasici | ✓ | ✓ | ✓\nRafturi | Private până le împarți | 3 rafturi a câte 10 povești | 10 rafturi, fără limită de povești | Fără limită\nCapitole offline | În aplicații, când apar | ✗ | 30 de capitole | Fără limită\nFără reclame | Nimic între tine și pagina următoare | ✗ | ✗ | ✓\n# Scris\nScrii, publici și discuți | Capitole, comentarii pe rânduri, forumuri și spații | ✓ | ✓ | ✓\nIstoricul versiunilor | Readuci orice ciornă | 14 zile | 30 de zile | Fiecare versiune\nStory Atlas | Personaje, locuri, idei și acte lângă ciornă | Fiecare parte, cu limite | Mai mult loc decât Gratuit | Fără limite | Părți: Distribuție, Lumea poveștii, Idei, Fir narativ, Planuri de capitol și Pagină de prezentare, pe orice plan și pe orice dispozitiv. Gratuit: până la 5 personaje pe poveste, 3 grupuri de detalii pe personaj, 30 de intrări în lumea poveștii, 10 idei și 3 acte. Pro: mai mult din fiecare decât Gratuit și un Atlas comun pentru o serie, până la 2 serii. Premium: nicio limită la nicio parte și un Atlas comun pentru fiecare serie. Nimic făcut înainte nu se șterge când se aplică o limită.\nSeries Atlas | O lume comună pentru toate cărțile dintr-o serie | ✗ | 2 serii | Fiecare serie\nAscunzi o poveste de motoarele de căutare | Cititorii de pe {{productName}} o găsesc în continuare | ✗ | ✗ | ✓\n# Cititori și statistici\nTotaluri de la capitolul 1 | Citiri, aprecieri și comentarii la fiecare poveste | ✓ | ✓ | ✓\nStatistici pe poveste | Ce capitole țin cititorii | 30 de zile | 12 luni | Toate statisticile, de la început\nCitire până la capăt și țări | Unde se opresc cititorii și unde sunt | ✗ | ✓ | ✓\nAprecieri și comentarii la 100 de citiri | Corect, oricât de lung e capitolul | ✗ | ✓ | ✓\nDescarci statisticile ca CSV | Fiecare număr, într-un tabel | ✗ | ✗ | ✓",
    "note": "Reclamele rămân oprite deocamdată. Când revin, nu sunt niciodată personalizate."
   },
   "en": {
    "heading": "Plans side by side",
    "columns": "Free | Open now\nPro | Coming soon\nPremium | Open to every member in the tryout",
    "rows": "# Reading\nStories and classics | New stories and {{classicsCount}} classics | ✓ | ✓ | ✓\nBookshelves | Private until you share | 3 shelves of 10 stories | 10 shelves, no story limit | No limit\nOffline chapters | In the apps, once out | ✗ | 30 chapters | No limit\nNo ads | Nothing between you and the next page | ✗ | ✗ | ✓\n# Writing\nWrite, publish and talk | Chapters, comments on lines, forums and spaces | ✓ | ✓ | ✓\nVersion history | Bring back any draft | 14 days | 30 days | Every version\nStory Atlas | Characters, places, ideas and acts beside the draft | Every part, with limits | More room than Free | No limits | Parts: Cast, Story world, Ideas, Storyline, Chapter plans and Marketing page, on every plan and every device. Free: up to 5 characters a story, 3 detail groups a character, 30 story world entries, 10 ideas and 3 acts. Pro: more of each than Free, and one Atlas shared by a series, for up to 2 series. Premium: no limit on any part, and a shared Atlas for every series. Nothing made earlier is deleted when a limit applies.\nSeries Atlas | One shared world for every book in a series | ✗ | 2 series | Every series\nHide a story from search engines | Readers on {{productName}} still find it | ✗ | ✗ | ✓\n# Readers and stats\nTotals since chapter 1 | Reads, likes and comments on every story | ✓ | ✓ | ✓\nStory stats | Which chapters keep readers | 30 days | 12 months | Every stat, all time\nRead-through and countries | Where readers stop, and where they are | ✗ | ✓ | ✓\nLikes and comments per 100 reads | Fair across chapter lengths | ✗ | ✓ | ✓\nDownload stats as a CSV | Every number, in a spreadsheet | ✗ | ✗ | ✓",
    "note": "Ads stay paused for now. When they return, they are never personalised."
   }
  },
  {
   "id": "plans-tryout",
   "kind": "text",
   "ro": {
    "heading": "Toate funcțiile sunt deschise în perioada de probă",
    "body": "Premium e gratuit până se deschid planurile. Nimeni nu plătește fără să aleagă."
   },
   "en": {
    "heading": "Every feature is open during the tryout",
    "body": "Premium is free until plans open. Nobody pays without choosing."
   }
  },
  {
   "id": "plans-questions",
   "kind": "questions",
   "ro": {
    "heading": "Înainte să alegi",
    "items": [
     {
      "question": "Cât vor costa Pro și Premium?",
      "answer": "Prețurile apar întâi. Nimeni nu plătește acum."
     },
     {
      "question": "Ce se întâmplă când se termină perioada de probă?",
      "answer": "Rămâi pe Gratuit sau alegi un plan. Te înscrii până pe 31 ianuarie 2027 și ai Pro gratuit 12 luni. Cine a intrat cu link de invitație are 24."
     },
     {
      "question": "Elevii plătesc?",
      "answer": "Nu. Elevii unei școli cu spațiu de clasă primesc Premium gratuit."
     }
    ]
   },
   "en": {
    "heading": "Before you pick",
    "items": [
     {
      "question": "How much will Pro and Premium cost?",
      "answer": "Prices come first. Nobody pays now."
     },
     {
      "question": "What happens when the tryout ends?",
      "answer": "Stay on Free or pick a plan. Join by 31 January 2027 and get Pro free for 12 months. Invite-link joiners get 24."
     },
     {
      "question": "Do pupils pay?",
      "answer": "No. Pupils of a school with a class space get Premium free."
     }
    ]
   }
  },
  {
   "id": "plans-join",
   "kind": "call_to_action",
   "link": "/sign-up",
   "ro": {
    "heading": "Încearcă acum toate funcțiile",
    "button_label": "Înscrie-te gratuit"
   },
   "en": {
    "heading": "Try every feature now",
    "button_label": "Join free"
   }
  }
 ]
}$json$::jsonb,
  public.romania_today());

/* Plans from 1 Feb 2027: the same without the 31 January offer sentence (OFFER-1). */
select pg_temp.publish_landing_copy('plans', $json${
 "theme": "plum",
 "search": {
  "hidden": false,
  "ro": {
   "title": "Planurile Gratuit, Pro și Premium",
   "description": "Compară Gratuit, Pro și Premium. Cititul și scrisul rămân gratuite. Pro și Premium vin în curând, iar în perioada de probă fiecare membru are Premium."
  },
  "en": {
   "title": "Free, Pro and Premium plans",
   "description": "Compare Free, Pro and Premium. Reading and writing stay free. Pro and Premium are coming soon, and every member gets Premium during the tryout."
  }
 },
 "blocks": [
  {
   "id": "plans-hero",
   "kind": "hero",
   "link": "/discover",
   "ro": {
    "title": "Planurile Gratuit, Pro și Premium.",
    "title_accent": "Pro și Premium vin în curând.",
    "intro": "Planul Gratuit rămâne gratuit. Premium e deschis tuturor deocamdată.",
    "button_label": "Înscrie-te gratuit",
    "member_button_label": "Înapoi la citit"
   },
   "en": {
    "title": "Free, Pro and Premium plans.",
    "title_accent": "Pro and Premium are coming soon.",
    "intro": "Free stays free. Premium is open to everyone for now.",
    "button_label": "Join free",
    "member_button_label": "Back to reading"
   }
  },
  {
   "id": "plans-cards",
   "kind": "plan_cards",
   "ro": {
    "heading": "Ce oferă fiecare plan",
    "plans": "## Gratuit | Deschis acum\nCitești, scrii și comentezi\nIntri pe forumuri și în spații\n3 rafturi a câte 10 povești\nStatistici pe 30 de zile\nIstoricul versiunilor pe 14 zile\n## Pro | În curând | Tot ce are Gratuit, plus:\n10 rafturi, fără limită de povești\n30 de capitole offline, când apar aplicațiile\nStatistici pe 12 luni, cu citirea până la capăt și țări\nIstoricul versiunilor pe 30 de zile\nStory Atlas pentru 2 serii\n## Premium | Deschis tuturor membrilor în perioada de probă | Tot ce are Pro, plus:\nFără reclame\nRafturi fără limită\nCapitole offline fără limită\nStory Atlas pentru fiecare serie\nIstoricul complet al versiunilor\nToate statisticile, cu descărcare CSV"
   },
   "en": {
    "heading": "What each plan gives",
    "plans": "## Free | Open now\nRead, write and comment\nJoin forums and spaces\n3 bookshelves of 10 stories\nStats for 30 days\nVersion history for 14 days\n## Pro | Coming soon | Everything in Free, plus:\n10 bookshelves, no story limit\n30 chapters offline, once the apps are out\nStats for 12 months, with read-through and countries\nVersion history for 30 days\nStory Atlas for 2 series\n## Premium | Open to every member in the tryout | Everything in Pro, plus:\nNo ads\nBookshelves with no limit\nOffline chapters with no limit\nStory Atlas for every series\nFull version history\nEvery stat, with a CSV download"
   }
  },
  {
   "id": "plans-table",
   "kind": "plan_table",
   "ro": {
    "heading": "Planurile, unul lângă altul",
    "columns": "Gratuit | Deschis acum\nPro | În curând\nPremium | Deschis tuturor membrilor în perioada de probă",
    "rows": "# Citit\nPovești și clasici | Povești noi și {{classicsCount}} clasici | ✓ | ✓ | ✓\nRafturi | Private până le împarți | 3 rafturi a câte 10 povești | 10 rafturi, fără limită de povești | Fără limită\nCapitole offline | În aplicații, când apar | ✗ | 30 de capitole | Fără limită\nFără reclame | Nimic între tine și pagina următoare | ✗ | ✗ | ✓\n# Scris\nScrii, publici și discuți | Capitole, comentarii pe rânduri, forumuri și spații | ✓ | ✓ | ✓\nIstoricul versiunilor | Readuci orice ciornă | 14 zile | 30 de zile | Fiecare versiune\nStory Atlas | Personaje, locuri, idei și acte lângă ciornă | Fiecare parte, cu limite | Mai mult loc decât Gratuit | Fără limite | Părți: Distribuție, Lumea poveștii, Idei, Fir narativ, Planuri de capitol și Pagină de prezentare, pe orice plan și pe orice dispozitiv. Gratuit: până la 5 personaje pe poveste, 3 grupuri de detalii pe personaj, 30 de intrări în lumea poveștii, 10 idei și 3 acte. Pro: mai mult din fiecare decât Gratuit și un Atlas comun pentru o serie, până la 2 serii. Premium: nicio limită la nicio parte și un Atlas comun pentru fiecare serie. Nimic făcut înainte nu se șterge când se aplică o limită.\nSeries Atlas | O lume comună pentru toate cărțile dintr-o serie | ✗ | 2 serii | Fiecare serie\nAscunzi o poveste de motoarele de căutare | Cititorii de pe {{productName}} o găsesc în continuare | ✗ | ✗ | ✓\n# Cititori și statistici\nTotaluri de la capitolul 1 | Citiri, aprecieri și comentarii la fiecare poveste | ✓ | ✓ | ✓\nStatistici pe poveste | Ce capitole țin cititorii | 30 de zile | 12 luni | Toate statisticile, de la început\nCitire până la capăt și țări | Unde se opresc cititorii și unde sunt | ✗ | ✓ | ✓\nAprecieri și comentarii la 100 de citiri | Corect, oricât de lung e capitolul | ✗ | ✓ | ✓\nDescarci statisticile ca CSV | Fiecare număr, într-un tabel | ✗ | ✗ | ✓",
    "note": "Reclamele rămân oprite deocamdată. Când revin, nu sunt niciodată personalizate."
   },
   "en": {
    "heading": "Plans side by side",
    "columns": "Free | Open now\nPro | Coming soon\nPremium | Open to every member in the tryout",
    "rows": "# Reading\nStories and classics | New stories and {{classicsCount}} classics | ✓ | ✓ | ✓\nBookshelves | Private until you share | 3 shelves of 10 stories | 10 shelves, no story limit | No limit\nOffline chapters | In the apps, once out | ✗ | 30 chapters | No limit\nNo ads | Nothing between you and the next page | ✗ | ✗ | ✓\n# Writing\nWrite, publish and talk | Chapters, comments on lines, forums and spaces | ✓ | ✓ | ✓\nVersion history | Bring back any draft | 14 days | 30 days | Every version\nStory Atlas | Characters, places, ideas and acts beside the draft | Every part, with limits | More room than Free | No limits | Parts: Cast, Story world, Ideas, Storyline, Chapter plans and Marketing page, on every plan and every device. Free: up to 5 characters a story, 3 detail groups a character, 30 story world entries, 10 ideas and 3 acts. Pro: more of each than Free, and one Atlas shared by a series, for up to 2 series. Premium: no limit on any part, and a shared Atlas for every series. Nothing made earlier is deleted when a limit applies.\nSeries Atlas | One shared world for every book in a series | ✗ | 2 series | Every series\nHide a story from search engines | Readers on {{productName}} still find it | ✗ | ✗ | ✓\n# Readers and stats\nTotals since chapter 1 | Reads, likes and comments on every story | ✓ | ✓ | ✓\nStory stats | Which chapters keep readers | 30 days | 12 months | Every stat, all time\nRead-through and countries | Where readers stop, and where they are | ✗ | ✓ | ✓\nLikes and comments per 100 reads | Fair across chapter lengths | ✗ | ✓ | ✓\nDownload stats as a CSV | Every number, in a spreadsheet | ✗ | ✗ | ✓",
    "note": "Ads stay paused for now. When they return, they are never personalised."
   }
  },
  {
   "id": "plans-tryout",
   "kind": "text",
   "ro": {
    "heading": "Toate funcțiile sunt deschise în perioada de probă",
    "body": "Premium e gratuit până se deschid planurile. Nimeni nu plătește fără să aleagă."
   },
   "en": {
    "heading": "Every feature is open during the tryout",
    "body": "Premium is free until plans open. Nobody pays without choosing."
   }
  },
  {
   "id": "plans-questions",
   "kind": "questions",
   "ro": {
    "heading": "Înainte să alegi",
    "items": [
     {
      "question": "Cât vor costa Pro și Premium?",
      "answer": "Prețurile apar întâi. Nimeni nu plătește acum."
     },
     {
      "question": "Ce se întâmplă când se termină perioada de probă?",
      "answer": "Rămâi pe Gratuit sau alegi un plan."
     },
     {
      "question": "Elevii plătesc?",
      "answer": "Nu. Elevii unei școli cu spațiu de clasă primesc Premium gratuit."
     }
    ]
   },
   "en": {
    "heading": "Before you pick",
    "items": [
     {
      "question": "How much will Pro and Premium cost?",
      "answer": "Prices come first. Nobody pays now."
     },
     {
      "question": "What happens when the tryout ends?",
      "answer": "Stay on Free or pick a plan."
     },
     {
      "question": "Do pupils pay?",
      "answer": "No. Pupils of a school with a class space get Premium free."
     }
    ]
   }
  },
  {
   "id": "plans-join",
   "kind": "call_to_action",
   "link": "/sign-up",
   "ro": {
    "heading": "Încearcă acum toate funcțiile",
    "button_label": "Înscrie-te gratuit"
   },
   "en": {
    "heading": "Try every feature now",
    "button_label": "Join free"
   }
  }
 ]
}$json$::jsonb,
  date '2027-02-01');

drop function pg_temp.publish_landing_copy(text, jsonb, date);

/* ---------- 4. The home page ---------- */

/**
 * pg_temp.publish_home_copy: lays the halved copy over the live home page in one language. A
 * seeded version is changed where it stands; a version staff published gets a new version on top,
 * live from today. A temporary function.
 * Inputs: the language and the changes as a list of (path, words) pairs.
 * Every other field of the live version stays as it is, so staff edits elsewhere on the page win.
 * Errors: raises check_violation when the result would not pass Publish in the editor.
 */
create function pg_temp.publish_home_copy(wanted_language text, changes jsonb)
returns void
language plpgsql
as $$
declare
  live_row public.cms_versions;
  new_content jsonb;
  change jsonb;
  content_problems text[];
begin
  for live_row in
    select * from public.cms_live_versions('home_page') as live
    where live.entry_key = 'home' and live.language_code = wanted_language
  loop
    -- Step 1: lay each change over the live content; a path whose parent is missing is skipped.
    new_content := live_row.content;
    for change in select * from jsonb_array_elements(changes) loop
      new_content := jsonb_set(new_content,
        array(select jsonb_array_elements_text(change -> 'path')), change -> 'words', true);
    end loop;
    -- Step 2: the same checks as Publish.
    content_problems := public.cms_home_page_problems(new_content);
    if cardinality(content_problems) > 0 then
      raise exception 'The % home page has problems: %', wanted_language, content_problems
        using errcode = 'check_violation';
    end if;
    -- Step 3: a seeded version (no staff author) is changed where it stands, the way earlier
    -- copy migrations did (HEADLINE-1, OFFER-1), so the home page keeps one seeded version per
    -- language; a version staff published stays in its history and a new one goes live on top.
    if new_content is distinct from live_row.content and live_row.user_id is null then
      update public.cms_versions set content = new_content where id = live_row.id;
    elsif new_content is distinct from live_row.content then
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (live_row.content_kind, live_row.entry_key, live_row.market_code,
        live_row.language_code, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$$;

select pg_temp.publish_home_copy('en', $json$[
  {"path": ["eyebrow"], "words": ""},
  {"path": ["factsLine"], "words": "Notes on any line · No AI training on stories · Free to join"},
  {"path": ["storyParts", "write", "body"], "words": "Got a story sitting in a notes app? Give it a cover and post chapter one today."},
  {"path": ["storyParts", "read", "body"], "words": "A chapter each way. It opens where you stopped."},
  {"path": ["storyParts", "together", "body"], "words": "Comment on one line. The writer sees it."},
  {"path": ["storyParts", "together", "note"], "words": "Didn’t see this coming."},
  {"path": ["storyParts", "together", "answer"], "words": "Thanks! I rewrote it four times."},
  {"path": ["storyParts", "classes", "body"], "words": "Tasks, competitions, certificates. Private, no ads."},
  {"path": ["steps", "items", "0", "body"], "words": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."},
  {"path": ["steps", "items", "1", "title"], "words": "Pick genres"},
  {"path": ["steps", "items", "1", "body"], "words": "Get stories that fit."},
  {"path": ["steps", "items", "2", "body"], "words": "Read one, or start one. Publish when ready."},
  {"path": ["stay", "heading"], "words": "What you get, free"},
  {"path": ["stay", "cards", "0", "body"], "words": "{{classicsCount}} classics, free and complete."},
  {"path": ["stay", "cards", "1", "body"], "words": "Note a single line. The writer sees what worked."},
  {"path": ["stay", "cards", "2", "body"], "words": "A private space for each class."}
]$json$::jsonb);

select pg_temp.publish_home_copy('ro', $json$[
  {"path": ["eyebrow"], "words": ""},
  {"path": ["factsLine"], "words": "Note pe orice rând · Fără antrenare AI pe povești · Înscriere gratuită"},
  {"path": ["storyParts", "write", "body"], "words": "Ai o poveste în aplicația de notițe? Pune-i o copertă și publică primul capitol azi."},
  {"path": ["storyParts", "read", "body"], "words": "Un capitol la dus, unul la întors. Se deschide unde te-ai oprit."},
  {"path": ["storyParts", "together", "body"], "words": "Comentezi un rând. Scriitorul îl vede."},
  {"path": ["storyParts", "together", "note"], "words": "Nu mă așteptam la asta."},
  {"path": ["storyParts", "together", "answer"], "words": "Mersi! L-am rescris de patru ori."},
  {"path": ["storyParts", "classes", "body"], "words": "Teme, concursuri, diplome. Privat, fără reclame."},
  {"path": ["steps", "items", "0", "body"], "words": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."},
  {"path": ["steps", "items", "1", "title"], "words": "Alege genuri"},
  {"path": ["steps", "items", "1", "body"], "words": "Primești povești potrivite."},
  {"path": ["steps", "items", "2", "body"], "words": "Citește una sau începe una. Publici când e gata."},
  {"path": ["stay", "heading"], "words": "Ce primești, gratuit"},
  {"path": ["stay", "cards", "0", "body"], "words": "{{classicsCount}} clasici, gratuiți și compleți."},
  {"path": ["stay", "cards", "1", "body"], "words": "Notezi un singur rând. Scriitorul vede ce a mers."},
  {"path": ["stay", "cards", "2", "body"], "words": "Un spațiu privat pentru fiecare clasă."}
]$json$::jsonb);

drop function pg_temp.publish_home_copy(text, jsonb);

/* ---------- 5. The questions ---------- */

/**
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

select pg_temp.publish_answer(answers.entry_key, answers.language_code, answers.answer)
from (values
  ('is-it-free', 'en', $t$Yes. Reading, writing and comments stay free. Join by 31 January 2027: Pro free for 12 months (24 with an invite link).$t$),
  ('is-it-free', 'ro', $t$Da. Cititul, scrisul și comentariile rămân gratuite. Te înscrii până pe 31 ianuarie 2027: Pro gratuit 12 luni (24 cu un link de invitație).$t$),
  ('who-owns-my-story', 'en', $t$The writer. We only show it, until it is deleted. Publish it anywhere else too.$t$),
  ('who-owns-my-story', 'ro', $t$Scriitorului. Noi doar o arătăm, până e ștearsă. O poți publica și oriunde altundeva.$t$),
  ('ai-training', 'en', $t$No. We never train AI on stories or sell them, and we tell AI crawlers so.$t$),
  ('ai-training', 'ro', $t$Nu. Nu antrenăm niciodată AI pe povești și nu le vindem, iar roboților de AI le spunem asta.$t$),
  ('who-can-join', 'en', $t$Anyone old enough in their country; the age differs by country. Below it, a parent or guardian agrees first. The UK, Australia and Brazil add an age check.$t$),
  ('who-can-join', 'ro', $t$Oricine are vârsta potrivită în țara sa; vârsta diferă de la o țară la alta. Sub ea, un părinte sau tutore își dă acordul întâi. Regatul Unit, Australia și Brazilia adaugă o verificare a vârstei.$t$),
  ('age-check', 'en', $t$A full date of birth at joining. A false date closes the account. The UK, Australia and Brazil add an age check.$t$),
  ('age-check', 'ro', $t$Data completă a nașterii la înscriere. O dată falsă închide contul. Regatul Unit, Australia și Brazilia adaugă o verificare a vârstei.$t$),
  ('keeping-safe', 'en', $t$A person reads every report and says why. Ratings hide stories above a reader’s age. Adults can never message under-16s.$t$),
  ('keeping-safe', 'ro', $t$Un om citește fiecare raportare și spune de ce. Clasificările ascund poveștile peste vârsta cititorului. Adulții nu le pot scrie niciodată celor sub 16 ani.$t$),
  ('how-do-ads-work', 'en', $t$Not now. If they return: never personalised, never in a story or class.$t$),
  ('how-do-ads-work', 'ro', $t$Nu acum. Dacă revin: niciodată personalizate, niciodată într-o poveste sau la clasă.$t$),
  ('class-space', 'en', $t$A private space for one class, joined with a code. Never public, never ads.$t$),
  ('class-space', 'ro', $t$Un spațiu privat pentru o clasă, în care intri cu un cod. Niciodată public, niciodată reclame.$t$)
) as answers (entry_key, language_code, answer);

drop function pg_temp.publish_answer(text, text, text);

-- "Is it free?" from 1 Feb 2027, once the offer has ended (OFFER-1): halved too, keeping the
-- Premium line. It hasn't gone live yet, so changing it changes nothing a visitor has seen.
update public.cms_versions
set content = jsonb_set(content, array['answer'], to_jsonb(case language_code
      when 'en' then 'Yes. Reading, writing and comments stay free. Premium is open to everyone until plans start.'
      when 'ro' then 'Da. Cititul, scrisul și comentariile rămân gratuite. Premium e deschis tuturor până pornesc planurile.'
    end)),
    updated_at = now()
where content_kind = 'question'
  and entry_key = 'is-it-free'
  and status = 'published'
  and show_from = date '2027-02-01'
  and language_code in ('en', 'ro')
  and user_id is null;
