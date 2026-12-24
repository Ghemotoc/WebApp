/*
 * Migration: the Help line about public bookshelves names the button "Public" (story S1-E4-15).
 *
 * Why: the choice under "Who sees it" was called "Anyone with the link", but such a bookshelf also
 * stands on the profile. The website and the apps now call it "Public", so Help says the same. The
 * line comes with the new button text, so Help never names a button that isn't there.
 * What it does: publishes a new version, from today, of the live Help page how-to-use-the-library
 *   in each of the ten languages. The version before it stays in the page's history, so staff can
 *   restore it.
 * What stays: only a line that is word for word the old one changes, so a line that staff changed
 *   keeps their words. Running the file twice adds nothing the second time.
 * What reads the result: published_help_pages() on the website and in the apps.
 * Tested in: supabase/tests/database/695-help-says-public-bookshelf.test.sql.
 */

/* ---------- 1. The old lines and the new ones ---------- */

-- One row is one whole line of one page in one language.
create temporary table help_line_changes (
  entry_key text not null,
  language_code text not null,
  old_line text not null,
  new_line text not null
);

insert into help_line_changes (entry_key, language_code, old_line, new_line) values
  ('how-to-use-the-library', 'en',
   $h$A new bookshelf is private. Open it and find **Who sees it**. **Only you** keeps it private. **Anyone with the link** shows its name, its stories and your username, and lists it on your profile.$h$,
   $h$A new bookshelf is private. Open it and find **Who sees it**. **Only you** keeps it private. **Public** shows its name, its stories and your username, and lists it on your profile.$h$),
  ('how-to-use-the-library', 'ro',
   $h$Un raft nou este privat. Deschide-l și găsește **Cine îl vede**. **Doar tu** îl ține privat. **Oricine are linkul** arată numele raftului, poveștile și numele tău de utilizator și îl pune pe profilul tău.$h$,
   $h$Un raft nou este privat. Deschide-l și găsește **Cine îl vede**. **Doar tu** îl ține privat. **Public** arată numele raftului, poveștile și numele tău de utilizator și îl pune pe profilul tău.$h$),
  ('how-to-use-the-library', 'sv',
   $h$En ny bokhylla är privat. Öppna den och gå till **Vem som ser den**. **Bara du** håller den privat. **Alla som har länken** visar hyllans namn, berättelserna och ditt användarnamn, och hyllan syns på din profil.$h$,
   $h$En ny bokhylla är privat. Öppna den och gå till **Vem som ser den**. **Bara du** håller den privat. **Offentlig** visar hyllans namn, berättelserna och ditt användarnamn, och hyllan syns på din profil.$h$),
  ('how-to-use-the-library', 'nb',
   $h$En ny bokhylle er privat. Åpne den og finn **Hvem ser den**. **Bare du** holder den privat. **Alle som har lenken** viser navnet på hylla, fortellingene og brukernavnet ditt, og hylla vises på profilen din.$h$,
   $h$En ny bokhylle er privat. Åpne den og finn **Hvem ser den**. **Bare du** holder den privat. **Offentlig** viser navnet på hylla, fortellingene og brukernavnet ditt, og hylla vises på profilen din.$h$),
  ('how-to-use-the-library', 'da',
   $h$En ny boghylde er privat. Åbn den, og find **Hvem ser den**. **Kun du** holder den privat. **Alle, der har linket** viser hyldens navn, dens fortællinger og dit brugernavn, og hylden vises på din profil.$h$,
   $h$En ny boghylde er privat. Åbn den, og find **Hvem ser den**. **Kun du** holder den privat. **Offentlig** viser hyldens navn, dens fortællinger og dit brugernavn, og hylden vises på din profil.$h$),
  ('how-to-use-the-library', 'de',
   $h$Ein neues Bücherregal ist privat. Öffne es und suche **Wer es sieht**. Mit **Nur du** bleibt es privat. Bei **Alle, die den Link haben** sind sein Name, seine Geschichten und dein Benutzername zu sehen, und es steht in deinem Profil.$h$,
   $h$Ein neues Bücherregal ist privat. Öffne es und suche **Wer es sieht**. Mit **Nur du** bleibt es privat. Bei **Öffentlich** sind sein Name, seine Geschichten und dein Benutzername zu sehen, und es steht in deinem Profil.$h$),
  ('how-to-use-the-library', 'fr',
   $h$Une nouvelle étagère est privée. Ouvre-la et trouve **Qui la voit**. **Toi seulement** la garde privée. **Toute personne qui a le lien** montre son nom, ses histoires et ton nom d’utilisateur, et l’affiche sur ton profil.$h$,
   $h$Une nouvelle étagère est privée. Ouvre-la et trouve **Qui la voit**. **Toi seulement** la garde privée. **Publique** montre son nom, ses histoires et ton nom d’utilisateur, et l’affiche sur ton profil.$h$),
  ('how-to-use-the-library', 'es',
   $h$Una estantería nueva es privada. Ábrela y busca **Quién la ve**. **Solo tú** la mantiene privada. **Cualquiera con el enlace** muestra su nombre, sus historias y tu nombre de usuario, y la incluye en tu perfil.$h$,
   $h$Una estantería nueva es privada. Ábrela y busca **Quién la ve**. **Solo tú** la mantiene privada. **Pública** muestra su nombre, sus historias y tu nombre de usuario, y la incluye en tu perfil.$h$),
  ('how-to-use-the-library', 'it',
   $h$Una nuova libreria è privata. Aprila e trova **Chi la vede**. **Solo tu** la tiene privata. **Chiunque abbia il link** mostra il suo nome, le sue storie e il tuo nome utente, e la fa comparire sul tuo profilo.$h$,
   $h$Una nuova libreria è privata. Aprila e trova **Chi la vede**. **Solo tu** la tiene privata. **Pubblica** mostra il suo nome, le sue storie e il tuo nome utente, e la fa comparire sul tuo profilo.$h$),
  ('how-to-use-the-library', 'pt',
   $h$Uma estante nova é privada. Abra a estante e encontre **Quem vê**. **Só você** a mantém privada. **Qualquer pessoa com o link** mostra o nome dela, as histórias e o seu nome de usuário, e ela aparece na lista do seu perfil.$h$,
   $h$Uma estante nova é privada. Abra a estante e encontre **Quem vê**. **Só você** a mantém privada. **Pública** mostra o nome dela, as histórias e o seu nome de usuário, e ela aparece na lista do seu perfil.$h$);

/* ---------- 2. A new version of each page whose lines change ---------- */

insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, '{body}', to_jsonb(new_page.body)),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('help_page') as live
cross join lateral (
  -- The page line by line, in order: the new line where the old one stood, the same line elsewhere.
  select string_agg(coalesce(changes.new_line, page_lines.line), E'\n' order by page_lines.place) as body
  from string_to_table(live.content ->> 'body', E'\n') with ordinality as page_lines (line, place)
  left join help_line_changes as changes
    on changes.entry_key = live.entry_key
    and changes.language_code = live.language_code
    and changes.old_line = page_lines.line
) as new_page
where new_page.body <> live.content ->> 'body';

drop table help_line_changes;
