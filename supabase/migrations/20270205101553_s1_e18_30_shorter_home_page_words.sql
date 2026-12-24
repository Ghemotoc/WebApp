/*
 * Migration: shorter words on the home page, in ten languages (story S1-E18-30; Robert, 24 Dec 2026,
 * 18:13 UTC).
 *
 * Why: on a phone, buttons and headings took two or three lines, so a reader could not see at once
 * what to press. The words come from the COPY thread, the other languages from LANGUAGES.
 * What it does: puts a new text in the place of an old one on the live home page, line by line. A
 *   seeded version (no staff author) is changed where it stands, as the earlier copy migrations did;
 *   a version that staff published stays in the page's history and a new one goes on top.
 * What stays: every line whose old text is no longer there, so words that staff chose stay theirs.
 *   Running the file twice changes nothing the second time.
 * Errors: raises check_violation when a page would no longer pass the checks that Publish runs.
 * What reads the result: website_content() for the home page (WebsiteHomePage).
 * Tested in: supabase/tests/database/696-shorter-home-page-words.test.sql.
 */

create temporary table shorter_words (language_code text, place text[], old_text text, new_text text);
insert into shorter_words (language_code, place, old_text, new_text) values
  ('en', '{storyParts,write,heading}'::text[],
    'Write and share your stories online',
    'Write and share stories'),
  ('ro', '{storyParts,write,heading}'::text[],
    'Scrie și publică povești online',
    'Scrie și publică povești'),
  ('sv', '{storyParts,write,heading}'::text[],
    'Skriv och dela dina berättelser på nätet',
    'Skriv och dela berättelser'),
  ('nb', '{storyParts,write,heading}'::text[],
    'Skriv og del fortellingene dine på nett',
    'Skriv og del fortellinger'),
  ('da', '{storyParts,write,heading}'::text[],
    'Skriv og del dine fortællinger på nettet',
    'Skriv og del fortællinger'),
  ('de', '{storyParts,write,heading}'::text[],
    'Schreibe und teile deine Geschichten online',
    'Schreibe und teile Geschichten'),
  ('fr', '{storyParts,write,heading}'::text[],
    'Écris et partage tes histoires en ligne',
    'Écris et partage des histoires'),
  ('es', '{storyParts,write,heading}'::text[],
    'Escribe y comparte tus historias en línea',
    'Escribe y comparte historias'),
  ('it', '{storyParts,write,heading}'::text[],
    'Scrivi e condividi le tue storie online',
    'Scrivi e condividi storie'),
  ('pt', '{storyParts,write,heading}'::text[],
    'Escreva e compartilhe suas histórias online',
    'Escreva e compartilhe histórias'),
  ('en', '{storyParts,write,button}'::text[],
    'Keep it: join free',
    'Join to keep it'),
  ('ro', '{storyParts,write,button}'::text[],
    'Păstrează textul: cont gratuit',
    'Înscrie-te și salvează'),
  ('sv', '{storyParts,write,button}'::text[],
    'Behåll texten: gå med gratis',
    'Gå med för att spara'),
  ('nb', '{storyParts,write,button}'::text[],
    'Ta vare på den: bli med gratis',
    'Bli med for å lagre'),
  ('da', '{storyParts,write,button}'::text[],
    'Behold den: bliv medlem gratis',
    'Bliv medlem og gem'),
  ('de', '{storyParts,write,button}'::text[],
    'Behalten: kostenlos beitreten',
    'Beitreten und behalten'),
  ('fr', '{storyParts,write,button}'::text[],
    'Garder : inscription gratuite',
    'S’inscrire et le garder'),
  ('es', '{storyParts,write,button}'::text[],
    'Guárdalo: regístrate gratis',
    'Regístrate y guárdalo'),
  ('it', '{storyParts,write,button}'::text[],
    'Tienilo: iscriviti gratis',
    'Iscriviti e tienilo'),
  ('pt', '{storyParts,write,button}'::text[],
    'Guardar: criar conta grátis',
    'Criar conta e guardar'),
  ('en', '{steps,items,2,title}'::text[],
    'Read or write chapter one',
    'Read or write'),
  ('ro', '{steps,items,2,title}'::text[],
    'Citește sau scrie primul capitol',
    'Citește sau scrie'),
  ('sv', '{steps,items,2,title}'::text[],
    'Läs eller skriv kapitel ett',
    'Läs eller skriv'),
  ('nb', '{steps,items,2,title}'::text[],
    'Les eller skriv kapittel én',
    'Les eller skriv'),
  ('da', '{steps,items,2,title}'::text[],
    'Læs eller skriv kapitel ét',
    'Læs eller skriv'),
  ('de', '{steps,items,2,title}'::text[],
    'Kapitel eins lesen oder schreiben',
    'Lesen oder schreiben'),
  ('fr', '{steps,items,2,title}'::text[],
    'Lire ou écrire un chapitre 1',
    'Lire ou écrire'),
  ('es', '{steps,items,2,title}'::text[],
    'Lee o escribe el capítulo uno',
    'Lee o escribe'),
  ('it', '{steps,items,2,title}'::text[],
    'Leggi o scrivi il primo capitolo',
    'Leggi o scrivi'),
  ('pt', '{steps,items,2,title}'::text[],
    'Ler ou escrever o primeiro capítulo',
    'Ler ou escrever'),
  ('en', '{stay,cards,1,title}'::text[],
    'Feedback on a single line',
    'Feedback line by line'),
  ('sv', '{stay,cards,1,title}'::text[],
    'Respons på en enda rad',
    'Respons rad för rad'),
  ('nb', '{stay,cards,1,title}'::text[],
    'Respons på én enkelt linje',
    'Respons linje for linje'),
  ('da', '{stay,cards,1,title}'::text[],
    'Respons på en enkelt linje',
    'Respons linje for linje'),
  ('de', '{stay,cards,1,title}'::text[],
    'Feedback zu einer einzigen Zeile',
    'Feedback Zeile für Zeile'),
  ('fr', '{stay,cards,1,title}'::text[],
    'Un avis sur une seule phrase',
    'Des avis ligne par ligne'),
  ('es', '{stay,cards,1,title}'::text[],
    'Opiniones sobre una sola línea',
    'Opiniones línea por línea'),
  ('it', '{stay,cards,1,title}'::text[],
    'Pareri su una sola riga',
    'Pareri riga per riga'),
  ('pt', '{stay,cards,1,title}'::text[],
    'Opiniões sobre uma só frase',
    'Opiniões linha por linha'),
  ('en', '{stay,cards,1,link}'::text[],
    'How notes work',
    'About notes'),
  ('ro', '{stay,cards,1,link}'::text[],
    'Cum funcționează comentariile',
    'Despre comentarii'),
  ('nb', '{stay,cards,1,link}'::text[],
    'Slik fungerer kommentarene',
    'Om kommentarer'),
  ('da', '{stay,cards,1,link}'::text[],
    'Sådan fungerer kommentarer',
    'Om kommentarer'),
  ('de', '{stay,cards,1,link}'::text[],
    'So funktionieren Kommentare',
    'Über Kommentare'),
  ('fr', '{stay,cards,1,link}'::text[],
    'Découvrir les commentaires',
    'Les commentaires'),
  ('es', '{stay,cards,1,link}'::text[],
    'Cómo funcionan los comentarios',
    'Sobre los comentarios'),
  ('it', '{stay,cards,1,link}'::text[],
    'Come funzionano i commenti',
    'Scopri i commenti'),
  ('pt', '{stay,cards,1,link}'::text[],
    'Como funcionam os comentários',
    'Sobre os comentários'),
  ('en', '{closing,secondaryButton}'::text[],
    'Read the writing guides',
    'Writing guides'),
  ('ro', '{closing,secondaryButton}'::text[],
    'Citește ghidurile de scris',
    'Ghiduri de scris'),
  ('sv', '{closing,secondaryButton}'::text[],
    'Läs skrivguiderna',
    'Skrivguider'),
  ('nb', '{closing,secondaryButton}'::text[],
    'Les skriveguidene',
    'Skriveguider'),
  ('da', '{closing,secondaryButton}'::text[],
    'Læs skriveguiderne',
    'Skriveguider'),
  ('de', '{closing,secondaryButton}'::text[],
    'Schreibratgeber lesen',
    'Schreibratgeber'),
  ('fr', '{closing,secondaryButton}'::text[],
    'Lire les guides d’écriture',
    'Guides d’écriture'),
  ('es', '{closing,secondaryButton}'::text[],
    'Leer las guías de escritura',
    'Guías de escritura'),
  ('it', '{closing,secondaryButton}'::text[],
    'Leggi le guide di scrittura',
    'Guide di scrittura'),
  ('pt', '{closing,secondaryButton}'::text[],
    'Ler os guias de escrita',
    'Guias de escrita'),
  ('sv', '{closing,heading}'::text[],
    'Alla berättelser är lite trassliga i början.',
    'Alla berättelser börjar trassligt.'),
  ('nb', '{closing,heading}'::text[],
    'Alle fortellinger er litt flokete i starten.',
    'Alle fortellinger begynner flokete.'),
  ('da', '{closing,heading}'::text[],
    'Alle fortællinger er lidt af et rod i starten.',
    'Alle fortællinger begynder rodet.'),
  ('de', '{closing,heading}'::text[],
    'Jede Geschichte beginnt als Knäuel.',
    'Am Anfang ist alles ein Knäuel.'),
  ('fr', '{closing,heading}'::text[],
    'Toute histoire commence emmêlée.',
    'Au début, tout s’emmêle.'),
  ('es', '{closing,heading}'::text[],
    'Toda historia empieza enredada.',
    'Al principio, todo se enreda.'),
  ('it', '{closing,heading}'::text[],
    'Ogni storia comincia ingarbugliata.',
    'All’inizio è un groviglio.'),
  ('pt', '{closing,heading}'::text[],
    'Toda história começa emaranhada.',
    'No começo, tudo é um nó.'),
  ('en', '{steps,items,2,body}'::text[],
    'Read one, or start one. Publish when ready.',
    'Read a chapter, or start one. Publish when ready.'),
  ('ro', '{steps,items,2,body}'::text[],
    'Citește unul sau începe unul. Publici când e gata.',
    'Citește un capitol sau începe unul. Publici când e gata.'),
  ('sv', '{steps,items,2,body}'::text[],
    'Läs ett, eller börja på ett eget. Publicera när du är redo.',
    'Läs ett kapitel, eller börja på ett eget. Publicera när du är redo.'),
  ('nb', '{steps,items,2,body}'::text[],
    'Les ett, eller begynn på ditt eget. Publiser når du er klar.',
    'Les et kapittel, eller begynn på ditt eget. Publiser når du er klar.'),
  ('da', '{steps,items,2,body}'::text[],
    'Læs et, eller begynd på dit eget. Publicer det, når du er klar.',
    'Læs et kapitel, eller begynd på dit eget. Publicer det, når du er klar.'),
  ('de', '{steps,items,2,body}'::text[],
    'Lies eins oder fang selbst eins an. Veröffentliche, wenn du so weit bist.',
    'Lies ein Kapitel oder fang selbst eins an. Veröffentliche, wenn du so weit bist.'),
  ('fr', '{steps,items,2,body}'::text[],
    'Lis-en un, ou commence le tien. Publie quand c’est prêt.',
    'Lis un chapitre, ou commence le tien. Publie quand c’est prêt.'),
  ('es', '{steps,items,2,body}'::text[],
    'Lee uno o empieza uno. Publica cuando quieras.',
    'Lee un capítulo o empieza uno. Publica cuando quieras.'),
  ('it', '{steps,items,2,body}'::text[],
    'Leggine uno, o iniziane uno. Pubblica quando vuoi.',
    'Leggi un capitolo, o iniziane uno. Pubblica quando vuoi.'),
  ('pt', '{steps,items,2,body}'::text[],
    'Leia um ou comece o seu. Publique quando estiver pronto.',
    'Leia um capítulo ou comece o seu. Publique quando estiver tudo pronto.');

