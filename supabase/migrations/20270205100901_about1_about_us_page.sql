/*
 * Migration: the "About us" page, as an information landing page staff edit in the page builder
 * (bundle ABOUT-1, board J35-AboutUs; approved by Robert, 30 Nov 2026, 20:02 UTC, for the Google
 * AdSense site review, which asks for an About us page).
 *
 * Why: website page text comes only from the CMS (CLAUDE.md rule 4), so About us is a landing page
 * of type "information" at /c/about (and /about, which forwards there), with Romanian and English
 * copy that staff rewrite in Website › Landing pages (S1-E11-14, S1-E11-34). The copy writes the
 * product name in lower case as the brand does, names Robert as founder by first name only and
 * names no company (Robert, 27 and 30 Nov 2026). The product name is stored as {{productName}},
 * which the public read fills from the brand config (src/features/landing-pages/lib/brandWords.ts),
 * and the search and share fields name no product, so a link preview needs no filling.
 * Board blocks and the kinds used: the hero (title and introduction); "The name" as a text block,
 * because the hero's introduction holds at most 300 characters; four cards; "Who makes it" as a
 * text block ending with "Robert · Founder"; three questions whose answers carry their links in
 * Markdown; and a call to action to Contact us. The board's second, quiet "Start reading" link has
 * no field in a call to action, so it is left out (noted in the pull request).
 * What it adds: the page and one published version, live from 30 Nov 2026. Nothing else changes:
 * the public read is landing_page(), as for every other landing page.
 * Safe to run twice: a page that already exists keeps its own versions.
 * Who reads it: src/features/landing-pages (LandingPageScreen), linked from the footer.
 * Tests: supabase/tests/database/419-about-us-page.test.sql.
 */

/**
 * seed_information_page: adds one information landing page with a published version, unless a
 * page with that address already exists. Internal to this migration (dropped at the end); the same
 * steps as …_books_footer_apps_partners_pages.sql.
 * Inputs: page_slug (the address after /c/) and page_content (the theme and blocks).
 * Errors: raises check_violation when the content would not pass the publish checks, so a copy
 * mistake stops the migration instead of reaching the site.
 */
create function pg_temp.seed_information_page(page_slug text, page_content jsonb)
returns void
language plpgsql
as $$
declare
  new_page_id uuid;
  content_problems text[];
begin
  -- Step 1: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 2: the page itself, unless staff (or an earlier run) already made one at this address.
  insert into public.landing_pages (slug, page_type)
  values (page_slug, 'information')
  on conflict (slug) do nothing
  returning id into new_page_id;
  if new_page_id is null then
    return;
  end if;
  -- Step 3: one published version, live from the day the footer link arrives.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (new_page_id, page_content, 'published', date '2026-11-30', now());
end;
$$;

/* ---------- About us (/c/about) ---------- */

