-- Database test for the shorter words on the home page (story S1-E18-30; migration
-- 20270205101553_s1_e18_30_shorter_home_page_words).
-- What it proves: none of the long texts is left in any of the ten languages, and every page still
-- passes the checks that Publish runs, so staff can edit it without a fix first.
-- Who runs it: CI's database job. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

select is(
  (select live.content #>> '{storyParts,write,heading}' from public.cms_live_versions('home_page') as live
   where live.language_code = 'en' and live.market_code is null),
  'Write and share stories', 'the home page has its shorter words in en');
select is(
  (select live.content #>> '{storyParts,write,heading}' from public.cms_live_versions('home_page') as live
   where live.language_code = 'ro' and live.market_code is null),
  'Scrie și publică povești', 'the home page has its shorter words in ro');
select is(
  (select array_agg(live.language_code || ': ' || old_words.old_text)
   from public.cms_live_versions('home_page') as live
   join (values
      ('en', '{storyParts,write,heading}'::text[], 'Write and share your stories online'),
      ('ro', '{storyParts,write,heading}'::text[], 'Scrie și publică povești online'),
      ('sv', '{storyParts,write,heading}'::text[], 'Skriv och dela dina berättelser på nätet'),
      ('nb', '{storyParts,write,heading}'::text[], 'Skriv og del fortellingene dine på nett'),
      ('da', '{storyParts,write,heading}'::text[], 'Skriv og del dine fortællinger på nettet'),
      ('de', '{storyParts,write,heading}'::text[], 'Schreibe und teile deine Geschichten online'),
      ('fr', '{storyParts,write,heading}'::text[], 'Écris et partage tes histoires en ligne'),
      ('es', '{storyParts,write,heading}'::text[], 'Escribe y comparte tus historias en línea'),
      ('it', '{storyParts,write,heading}'::text[], 'Scrivi e condividi le tue storie online'),
      ('pt', '{storyParts,write,heading}'::text[], 'Escreva e compartilhe suas histórias online'),
      ('en', '{storyParts,write,button}'::text[], 'Keep it: join free'),
      ('ro', '{storyParts,write,button}'::text[], 'Păstrează textul: cont gratuit'),
      ('sv', '{storyParts,write,button}'::text[], 'Behåll texten: gå med gratis'),
      ('nb', '{storyParts,write,button}'::text[], 'Ta vare på den: bli med gratis'),
      ('da', '{storyParts,write,button}'::text[], 'Behold den: bliv medlem gratis'),
      ('de', '{storyParts,write,button}'::text[], 'Behalten: kostenlos beitreten'),
      ('fr', '{storyParts,write,button}'::text[], 'Garder : inscription gratuite'),
      ('es', '{storyParts,write,button}'::text[], 'Guárdalo: regístrate gratis'),
      ('it', '{storyParts,write,button}'::text[], 'Tienilo: iscriviti gratis'),
      ('pt', '{storyParts,write,button}'::text[], 'Guardar: criar conta grátis'),
      ('en', '{steps,items,2,title}'::text[], 'Read or write chapter one'),
      ('ro', '{steps,items,2,title}'::text[], 'Citește sau scrie primul capitol'),
      ('sv', '{steps,items,2,title}'::text[], 'Läs eller skriv kapitel ett'),
      ('nb', '{steps,items,2,title}'::text[], 'Les eller skriv kapittel én'),
      ('da', '{steps,items,2,title}'::text[], 'Læs eller skriv kapitel ét'),
      ('de', '{steps,items,2,title}'::text[], 'Kapitel eins lesen oder schreiben'),
      ('fr', '{steps,items,2,title}'::text[], 'Lire ou écrire un chapitre 1'),
      ('es', '{steps,items,2,title}'::text[], 'Lee o escribe el capítulo uno'),
      ('it', '{steps,items,2,title}'::text[], 'Leggi o scrivi il primo capitolo'),
      ('pt', '{steps,items,2,title}'::text[], 'Ler ou escrever o primeiro capítulo'),
      ('en', '{stay,cards,1,title}'::text[], 'Feedback on a single line'),
      ('sv', '{stay,cards,1,title}'::text[], 'Respons på en enda rad'),
      ('nb', '{stay,cards,1,title}'::text[], 'Respons på én enkelt linje'),
      ('da', '{stay,cards,1,title}'::text[], 'Respons på en enkelt linje'),
      ('de', '{stay,cards,1,title}'::text[], 'Feedback zu einer einzigen Zeile'),
      ('fr', '{stay,cards,1,title}'::text[], 'Un avis sur une seule phrase'),
      ('es', '{stay,cards,1,title}'::text[], 'Opiniones sobre una sola línea'),
      ('it', '{stay,cards,1,title}'::text[], 'Pareri su una sola riga'),
      ('pt', '{stay,cards,1,title}'::text[], 'Opiniões sobre uma só frase'),
      ('en', '{stay,cards,1,link}'::text[], 'How notes work'),
      ('ro', '{stay,cards,1,link}'::text[], 'Cum funcționează comentariile'),
      ('nb', '{stay,cards,1,link}'::text[], 'Slik fungerer kommentarene'),
      ('da', '{stay,cards,1,link}'::text[], 'Sådan fungerer kommentarer'),
      ('de', '{stay,cards,1,link}'::text[], 'So funktionieren Kommentare'),
      ('fr', '{stay,cards,1,link}'::text[], 'Découvrir les commentaires'),
      ('es', '{stay,cards,1,link}'::text[], 'Cómo funcionan los comentarios'),
      ('it', '{stay,cards,1,link}'::text[], 'Come funzionano i commenti'),
      ('pt', '{stay,cards,1,link}'::text[], 'Como funcionam os comentários'),
      ('en', '{closing,secondaryButton}'::text[], 'Read the writing guides'),
      ('ro', '{closing,secondaryButton}'::text[], 'Citește ghidurile de scris'),
      ('sv', '{closing,secondaryButton}'::text[], 'Läs skrivguiderna'),
      ('nb', '{closing,secondaryButton}'::text[], 'Les skriveguidene'),
      ('da', '{closing,secondaryButton}'::text[], 'Læs skriveguiderne'),
      ('de', '{closing,secondaryButton}'::text[], 'Schreibratgeber lesen'),
      ('fr', '{closing,secondaryButton}'::text[], 'Lire les guides d’écriture'),
      ('es', '{closing,secondaryButton}'::text[], 'Leer las guías de escritura'),
      ('it', '{closing,secondaryButton}'::text[], 'Leggi le guide di scrittura'),
      ('pt', '{closing,secondaryButton}'::text[], 'Ler os guias de escrita'),
      ('sv', '{closing,heading}'::text[], 'Alla berättelser är lite trassliga i början.'),
      ('nb', '{closing,heading}'::text[], 'Alle fortellinger er litt flokete i starten.'),
      ('da', '{closing,heading}'::text[], 'Alle fortællinger er lidt af et rod i starten.'),
      ('de', '{closing,heading}'::text[], 'Jede Geschichte beginnt als Knäuel.'),
      ('fr', '{closing,heading}'::text[], 'Toute histoire commence emmêlée.'),
      ('es', '{closing,heading}'::text[], 'Toda historia empieza enredada.'),
      ('it', '{closing,heading}'::text[], 'Ogni storia comincia ingarbugliata.'),
      ('pt', '{closing,heading}'::text[], 'Toda história começa emaranhada.'),
      ('en', '{steps,items,2,body}'::text[], 'Read one, or start one. Publish when ready.'),
      ('ro', '{steps,items,2,body}'::text[], 'Citește unul sau începe unul. Publici când e gata.'),
      ('sv', '{steps,items,2,body}'::text[], 'Läs ett, eller börja på ett eget. Publicera när du är redo.'),
      ('nb', '{steps,items,2,body}'::text[], 'Les ett, eller begynn på ditt eget. Publiser når du er klar.'),
      ('da', '{steps,items,2,body}'::text[], 'Læs et, eller begynd på dit eget. Publicer det, når du er klar.'),
      ('de', '{steps,items,2,body}'::text[], 'Lies eins oder fang selbst eins an. Veröffentliche, wenn du so weit bist.'),
      ('fr', '{steps,items,2,body}'::text[], 'Lis-en un, ou commence le tien. Publie quand c’est prêt.'),
      ('es', '{steps,items,2,body}'::text[], 'Lee uno o empieza uno. Publica cuando quieras.'),
      ('it', '{steps,items,2,body}'::text[], 'Leggine uno, o iniziane uno. Pubblica quando vuoi.'),
      ('pt', '{steps,items,2,body}'::text[], 'Leia um ou comece o seu. Publique quando estiver pronto.')
   ) as old_words (language_code, place, old_text) on old_words.language_code = live.language_code
   where live.content #>> old_words.place = old_words.old_text), null,
  'no long text is left in any language');
select is(
  (select array_agg(live.language_code) from public.cms_live_versions('home_page') as live
   where cardinality(public.cms_content_problems(live)) > 0), null,
  'every home page passes the checks Publish runs');

select * from finish();
rollback;
