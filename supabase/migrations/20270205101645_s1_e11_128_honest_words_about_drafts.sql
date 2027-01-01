/*
 * Migration: honest words about who can see a draft (S1-E11-128; epic S1-E11).
 *
 * Why: the moderation team can open a draft or a closed story when a report or a safety case needs it, so
 * "private" and "only you" promise too much. Laura (LEGAL), 31 Dec 2026: say "Other members can't see a
 * draft." The words in ten languages are by Robin (LANGUAGES); Laura read the statement of reasons.
 * What it does:
 *   1. /c/write, the card about the profile: a new version from today;
 *   2. three Help pages (getting-started, how-to-start-a-story, how-to-story-atlas): new versions;
 *   3. the statement of reasons for closed Adult work: a new first sentence, and eight more languages;
 *   4. the subjects of Contact us tickets: eight more languages.
 * What stays: only a line that is word for word the old one changes, so words that staff changed stay. The
 *   version before stays in the history. Statements already sent stay as they are. Running the file twice
 *   adds nothing.
 * What reads the result: landing_page(), website_content(), adult_work_closed_words() and
 *   contact_topic_subject(). The same words in the interface are in src/locales/.
 * Tested in: supabase/tests/database/747-honest-words-about-drafts.test.sql.
 */

-- One row is one phrase on one page, in one language.
create temporary table draft_lines (
  page_kind text not null,
  page_key text not null,
  language_code text not null,
  old_words text not null,
  new_words text not null
);

