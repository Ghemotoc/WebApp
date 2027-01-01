/*
 * New words for the weekly writing prompts of 4 and 11 January 2027, in ten languages (story S1-E11-132).
 *
 * Why: Robert wants the prompts livelier, and written without "he" or "she" (31 Dec 2026). The words come
 * from COMMUNITY and COPY (English) and LANGUAGES (the other nine).
 * What it does: it changes the words of two rows that 20270205101548 (S1-E11-104) added.
 * What stays: the dates, the short names (they are also the tags of the stories) and the ids, so a story
 *   that was started from a prompt keeps its link. A prompt that staff changed or deleted stays as it is.
 *   Running the file twice changes nothing.
 * What reads the result: hub_writing_prompts() for the Writers' hub and the prompts page.
 * Tested in: supabase/tests/database/691-weekly-prompt-words.test.sql.
 */
update public.writing_prompts
set prompt_en = new_words.prompt_en,
  prompt_ro = new_words.prompt_ro,
  other_words = writing_prompts.other_words || new_words.other_words
from (values
  -- new beginnings
  (date '2027-01-04',
    $w$It’s the fourth of January, and somebody has already broken their New Year promise. They haven’t told anyone. What happens when somebody notices?$w$,
    $w$It’s the fourth of January, and somebody in the family has sworn never to eat sugar again. At midnight there’s a light in the kitchen, a whole cake and one very awake child. Strike a bargain. What’s the price for keeping quiet?$w$,
    $w$E 4 ianuarie și cineva din familie a jurat că nu mai mănâncă zahăr în viața asta. La miezul nopții, în bucătărie e lumină, pe masă e un tort întreg, iar în ușă stă un copil care n-are niciun pic de somn. Bate palma cu copilul. Cât costă tăcerea?$w$,
    $w${"sv": "Det är den fjärde januari och någon i familjen har svurit på att aldrig mer äta socker. Vid midnatt lyser det i köket, och där finns en hel tårta och ett klarvaket barn. Köpslå. Vad kostar det att hålla tyst?", "nb": "Det er fjerde januar, og noen i familien har sverget på aldri å spise sukker igjen. Ved midnatt er det lys på kjøkkenet, og der står en hel kake og en veldig våken unge. Få til en hestehandel. Hva koster det å holde tett?", "da": "Det er den fjerde januar, og nogen i familien har svoret aldrig at spise sukker igen. Ved midnat er der lys i køkkenet, og der står en hel lagkage og et lysvågent barn. Slå en handel af. Hvad koster det at holde tæt?", "de": "Es ist der vierte Januar, und jemand in der Familie hat geschworen, nie wieder Zucker zu essen. Um Mitternacht brennt Licht in der Küche, und da sind eine ganze Torte und ein hellwaches Kind. Feilsche um jeden Krümel. Was kostet das Schweigen?", "fr": "On est le 4 janvier, et quelqu’un dans la famille a juré de ne plus jamais manger de sucre. À minuit, il y a de la lumière dans la cuisine, un gâteau entier et un enfant bien réveillé. Marchande. Combien coûte son silence ?", "es": "Es 4 de enero y alguien de la familia ha jurado no volver a comer azúcar nunca más. A medianoche hay luz en la cocina, un pastel entero y una criatura con los ojos como platos. Regatea. ¿Cuánto cuesta su silencio?", "it": "È il 4 gennaio e qualcuno in famiglia ha giurato di non mangiare mai più zucchero. A mezzanotte in cucina ci sono la luce accesa, una torta intera e una piccola peste con gli occhi spalancati. Contratta. Quanto costa il suo silenzio?", "pt": "É dia 4 de janeiro e alguém da família jurou nunca mais comer açúcar. À meia-noite, tem luz na cozinha, um bolo inteiro e uma criança bem acordada. Barganhe. Quanto custa esse silêncio?"}$w$::jsonb),
  -- lost friendship
  (date '2027-01-11',
    $w$Two friends stopped talking years ago, and neither of them could really tell you why. What if one of them picked up the phone tonight? How does that call go?$w$,
    $w$Two old friends haven’t talked for eleven years, and nobody remembers who started it. Tonight one phone calls the other by accident, and a voice says hello. Break the silence. What comes next?$w$,
    $w$O prietenie veche tace de unsprezece ani și nimeni nu mai știe de la ce a pornit cearta. În seara asta, un telefon sună din greșeală la celălalt și o voce spune „alo”. Rupe tăcerea. Ce urmează?$w$,
    $w${"sv": "Två gamla vänner har inte pratat med varandra på elva år, och ingen minns vem som började. I kväll ringer den ena telefonen upp den andra av misstag, och en röst säger hallå. Bryt tystnaden. Vad händer sedan?", "nb": "To gamle venner har ikke snakket sammen på elleve år, og ingen husker hvem som begynte. I kveld ringer den ene telefonen den andre ved en feil, og en stemme sier hallo. Bryt tausheten. Hva skjer så?", "da": "To gamle venner har ikke talt sammen i elleve år, og ingen kan huske, hvem der begyndte. I aften ringer den ene telefon til den anden ved en fejl, og en stemme siger hallo. Bryd tavsheden. Hvad sker der så?", "de": "Eine alte Freundschaft schweigt seit elf Jahren, und niemand weiß mehr, wer angefangen hat. Heute Abend ruft das eine Telefon aus Versehen das andere an, und eine Stimme sagt Hallo. Brich das Schweigen. Wie geht es weiter?", "fr": "Une vieille amitié se tait depuis onze ans, et personne ne sait plus qui a commencé. Ce soir, un téléphone appelle l’autre par erreur, et une voix dit allô. Brise le silence. Que se passe-t-il ensuite ?", "es": "Dos viejas amistades llevan once años sin hablarse, y nadie recuerda quién empezó. Esta noche un teléfono llama al otro por error, y una voz saluda. Rompe el silencio. ¿Qué viene después?", "it": "Una vecchia amicizia tace da undici anni, e nessuno ricorda più chi ha cominciato. Stasera un telefono chiama l’altro per sbaglio, e una voce dice pronto. Rompi il silenzio. Che cosa succede dopo?", "pt": "Uma velha amizade está em silêncio há onze anos, e ninguém lembra quem começou. Hoje à noite um telefone liga para o outro por engano, e uma voz diz alô. Quebre o silêncio. O que vem depois?"}$w$::jsonb)
) as new_words (starts_on, old_prompt_en, prompt_en, prompt_ro, other_words)
where writing_prompts.prompt_kind = 'weekly'
  and writing_prompts.starts_on = new_words.starts_on
  and writing_prompts.prompt_en = new_words.old_prompt_en
  and writing_prompts.updated_by_user_id is null
  and writing_prompts.deleted_at is null;