do $$
declare
  live_row public.cms_versions;
  words record;
  new_content jsonb;
  content_problems text[];
begin
  for live_row in select * from public.cms_live_versions('home_page') loop
    -- Step 1: each line that still has its old text gets the new one.
    new_content := live_row.content;
    for words in
      select * from shorter_words where shorter_words.language_code = live_row.language_code
    loop
      if new_content #>> words.place = words.old_text then
        new_content := jsonb_set(new_content, words.place, to_jsonb(words.new_text));
      end if;
    end loop;
    if new_content = live_row.content then
      continue;
    end if;
    -- Step 2: the page is saved, in place or as a new version on top of a staff one.
    if live_row.user_id is null then
      update public.cms_versions set content = new_content where id = live_row.id;
    else
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (live_row.content_kind, live_row.entry_key, live_row.market_code,
        live_row.language_code, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
    -- Step 3: the same checks as Publish; a problem stops the release.
    select public.cms_content_problems(live) into content_problems
    from public.cms_live_versions('home_page') as live
    where live.language_code = live_row.language_code
      and live.market_code is not distinct from live_row.market_code;
    if cardinality(content_problems) > 0 then
      raise exception 'The home page in % has problems: %', live_row.language_code, content_problems
        using errcode = 'check_violation';
    end if;
  end loop;
end;
$$;

drop table shorter_words;