insert into draft_lines (page_kind, page_key, language_code, old_words, new_words) values
  ('landing_page', 'write', 'en',
   $t$Drafts stay private.$t$,
   $t$Other members can't see a draft.$t$),
  ('landing_page', 'write', 'ro',
   $t$Ciornele rămân private.$t$,
   $t$Ceilalți membri nu pot vedea o ciornă.$t$),
  ('landing_page', 'write', 'sv',
   $t$Utkasten är privata.$t$,
   $t$Andra medlemmar kan inte se ett utkast.$t$),
  ('landing_page', 'write', 'nb',
   $t$Utkastene er private.$t$,
   $t$Andre medlemmer kan ikke se et utkast.$t$),
  ('landing_page', 'write', 'da',
   $t$Kladderne er private.$t$,
   $t$Andre medlemmer kan ikke se en kladde.$t$),
  ('landing_page', 'write', 'de',
   $t$Entwürfe bleiben privat.$t$,
   $t$Andere Mitglieder können einen Entwurf nicht sehen.$t$),
  ('landing_page', 'write', 'fr',
   $t$Les brouillons restent privés.$t$,
   $t$Les autres membres ne peuvent pas voir un brouillon.$t$),
  ('landing_page', 'write', 'es',
   $t$Los borradores son privados.$t$,
   $t$Los demás miembros no pueden ver un borrador.$t$),
  ('landing_page', 'write', 'it',
   $t$Le bozze restano private.$t$,
   $t$Gli altri membri non possono vedere una bozza.$t$),
  ('landing_page', 'write', 'pt',
   $t$Os rascunhos são privados.$t$,
   $t$Outros membros não podem ver um rascunho.$t$),
  ('help_page', 'getting-started', 'en',
   $t$3. Write chapter one. The draft saves as you type and stays private until published.$t$,
   $t$3. Write chapter one. The draft saves as you type, and other members can't see it until it's published.$t$),
  ('help_page', 'getting-started', 'ro',
   $t$3. Scrie primul capitol. Ciorna se salvează pe măsură ce scrii și rămâne privată până o publici.$t$,
   $t$3. Scrie primul capitol. Ciorna se salvează pe măsură ce scrii, iar ceilalți membri nu o văd până nu o publici.$t$),
  ('help_page', 'getting-started', 'sv',
   $t$3. Skriv kapitel ett. Utkastet sparas medan du skriver och är privat tills du publicerar.$t$,
   $t$3. Skriv kapitel ett. Utkastet sparas medan du skriver, och andra medlemmar kan inte se det förrän det publiceras.$t$),
  ('help_page', 'getting-started', 'nb',
   $t$3. Skriv kapittel én. Utkastet lagres mens du skriver, og er privat til du publiserer.$t$,
   $t$3. Skriv kapittel én. Utkastet lagres mens du skriver, og andre medlemmer kan ikke se det før du publiserer.$t$),
  ('help_page', 'getting-started', 'da',
   $t$3. Skriv kapitel et. Kladden bliver gemt, mens du skriver, og er privat, indtil du publicerer.$t$,
   $t$3. Skriv kapitel et. Kladden bliver gemt, mens du skriver, og andre medlemmer kan ikke se den, før du publicerer.$t$),
  ('help_page', 'getting-started', 'de',
   $t$3. Schreib das erste Kapitel. Der Entwurf wird beim Tippen gespeichert und bleibt privat, bis du ihn veröffentlichst.$t$,
   $t$3. Schreib das erste Kapitel. Der Entwurf wird beim Tippen gespeichert, und andere Mitglieder sehen ihn erst, wenn du ihn veröffentlichst.$t$),
  ('help_page', 'getting-started', 'fr',
   $t$3. Écris le chapitre 1. Le brouillon s’enregistre pendant que tu écris et reste privé jusqu’à la publication.$t$,
   $t$3. Écris le chapitre 1. Le brouillon s’enregistre pendant que tu écris, et les autres membres ne peuvent pas le voir avant sa publication.$t$),
  ('help_page', 'getting-started', 'es',
   $t$3. Escribe el capítulo uno. El borrador se guarda mientras escribes y es privado hasta que lo publicas.$t$,
   $t$3. Escribe el capítulo uno. El borrador se guarda mientras escribes y los demás miembros no pueden verlo hasta que lo publicas.$t$),
  ('help_page', 'getting-started', 'it',
   $t$3. Scrivi il primo capitolo. La bozza si salva mentre scrivi e resta privata finché non la pubblichi.$t$,
   $t$3. Scrivi il primo capitolo. La bozza si salva mentre scrivi e gli altri membri non possono vederla finché non la pubblichi.$t$),
  ('help_page', 'getting-started', 'pt',
   $t$3. Escreva o capítulo um. O rascunho é salvo enquanto você digita e continua privado até você publicar.$t$,
   $t$3. Escreva o capítulo um. O rascunho é salvo enquanto você digita, e outros membros não podem vê-lo até você publicar.$t$),
  ('help_page', 'how-to-start-a-story', 'en',
   $t$A story starts as a private draft, hidden until a chapter is published.$t$,
   $t$A story starts as a draft, and other members can't see it until a chapter is published.$t$),
  ('help_page', 'how-to-start-a-story', 'ro',
   $t$O poveste începe ca ciornă privată, ascunsă până publici un capitol.$t$,
   $t$O poveste începe ca ciornă, iar ceilalți membri nu o văd până nu publici un capitol.$t$),
  ('help_page', 'how-to-start-a-story', 'sv',
   $t$En berättelse börjar som ett privat utkast och är dold tills ett kapitel är publicerat.$t$,
   $t$En berättelse börjar som ett utkast, och andra medlemmar kan inte se den förrän ett kapitel är publicerat.$t$),
  ('help_page', 'how-to-start-a-story', 'nb',
   $t$En fortelling begynner som et privat utkast. Den er skjult til et kapittel er publisert.$t$,
   $t$En fortelling begynner som et utkast, og andre medlemmer kan ikke se den før et kapittel er publisert.$t$),
  ('help_page', 'how-to-start-a-story', 'da',
   $t$En fortælling begynder som en privat kladde, der er skjult, indtil et kapitel er publiceret.$t$,
   $t$En fortælling begynder som en kladde, og andre medlemmer kan ikke se den, før et kapitel er publiceret.$t$),
  ('help_page', 'how-to-start-a-story', 'de',
   $t$Eine Geschichte beginnt als privater Entwurf und bleibt verborgen, bis ein Kapitel veröffentlicht ist.$t$,
   $t$Eine Geschichte beginnt als Entwurf, und andere Mitglieder sehen sie erst, wenn ein Kapitel veröffentlicht ist.$t$),
  ('help_page', 'how-to-start-a-story', 'fr',
   $t$Une histoire commence comme un brouillon privé, caché tant qu’aucun chapitre n’est publié.$t$,
   $t$Une histoire commence comme un brouillon, et les autres membres ne peuvent pas la voir tant qu’aucun chapitre n’est publié.$t$),
  ('help_page', 'how-to-start-a-story', 'es',
   $t$Una historia empieza como un borrador privado, oculto hasta que se publica un capítulo.$t$,
   $t$Una historia empieza como un borrador y los demás miembros no pueden verla hasta que se publica un capítulo.$t$),
  ('help_page', 'how-to-start-a-story', 'it',
   $t$Una storia nasce come bozza privata, nascosta finché non pubblichi un capitolo.$t$,
   $t$Una storia nasce come bozza e gli altri membri non possono vederla finché non pubblichi un capitolo.$t$),
  ('help_page', 'how-to-start-a-story', 'pt',
   $t$Uma história começa como rascunho privado, oculto até um capítulo ser publicado.$t$,
   $t$Uma história começa como rascunho, e outros membros não podem vê-la até um capítulo ser publicado.$t$),
  ('help_page', 'how-to-story-atlas', 'en',
   $t$Story Atlas keeps each story's plan beside its chapters. Only you see it.$t$,
   $t$Story Atlas keeps each story's plan beside its chapters. Other members can't see it.$t$),
  ('help_page', 'how-to-story-atlas', 'ro',
   $t$Story Atlas (Atlasul poveștii) ține planul fiecărei povești lângă capitolele ei. Doar tu îl vezi.$t$,
   $t$Story Atlas (Atlasul poveștii) ține planul fiecărei povești lângă capitolele ei. Ceilalți membri nu îl văd.$t$),
  ('help_page', 'how-to-story-atlas', 'sv',
   $t$I Story Atlas ligger planen för varje berättelse bredvid kapitlen. Bara du ser den.$t$,
   $t$I Story Atlas ligger planen för varje berättelse bredvid kapitlen. Andra medlemmar kan inte se den.$t$),
  ('help_page', 'how-to-story-atlas', 'nb',
   $t$Story Atlas holder planen for hver fortelling ved siden av kapitlene. Bare du ser den.$t$,
   $t$Story Atlas holder planen for hver fortelling ved siden av kapitlene. Andre medlemmer kan ikke se den.$t$),
  ('help_page', 'how-to-story-atlas', 'da',
   $t$Story Atlas samler planen for hver fortælling ved siden af kapitlerne. Kun du ser den.$t$,
   $t$Story Atlas samler planen for hver fortælling ved siden af kapitlerne. Andre medlemmer kan ikke se den.$t$),
  ('help_page', 'how-to-story-atlas', 'de',
   $t$Im Story Atlas liegt der Plan jeder Geschichte neben ihren Kapiteln. Nur du siehst ihn.$t$,
   $t$Im Story Atlas liegt der Plan jeder Geschichte neben ihren Kapiteln. Andere Mitglieder können ihn nicht sehen.$t$),
  ('help_page', 'how-to-story-atlas', 'fr',
   $t$Story Atlas garde le plan de chaque histoire à côté de ses chapitres. Personne d’autre ne le voit.$t$,
   $t$Story Atlas garde le plan de chaque histoire à côté de ses chapitres. Les autres membres ne peuvent pas le voir.$t$),
  ('help_page', 'how-to-story-atlas', 'es',
   $t$Story Atlas guarda el plan de cada historia junto a sus capítulos. Solo lo ves tú.$t$,
   $t$Story Atlas guarda el plan de cada historia junto a sus capítulos. Los demás miembros no pueden verlo.$t$),
  ('help_page', 'how-to-story-atlas', 'it',
   $t$Story Atlas tiene il piano di ogni storia accanto ai suoi capitoli. Lo vedi solo tu.$t$,
   $t$Story Atlas tiene il piano di ogni storia accanto ai suoi capitoli. Gli altri membri non possono vederlo.$t$),
  ('help_page', 'how-to-story-atlas', 'pt',
   $t$O Story Atlas guarda o plano de cada história ao lado dos capítulos. Só você vê.$t$,
   $t$O Story Atlas guarda o plano de cada história ao lado dos capítulos. Outros membros não podem ver.$t$);


/* ---------- 1. The card on /c/write ---------- */

do $migration$
declare
  page_id uuid;
  old_content jsonb;
  new_content jsonb;
  change record;
  text_path text[];
  content_problems text[];
begin
  select pages.id, live.content into page_id, old_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'write';
  new_content := old_content;

  -- Step 1: the new words stand where the old ones stood, the rest of the card stays.
  for change in
    select draft_lines.*, (blocks.position - 1)::text as block_place
    from draft_lines
    join jsonb_array_elements(old_content -> 'blocks') with ordinality as blocks (block, position)
      on blocks.block ->> 'id' = 'write-cards'
    where draft_lines.page_kind = 'landing_page'
  loop
    text_path := array['blocks', change.block_place, change.language_code, 'cards'];
    if strpos(new_content #>> text_path, change.old_words) > 0 then
      new_content := jsonb_set(new_content, text_path,
        to_jsonb(replace(new_content #>> text_path, change.old_words, change.new_words)));
    end if;
  end loop;

  -- Step 2: a new version from today, after the same checks as Publish in the editor.
  if new_content is distinct from old_content then
    content_problems := public.landing_page_problems('information', new_content);
    if cardinality(content_problems) > 0 then
      raise exception 'The page write has problems: %', content_problems using errcode = 'check_violation';
    end if;
    insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
    values (page_id, new_content, 'published', public.romania_today(), clock_timestamp());
  end if;
end;
$migration$;


/* ---------- 2. Three Help pages ---------- */

-- A new version with the same first day, for the text visitors read now and for any text that waits for
-- its day. A text that staff changed or took down stays as it is (the same rule as S1-E11-120).
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, show_until, published_at)
select shown.content_kind, shown.entry_key, shown.market_code, shown.language_code,
  jsonb_set(shown.content, '{body}',
    to_jsonb(replace(shown.content ->> 'body', draft_lines.old_words, draft_lines.new_words))),
  'published', shown.show_from, shown.show_until, clock_timestamp()
from draft_lines
cross join lateral (
  -- The newest text of each first day, from the one that shows today on.
  select distinct on (versions.show_from) versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'help_page' and versions.entry_key = draft_lines.page_key
    and versions.language_code = draft_lines.language_code and versions.market_code is null
    and versions.status = 'published'
    and versions.show_from >= coalesce((
      select max(started.show_from) from public.cms_versions as started
      where started.content_kind = 'help_page' and started.entry_key = draft_lines.page_key
        and started.language_code = draft_lines.language_code and started.market_code is null
        and started.status = 'published' and started.show_from <= public.romania_today()), '-infinity')
  order by versions.show_from, versions.published_at desc
) as shown
where draft_lines.page_kind = 'help_page' and shown.user_id is null and not shown.is_removal
  and strpos(shown.content ->> 'body', draft_lines.old_words) > 0;

drop table draft_lines;


/* ---------- 3. The statement of reasons for closed Adult work ---------- */

-- Only the first sentence is new in English and Romanian (DSA art. 17; ADULT-18b). Laura approved each
-- language. A language without words got the English ones until now.
update public.settings
set value = value
  || jsonb_build_object('en', $t${"chapter": "Readers can't see this chapter now. It is rated 18+ (Adult), and only members of 18 and over can publish Adult chapters (Terms, Ratings). The site did this automatically, from the date of birth or the age check on the account. Nothing was deleted. To share the chapter again, change what makes it Adult and then its rating. If this is wrong, you can appeal for six months.", "story": "Readers can't see this story now. It is rated 18+ (Adult), and only members of 18 and over can publish Adult stories (Terms, Ratings). The site did this automatically, from the date of birth or the age check on the account. Nothing was deleted. To share the story again, change what makes it Adult and then its rating. If this is wrong, you can appeal for six months."}$t$::jsonb)
  || jsonb_build_object('ro', $t${"chapter": "Cititorii nu mai pot vedea capitolul acesta. E clasificat 18+ (Adulți), iar astfel de capitole pot publica doar membrii de la 18 ani în sus (Termeni, Clasificări). Site-ul a făcut asta automat, după data nașterii sau verificarea vârstei din cont. Nu s-a șters nimic. Ca să-l distribui din nou, schimbă ce îl face pentru Adulți, apoi clasificarea. Dacă e o greșeală, poți contesta timp de șase luni.", "story": "Cititorii nu mai pot vedea povestea aceasta. E clasificată 18+ (Adulți), iar astfel de povești pot publica doar membrii de la 18 ani în sus (Termeni, Clasificări). Site-ul a făcut asta automat, după data nașterii sau verificarea vârstei din cont. Nu s-a șters nimic. Ca s-o distribui din nou, schimbă ce o face pentru Adulți, apoi clasificarea. Dacă e o greșeală, poți contesta timp de șase luni."}$t$::jsonb)
  || jsonb_build_object('sv', $t${"chapter": "Läsarna kan inte se det här kapitlet just nu. Det har åldersgränsen 18+ (Vuxna), och bara medlemmar som är 18 år eller äldre kan publicera sådana kapitel (Användarvillkor, Åldersgränser). Sajten gjorde detta automatiskt, utifrån födelsedatumet eller ålderskontrollen på kontot. Inget har raderats. Om du vill dela kapitlet igen ändrar du det som gör att det behöver åldersgränsen Vuxna och sedan själva åldersgränsen. Om det här är fel kan du överklaga i sex månader.", "story": "Läsarna kan inte se den här berättelsen just nu. Den har åldersgränsen 18+ (Vuxna), och bara medlemmar som är 18 år eller äldre kan publicera sådana berättelser (Användarvillkor, Åldersgränser). Sajten gjorde detta automatiskt, utifrån födelsedatumet eller ålderskontrollen på kontot. Inget har raderats. Om du vill dela berättelsen igen ändrar du det som gör att den behöver åldersgränsen Vuxna och sedan själva åldersgränsen. Om det här är fel kan du överklaga i sex månader."}$t$::jsonb)
  || jsonb_build_object('nb', $t${"chapter": "Leserne kan ikke se dette kapittelet nå. Det har aldersgrensen 18+ (Voksne), og bare medlemmer som er 18 år eller eldre, kan publisere slike kapitler (Vilkår, Aldersgrenser). Nettstedet gjorde dette automatisk, ut fra fødselsdatoen eller alderskontrollen på kontoen. Ingenting er slettet. Vil du dele kapittelet igjen, endrer du det som gjør at det trenger aldersgrensen Voksne, og deretter selve aldersgrensen. Hvis dette er feil, kan du klage i seks måneder.", "story": "Leserne kan ikke se denne fortellingen nå. Den har aldersgrensen 18+ (Voksne), og bare medlemmer som er 18 år eller eldre, kan publisere slike fortellinger (Vilkår, Aldersgrenser). Nettstedet gjorde dette automatisk, ut fra fødselsdatoen eller alderskontrollen på kontoen. Ingenting er slettet. Vil du dele fortellingen igjen, endrer du det som gjør at den trenger aldersgrensen Voksne, og deretter selve aldersgrensen. Hvis dette er feil, kan du klage i seks måneder."}$t$::jsonb)
  || jsonb_build_object('da', $t${"chapter": "Læserne kan ikke se dette kapitel lige nu. Det har aldersgrænsen 18+ (Voksne), og kun medlemmer på 18 år og derover kan publicere den slags kapitler (Vilkår, Aldersgrænser). Webstedet gjorde det automatisk ud fra fødselsdatoen eller alderskontrollen på kontoen. Intet er slettet. Hvis du vil dele kapitlet igen, skal du ændre det, der gør, at det har brug for aldersgrænsen Voksne, og derefter selve aldersgrænsen. Hvis det er en fejl, kan du klage i seks måneder.", "story": "Læserne kan ikke se denne fortælling lige nu. Den har aldersgrænsen 18+ (Voksne), og kun medlemmer på 18 år og derover kan publicere den slags fortællinger (Vilkår, Aldersgrænser). Webstedet gjorde det automatisk ud fra fødselsdatoen eller alderskontrollen på kontoen. Intet er slettet. Hvis du vil dele fortællingen igen, skal du ændre det, der gør, at den har brug for aldersgrænsen Voksne, og derefter selve aldersgrænsen. Hvis det er en fejl, kan du klage i seks måneder."}$t$::jsonb)
  || jsonb_build_object('de', $t${"chapter": "Lesende können dieses Kapitel zurzeit nicht sehen. Es hat die Altersfreigabe 18+ (Erwachsene), und nur Mitglieder ab 18 können solche Kapitel veröffentlichen (Nutzungsbedingungen, Altersfreigaben). Das hat die Website automatisch gemacht, anhand des Geburtsdatums oder der Altersprüfung im Konto. Es wurde nichts gelöscht. Um das Kapitel wieder zu teilen, ändere zuerst, was die Freigabe „Erwachsene“ nötig macht, und dann die Altersfreigabe. Wenn das falsch ist, kannst du sechs Monate lang Beschwerde einlegen.", "story": "Lesende können diese Geschichte zurzeit nicht sehen. Sie hat die Altersfreigabe 18+ (Erwachsene), und nur Mitglieder ab 18 können solche Geschichten veröffentlichen (Nutzungsbedingungen, Altersfreigaben). Das hat die Website automatisch gemacht, anhand des Geburtsdatums oder der Altersprüfung im Konto. Es wurde nichts gelöscht. Um die Geschichte wieder zu teilen, ändere zuerst, was die Freigabe „Erwachsene“ nötig macht, und dann die Altersfreigabe. Wenn das falsch ist, kannst du sechs Monate lang Beschwerde einlegen."}$t$::jsonb)
  || jsonb_build_object('fr', $t${"chapter": "Le public ne peut pas voir ce chapitre pour le moment. Il est classé 18+ (Adultes), et seuls les membres de 18 ans et plus peuvent publier des chapitres Adultes (Conditions d’utilisation, Classification). Le site l’a fait automatiquement, d’après la date de naissance ou la vérification de l’âge du compte. Rien n’a été supprimé. Pour partager à nouveau le chapitre, change ce qui justifie la classification Adultes, puis la classification elle-même. Si c’est une erreur, tu peux contester cette décision pendant six mois.", "story": "Le public ne peut pas voir cette histoire pour le moment. Elle est classée 18+ (Adultes), et seuls les membres de 18 ans et plus peuvent publier des histoires Adultes (Conditions d’utilisation, Classification). Le site l’a fait automatiquement, d’après la date de naissance ou la vérification de l’âge du compte. Rien n’a été supprimé. Pour partager à nouveau l’histoire, change ce qui justifie la classification Adultes, puis la classification elle-même. Si c’est une erreur, tu peux contester cette décision pendant six mois."}$t$::jsonb)
  || jsonb_build_object('es', $t${"chapter": "Los lectores no pueden ver este capítulo por ahora. Tiene la clasificación 18+ (Adultos), y solo los miembros de 18 años o más pueden publicar capítulos para Adultos (Condiciones de uso, Clasificaciones). El sitio lo hizo de forma automática, a partir de la fecha de nacimiento o de la verificación de edad de la cuenta. No se eliminó nada. Para volver a compartir el capítulo, cambia lo que lo hace para Adultos y después su clasificación. Si es un error, puedes reclamar durante seis meses.", "story": "Los lectores no pueden ver esta historia por ahora. Tiene la clasificación 18+ (Adultos), y solo los miembros de 18 años o más pueden publicar historias para Adultos (Condiciones de uso, Clasificaciones). El sitio lo hizo de forma automática, a partir de la fecha de nacimiento o de la verificación de edad de la cuenta. No se eliminó nada. Para volver a compartir la historia, cambia lo que la hace para Adultos y después su clasificación. Si es un error, puedes reclamar durante seis meses."}$t$::jsonb)
  || jsonb_build_object('it', $t${"chapter": "Al momento i lettori non possono vedere questo capitolo. Ha la classificazione 18+ (Adulti), e solo i membri dai 18 anni in su possono pubblicare capitoli Adulti (Condizioni d’uso, Classificazioni). Il sito lo ha fatto in automatico, in base alla data di nascita o alla verifica dell’età dell’account. Non è stato eliminato niente. Per condividere di nuovo il capitolo, cambia quello che richiede la classificazione Adulti e poi la classificazione stessa. Se è un errore, puoi presentare un reclamo entro sei mesi.", "story": "Al momento i lettori non possono vedere questa storia. Ha la classificazione 18+ (Adulti), e solo i membri dai 18 anni in su possono pubblicare storie Adulti (Condizioni d’uso, Classificazioni). Il sito lo ha fatto in automatico, in base alla data di nascita o alla verifica dell’età dell’account. Non è stato eliminato niente. Per condividere di nuovo la storia, cambia quello che richiede la classificazione Adulti e poi la classificazione stessa. Se è un errore, puoi presentare un reclamo entro sei mesi."}$t$::jsonb)
  || jsonb_build_object('pt', $t${"chapter": "No momento, os leitores não podem ver este capítulo. Ele tem a classificação 18+ (Adultos), e só membros com 18 anos ou mais podem publicar capítulos para Adultos (Termos de uso, Classificações). O site fez isso automaticamente, a partir da data de nascimento ou da verificação de idade da conta. Nada foi excluído. Para compartilhar o capítulo de novo, mude o que o torna para Adultos e depois a classificação. Se isso for um erro, você pode apresentar uma reclamação durante seis meses.", "story": "No momento, os leitores não podem ver esta história. Ela tem a classificação 18+ (Adultos), e só membros com 18 anos ou mais podem publicar histórias para Adultos (Termos de uso, Classificações). O site fez isso automaticamente, a partir da data de nascimento ou da verificação de idade da conta. Nada foi excluído. Para compartilhar a história de novo, mude o que a torna para Adultos e depois a classificação. Se isso for um erro, você pode apresentar uma reclamação durante seis meses."}$t$::jsonb)
where key = 'adult_work_closed_words';


/* ---------- 4. The subjects of Contact us tickets ---------- */

update public.settings
set value = value
  || jsonb_build_object('en', $t${"question": "Question", "account": "Account problem", "data_request": "Data request", "bug_report": "Bug report", "other": "Other"}$t$::jsonb)
  || jsonb_build_object('ro', $t${"question": "Întrebare", "account": "Problemă cu contul", "data_request": "Cerere privind datele", "bug_report": "Raport de eroare", "other": "Altceva"}$t$::jsonb)
  || jsonb_build_object('sv', $t${"question": "Fråga", "account": "Problem med kontot", "data_request": "Begäran om uppgifter", "bug_report": "Felrapport", "other": "Annat"}$t$::jsonb)
  || jsonb_build_object('nb', $t${"question": "Spørsmål", "account": "Problem med kontoen", "data_request": "Forespørsel om data", "bug_report": "Feilrapport", "other": "Annet"}$t$::jsonb)
  || jsonb_build_object('da', $t${"question": "Spørgsmål", "account": "Problem med kontoen", "data_request": "Anmodning om data", "bug_report": "Fejlrapport", "other": "Andet"}$t$::jsonb)
  || jsonb_build_object('de', $t${"question": "Frage", "account": "Problem mit dem Konto", "data_request": "Datenanfrage", "bug_report": "Fehlermeldung", "other": "Sonstiges"}$t$::jsonb)
  || jsonb_build_object('fr', $t${"question": "Question", "account": "Problème de compte", "data_request": "Demande sur les données", "bug_report": "Signalement d’un bug", "other": "Autre"}$t$::jsonb)
  || jsonb_build_object('es', $t${"question": "Pregunta", "account": "Problema con la cuenta", "data_request": "Solicitud de datos", "bug_report": "Informe de error", "other": "Otro"}$t$::jsonb)
  || jsonb_build_object('it', $t${"question": "Domanda", "account": "Problema con l’account", "data_request": "Richiesta sui dati", "bug_report": "Segnalazione di un errore", "other": "Altro"}$t$::jsonb)
  || jsonb_build_object('pt', $t${"question": "Pergunta", "account": "Problema com a conta", "data_request": "Pedido sobre dados", "bug_report": "Relato de erro", "other": "Outro"}$t$::jsonb)
where key = 'contact_topic_subjects';