select pg_temp.seed_information_page('about', $json${"theme": "plum",
  "search": {"hidden": false,
    "ro": {"title": "Despre noi: un loc pentru scris și citit", "description": "Un site gratuit pentru povești, poezii, piese de teatru și non-ficțiune, unde drepturile rămân ale autorilor și moderează oamenii."},
    "en": {"title": "About us: a home for writing and reading", "description": "A free website for stories, poems, plays and non-fiction, where writers keep the rights and people moderate."}},
  "blocks": [
  {"id": "about-hero", "kind": "hero",
   "ro": {"title": "Un loc pentru scris și citit.", "intro": "{{productName}} este un site gratuit pentru povești, poezii, piese de teatru și non-ficțiune. Scriitorii publică pe capitole, cititorii îi urmăresc și discută, iar profesorii pot deschide un spațiu privat pentru o clasă."},
   "en": {"title": "A home for writing and reading.", "intro": "{{productName}} is a free website for stories, poems, plays and non-fiction. Writers share work chapter by chapter, readers follow along and talk about it, and teachers can open a private space for a class."}},
  {"id": "about-name", "kind": "text",
   "ro": {"heading": "Numele", "body": "Un {{productName}} e un ghem mic. Orice poveste începe ca un ghem de idei încâlcite; aici devine un fir pe care cineva îl poate urma."},
   "en": {"heading": "The name", "body": "A {{productName}} is a small ball of yarn in Romanian. Every story starts as a tangle of ideas; here it becomes a thread someone can follow."}},
  {"id": "about-values", "kind": "cards",
   "ro": {"heading": "Ce susține {{productName}}", "entries": [
     {"title": "Drepturile rămân ale autorilor", "body": "Fiecare poveste aparține celui care a scris-o. Poate fi descărcată sau ștearsă oricând."},
     {"title": "Fără reclame care urmăresc", "body": "Nimic nu-i urmărește pe cititori pe internet. Fără reclame în spațiile claselor sau pentru cei sub 16 ani."},
     {"title": "Moderare făcută de oameni", "body": "Fiecare raportare e citită de cineva din echipă. Membrii sub 18 ani au din start cele mai private setări."},
     {"title": "O bibliotecă din prima zi", "body": "Peste 1.000 de clasici din domeniul public, în 13 limbi, de citit gratuit alături de scrieri noi."}]},
   "en": {"heading": "What {{productName}} stands for", "entries": [
     {"title": "Writers keep the rights", "body": "Every story belongs to the person who wrote it. Download it or delete it at any time."},
     {"title": "No tracking ads", "body": "Nothing follows readers around the web. No ads at all in class spaces or for anyone under 16."},
     {"title": "People moderate, not bots", "body": "Every report is read by a person on the team. Members under 18 get the most private settings from the start."},
     {"title": "A library from day one", "body": "More than 1,000 public-domain classics in 13 languages, free to read beside new writing."}]}},
  {"id": "about-team", "kind": "text",
   "ro": {"heading": "Cine îl face", "body": "{{productName}} a fost fondat de Robert și e făcut de o echipă mică și independentă, modelată de oamenii care îl folosesc. Ideile și părerile membrilor ajung direct în ce construim mai departe.\n\nRobert · Fondator"},
   "en": {"heading": "Who makes it", "body": "{{productName}} was founded by Robert and is made by a small, independent team, shaped by the people who use it. Ideas and feedback from members go straight into what gets built next.\n\nRobert · Founder"}},
  {"id": "about-questions", "kind": "questions",
   "ro": {"heading": "Bine de știut", "items": [
     {"question": "E gratuit?", "answer": "Da. Scrisul, cititul și comentariile sunt gratuite."},
     {"question": "Cine se poate înscrie?", "answer": "Deocamdată, cei care au o invitație. Ceilalți se pot trece pe lista de așteptare.\n\n[Intră pe lista de așteptare](/sign-up)"},
     {"question": "Unde sunt regulile?", "answer": "Regulile comunității, termenii și nota de confidențialitate sunt în Centrul legal.\n\n[Deschide Centrul legal](/legal/terms)"}]},
   "en": {"heading": "Good to know", "items": [
     {"question": "Is it free?", "answer": "Yes. Writing, reading and commenting are free."},
     {"question": "Who can join?", "answer": "For now, people with an invitation. Everyone else can join the waiting list.\n\n[Join the waiting list](/sign-up)"},
     {"question": "Where are the rules?", "answer": "The community guidelines, terms and privacy notice are in the Legal centre.\n\n[Open the Legal centre](/legal/terms)"}]}},
  {"id": "about-contact", "kind": "call_to_action",
   "ro": {"heading": "Întrebări sau idei?", "body": "Fiecare mesaj e citit de un om și primește răspuns pe email.", "button_label": "Contactează-ne"},
   "en": {"heading": "Questions or ideas?", "body": "A person reads every message and replies by email.", "button_label": "Contact us"},
   "link": "/contact"}]}$json$::jsonb);

drop function pg_temp.seed_information_page(text, jsonb);
