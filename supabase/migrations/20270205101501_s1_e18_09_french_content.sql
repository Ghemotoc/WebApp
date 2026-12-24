/*
 * Migration: the French words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for France (story S1-E18-09; Robert, 23 Dec 2026, 06:45 UTC: French is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/fr/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: French stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in France.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the French names.
 *   2. The emergency number, helplines and reporting page for France (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in French, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in French, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/674-french-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('fr', given.name)
from (values
  ('literary_fiction', 'Fiction littéraire'),
  ('contemporary_fiction', 'Fiction contemporaine'),
  ('historical_fiction', 'Fiction historique'),
  ('family_saga', 'Saga familiale'),
  ('coming_of_age', 'Roman d’apprentissage'),
  ('womens_fiction', 'Fiction au féminin'),
  ('psychological_fiction', 'Fiction psychologique'),
  ('philosophical_fiction', 'Fiction philosophique'),
  ('political_fiction', 'Fiction politique'),
  ('biographical_fiction', 'Fiction biographique'),
  ('religious_fiction', 'Fiction religieuse et spirituelle'),
  ('lgbtq_fiction', 'Fiction LGBTQ+'),
  ('war_fiction', 'Fiction de guerre'),
  ('westerns', 'Western'),
  ('sea_stories', 'Récits de mer'),
  ('action_adventure', 'Action et aventure'),
  ('humorous_fiction', 'Fiction humoristique'),
  ('satire', 'Satire'),
  ('absurdist_fiction', 'Fiction de l’absurde'),
  ('experimental_fiction', 'Fiction expérimentale'),
  ('magical_realism', 'Réalisme magique'),
  ('short_stories', 'Nouvelles'),
  ('flash_fiction', 'Micronouvelles'),
  ('novellas', 'Romans courts'),
  ('epistolary_fiction', 'Fiction épistolaire'),
  ('folklore', 'Folklore et légendes'),
  ('myth_retellings', 'Mythes revisités'),
  ('fables', 'Fables'),
  ('holiday_stories', 'Histoires de Noël et de fêtes'),
  ('crime', 'Policier'),
  ('mystery', 'Mystère'),
  ('detective_fiction', 'Romans de détective'),
  ('cosy_mystery', 'Cosy mystery'),
  ('police_procedural', 'Enquête policière'),
  ('historical_mystery', 'Policier historique'),
  ('noir', 'Roman noir'),
  ('heist', 'Histoires de casse'),
  ('thriller', 'Thriller'),
  ('psychological_thriller', 'Thriller psychologique'),
  ('domestic_thriller', 'Thriller domestique'),
  ('legal_thriller', 'Thriller judiciaire'),
  ('political_thriller', 'Thriller politique'),
  ('medical_thriller', 'Thriller médical'),
  ('techno_thriller', 'Techno-thriller'),
  ('espionage', 'Espionnage'),
  ('suspense', 'Suspense'),
  ('horror', 'Horreur'),
  ('psychological_horror', 'Horreur psychologique'),
  ('gothic', 'Gothique'),
  ('ghost_stories', 'Histoires de fantômes'),
  ('cosmic_horror', 'Horreur cosmique'),
  ('folk_horror', 'Horreur folklorique'),
  ('paranormal', 'Paranormal'),
  ('vampires', 'Vampires'),
  ('shapeshifters', 'Loups-garous et métamorphes'),
  ('zombies', 'Zombies'),
  ('fantasy', 'Fantasy'),
  ('epic_fantasy', 'Fantasy épique'),
  ('high_fantasy', 'High fantasy'),
  ('urban_fantasy', 'Fantasy urbaine'),
  ('dark_fantasy', 'Dark fantasy'),
  ('historical_fantasy', 'Fantasy historique'),
  ('romantasy', 'Romantasy'),
  ('sword_and_sorcery', 'Sword and sorcery'),
  ('cosy_fantasy', 'Cosy fantasy'),
  ('portal_fantasy', 'Fantasy de portail'),
  ('fairy_tale_retellings', 'Contes de fées revisités'),
  ('superheroes', 'Super-héros'),
  ('litrpg', 'LitRPG et GameLit'),
  ('science_fiction', 'Science-fiction'),
  ('space_opera', 'Space opera'),
  ('hard_science_fiction', 'Hard science-fiction'),
  ('military_science_fiction', 'Science-fiction militaire'),
  ('cyberpunk', 'Cyberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Dystopie'),
  ('utopian', 'Utopie'),
  ('post_apocalyptic', 'Post-apocalyptique'),
  ('time_travel', 'Voyage dans le temps'),
  ('alien_contact', 'Contact extraterrestre'),
  ('alternative_history', 'Uchronie'),
  ('climate_fiction', 'Fiction climatique'),
  ('romance', 'Romance'),
  ('contemporary_romance', 'Romance contemporaine'),
  ('historical_romance', 'Romance historique'),
  ('regency_romance', 'Romance Régence anglaise'),
  ('romantic_comedy', 'Comédie romantique'),
  ('romantic_suspense', 'Romance à suspense'),
  ('paranormal_romance', 'Romance paranormale'),
  ('fantasy_romance', 'Romance fantasy'),
  ('science_fiction_romance', 'Romance de science-fiction'),
  ('dark_romance', 'Dark romance'),
  ('lgbtq_romance', 'Romance LGBTQ+'),
  ('sports_romance', 'Romance sportive'),
  ('erotic_romance', 'Romance érotique'),
  ('erotica', 'Érotique'),
  ('young_adult', 'Young adult'),
  ('ya_contemporary', 'Young adult contemporain'),
  ('ya_fantasy', 'Young adult fantasy'),
  ('ya_romance', 'Young adult romance'),
  ('ya_science_fiction', 'Young adult science-fiction'),
  ('ya_dystopian', 'Young adult dystopie'),
  ('ya_mystery_thriller', 'Young adult mystère et thriller'),
  ('ya_horror', 'Young adult horreur'),
  ('ya_paranormal', 'Young adult paranormal'),
  ('ya_historical', 'Young adult historique'),
  ('new_adult', 'New adult'),
  ('childrens_fiction', 'Fiction jeunesse'),
  ('middle_grade', 'Romans 8-12 ans'),
  ('picture_books', 'Albums illustrés'),
  ('early_readers', 'Premières lectures'),
  ('fairy_tales', 'Contes de fées'),
  ('bedtime_stories', 'Histoires du soir'),
  ('animal_stories', 'Histoires d’animaux'),
  ('childrens_adventure', 'Aventure jeunesse'),
  ('childrens_fantasy', 'Fantasy jeunesse'),
  ('childrens_mystery', 'Mystère jeunesse'),
  ('school_stories', 'Histoires d’école'),
  ('funny_stories_for_children', 'Histoires drôles pour enfants'),
  ('lyric_poetry', 'Poésie lyrique'),
  ('free_verse', 'Vers libres'),
  ('sonnets', 'Sonnets'),
  ('haiku', 'Haïkus'),
  ('narrative_poetry', 'Poésie narrative'),
  ('epic_poetry', 'Poésie épique'),
  ('prose_poetry', 'Poésie en prose'),
  ('ballads', 'Ballades'),
  ('odes', 'Odes'),
  ('elegies', 'Élégies'),
  ('epigrams', 'Épigrammes'),
  ('spoken_word', 'Slam et poésie orale'),
  ('love_poetry', 'Poésie amoureuse'),
  ('nature_poetry', 'Poésie de la nature'),
  ('spiritual_poetry', 'Poésie spirituelle'),
  ('political_poetry', 'Poésie politique'),
  ('humorous_poetry', 'Poésie humoristique'),
  ('experimental_poetry', 'Poésie expérimentale'),
  ('poetry_for_children', 'Poésie pour enfants'),
  ('erotic_poetry', 'Poésie érotique'),
  ('plays', 'Théâtre'),
  ('screenplays', 'Scénarios'),
  ('monologues', 'Monologues'),
  ('personal_essays', 'Essais personnels'),
  ('literary_essays', 'Essais littéraires'),
  ('humorous_essays', 'Essais humoristiques'),
  ('memoir', 'Mémoires'),
  ('autobiography', 'Autobiographie'),
  ('biography', 'Biographie'),
  ('letters_and_diaries', 'Lettres et journaux intimes'),
  ('travel_writing', 'Récits de voyage'),
  ('nature_writing', 'Nature et environnement'),
  ('food_writing', 'Cuisine et boissons'),
  ('history', 'Histoire'),
  ('military_history', 'Histoire militaire'),
  ('true_crime', 'True crime'),
  ('philosophy', 'Philosophie'),
  ('religion_and_spirituality', 'Religion et spiritualité'),
  ('psychology', 'Psychologie'),
  ('self_help', 'Développement personnel'),
  ('health_and_wellbeing', 'Santé et bien-être'),
  ('parenting_and_family', 'Parentalité et famille'),
  ('popular_science', 'Vulgarisation scientifique'),
  ('politics_and_society', 'Politique et société'),
  ('cultural_criticism', 'Critique culturelle'),
  ('literary_criticism', 'Critique littéraire'),
  ('arts_and_music', 'Art et musique'),
  ('film_and_television', 'Cinéma et télévision'),
  ('sport', 'Sport'),
  ('business_and_economics', 'Économie et entreprise'),
  ('writing_and_craft', 'Écriture et techniques'),
  ('cookery', 'Recettes'),
  ('crafts_and_making', 'Loisirs créatifs'),
  ('home_and_garden', 'Maison et jardin')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'fr';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('fr', given.name)
from (values
  ('feel_good', 'Réconfortant'),
  ('sad', 'Triste'),
  ('scary', 'Effrayant'),
  ('raw', 'Brut'),
  ('twisty', 'Plein de rebondissements'),
  ('dark', 'Sombre'),
  ('hopeful', 'Plein d’espoir'),
  ('cosy', 'Douillet'),
  ('funny', 'Drôle'),
  ('romantic', 'Romantique'),
  ('tense', 'Tendu'),
  ('nostalgic', 'Nostalgique')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'fr';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'fr', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Amour'),
  ('Marriage', 'Mariage'),
  ('Family', 'Famille'),
  ('Childhood', 'Enfance'),
  ('Youth', 'Jeunesse'),
  ('Old age', 'Vieillesse'),
  ('Friendship', 'Amitié'),
  ('Death', 'Mort'),
  ('Grief', 'Deuil'),
  ('Faith', 'Foi'),
  ('Nature', 'Nature'),
  ('The sea', 'La mer'),
  ('Animals', 'Animaux'),
  ('War', 'Guerre'),
  ('Revolution', 'Révolution'),
  ('History', 'Faits historiques'),
  ('Politics', 'Politique'),
  ('Power', 'Pouvoir'),
  ('Social class', 'Classes sociales'),
  ('Poverty', 'Pauvreté'),
  ('Wealth', 'Richesse'),
  ('Rural life', 'Vie rurale'),
  ('City life', 'Vie urbaine'),
  ('Women''s lives', 'Vie des femmes'),
  ('Injustice', 'Injustice'),
  ('Crime', 'Crime'),
  ('Justice', 'Justice'),
  ('Revenge', 'Vengeance'),
  ('Honour', 'Honneur'),
  ('Betrayal', 'Trahison'),
  ('Jealousy', 'Jalousie'),
  ('Ambition', 'Ambition'),
  ('Morality', 'Morale'),
  ('Guilt', 'Culpabilité'),
  ('Madness', 'Folie'),
  ('Dreams', 'Rêves'),
  ('Memory', 'Mémoire'),
  ('Exile', 'Exil'),
  ('Homeland', 'Patrie'),
  ('Emigration', 'Émigration'),
  ('National identity', 'Identité nationale'),
  ('Freedom', 'Liberté'),
  ('Slavery', 'Esclavage'),
  ('Colonialism', 'Colonialisme'),
  ('Adventure', 'Aventure'),
  ('Journey', 'Voyage'),
  ('The supernatural', 'Le surnaturel'),
  ('Myth', 'Mythe'),
  ('Legend', 'Légende'),
  ('Magic', 'Magie'),
  ('Heroes', 'Héros'),
  ('Humour', 'Humour'),
  ('Melancholy', 'Mélancolie'),
  ('Loneliness', 'Solitude'),
  ('Art and artists', 'Art et artistes'),
  ('Education', 'Éducation'),
  ('Science', 'Science'),
  ('Mysticism', 'Mysticisme'),
  ('Desire', 'Désir'),
  ('Beauty', 'Beauté'),
  ('Time', 'Temps'),
  ('Seasons', 'Saisons'),
  ('Mountains', 'Montagnes'),
  ('Folk tradition', 'Traditions populaires'),
  ('Ancient world', 'Antiquité'),
  ('Middle Ages', 'Moyen Âge'),
  ('16th century', 'XVIe siècle'),
  ('17th century', 'XVIIe siècle'),
  ('18th century', 'XVIIIe siècle'),
  ('19th century', 'XIXe siècle'),
  ('20th century', 'XXe siècle'),
  ('public domain', 'Domaine public')
) as given (english_name, name)
join public.tag_names as english
  on english.language_code = 'en' and english.normalised_name = public.normalise_tag(given.english_name)
on conflict do nothing;

/* ---------- 2. Help numbers ---------- */

-- One country at a time, and only when it has no contacts yet, so what staff entered stays.
insert into public.safety_contacts
  (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro, confidence,
   last_checked_on, checked_by)
select given.country_code, given.kind::public.safety_contact_kind, given.position, given.label,
  given.phone_number, given.link, given.opening_hours, given.opening_hours_ro, given.confidence,
  date '2026-12-24', 'SAFETY, 24 Dec 2026'
from (values
  ('FR', 'emergency', 1, 'Urgences 112', '112', 'https://solidarites.gouv.fr/tous-les-contacts-utiles', null, null, 'High'),
  ('FR', 'emergency', 2, 'Police 17', '17', 'https://solidarites.gouv.fr/tous-les-contacts-utiles', null, null, 'High'),
  ('FR', 'emergency', 3, 'SAMU 15', '15', 'https://solidarites.gouv.fr/tous-les-contacts-utiles', null, null, 'High'),
  ('FR', 'emergency', 4, 'Urgences 114, par SMS pour les personnes sourdes', '114', 'https://solidarites.gouv.fr/tous-les-contacts-utiles', null, null, 'High'),
  ('FR', 'child_helpline', 1, '119 Enfance en danger', '119', 'https://www.info.gouv.fr/actualite/harcelement-agressions-violences-trois-numeros-pour-aider-les-enfants-en-danger', '24/7', '24/7', 'High'),
  ('FR', 'child_helpline', 2, '3018 Harcèlement et violences numériques', '3018', 'https://www.info.gouv.fr/actualite/harcelement-agressions-violences-trois-numeros-pour-aider-les-enfants-en-danger', '09:00–23:00', 'Zilnic, 09:00 până la 23:00', 'High'),
  ('FR', 'csam_hotline', 1, 'Point de Contact', null, 'https://www.pointdecontact.net/signaler/', 'Online', 'Online', 'High'),
  ('FR', 'crisis_youth', 1, '3114 Prévention du suicide', '3114', 'https://www.sante.fr/le-numero-national-de-prevention-du-suicide-0', '24/7', '24/7', 'High')
) as given (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro,
  confidence)
where not exists (
  select 1 from public.safety_contacts as present where present.country_code = given.country_code
);

/* ---------- 3. Help, questions and the home page ---------- */

/**
 * pg_temp.add_translation: publishes, from today, the translation of one entry that has none yet. A
 * temporary function.
 * Inputs: the kind ('help_page', 'question' or 'home_page'), the entry's key, the language and the
 * content in the same fields as the English entry.
 * Returns nothing. It does nothing when the entry already has a version in that language, a draft
 * included, so what staff wrote stays.
 * Errors: none of its own; the checks on cms_versions refuse a wrong kind, key or language.
 */
create function pg_temp.add_translation(kind text, page_key text, page_language text, page_content jsonb)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select kind, page_key, null, page_language, page_content, 'published', public.romania_today(),
    clock_timestamp()
  where not exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = kind and versions.entry_key = page_key
      and versions.market_code is null and versions.language_code = page_language
  );
$$;

-- Help pages: key, title, section, whether it is legal wording, and the text in Markdown.
select pg_temp.add_translation('help_page', given.page_key, 'fr',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Premiers pas$w$, 'Pour commencer', false,
   $w$## Ton compte

Inscris-toi avec une adresse e-mail, Google, Microsoft ou Discord. Donne ta date de naissance complète et choisis un nom d’utilisateur. Tu peux ajouter un nom de plume plus tard.

## Écrire ta première histoire

1. Ouvre **Écrire** et choisis **Nouvelle histoire**.
2. Donne-lui un titre, un résumé, une catégorie, une langue et une classification.
3. Écris le chapitre 1. Le brouillon s’enregistre pendant que tu écris et reste privé jusqu’à la publication.

## Lire

Trouve des histoires par catégorie, par popularité ou par date dans [Lire](/discover). Suis un auteur ou une autrice pour savoir quand un nouveau chapitre paraît.

## Besoin d’autre chose ?

Lis [comment marchent les signalements](/help/reporting-and-safety) ou [écris-nous](/contact).$w$),
  ('how-to-block-someone', $w$Bloquer quelqu’un$w$, 'Modes d’emploi', false,
   $w$Le blocage est immédiat, et l’autre personne n’est pas prévenue.

## Bloquer depuis un profil

1. Ouvre le profil de la personne.
2. Sous **Un problème ici ?**, appuie sur **Bloquer** avec son nom.
3. Appuie de nouveau sur **Bloquer** pour confirmer.

## Bloquer depuis une conversation

Dans **Boîte de réception**, ouvre la conversation, ouvre **Plus d’options** et appuie sur **Bloquer**.

## Ce que fait un blocage

- Aucun de vous ne voit plus le profil, les histoires ni les chapitres de l’autre.
- Aucun de vous deux ne peut suivre l’autre, et les abonnements entre vous s’arrêtent.
- Cette personne ne peut pas t’envoyer de message.

## Débloquer

Appuie sur **Débloquer** sur son profil, ou ouvre **Comptes bloqués** dans les [Paramètres](/settings#privacy).

Quelqu’un ne respecte pas les règles ? [Signale-le](/help/how-to-report-something) aussi, pour que la modération puisse agir.$w$),
  ('how-to-change-username-and-avatar', $w$Changer le nom d’utilisateur, le nom de plume ou l’avatar$w$, 'Modes d’emploi', false,
   $w$Tout cela se trouve dans les [Paramètres](/settings#profile), sous **Profil**. Les autres le voient : un vrai nom n’est donc jamais nécessaire.

## Nom d’utilisateur

Le nom d’utilisateur sert à te trouver et à te mentionner. Il a de 3 à 30 caractères, sans espaces. Écris-en un nouveau et appuie sur **Enregistrer**. Il peut changer une fois tous les 30 jours, et la page montre la prochaine date.

## Nom de plume

Le nom de plume est facultatif. Il s’affiche sur les histoires à la place du nom d’utilisateur. S’il est vide, c’est le nom d’utilisateur qui s’affiche. Il peut aussi changer une fois tous les 30 jours.

## Si un nom est refusé

Les noms avec des gros mots et ceux qui ressemblent à notre équipe sont bloqués. Si nous nous sommes trompés, appuie sur **Demander à la modération de vérifier**.

## Avatar

1. Trouve **Avatar** et choisis le visage, les cheveux, les lunettes et les couleurs, ou appuie sur **Au hasard**.
2. Appuie sur **Enregistrer l’avatar**.

Les avatars sont dessinés : il n’y a donc pas de photo à importer. Pour revenir aux initiales, appuie sur **Utiliser plutôt les initiales**. Choisis le cercle derrière elles sous **Couleur des initiales**.

## Accroche et bio

L’accroche est une ligne sous le nom, de 80 caractères au plus. La bio en a 300 au plus. Les deux sont publiques : n’y mets donc ni adresse, ni école, ni numéro de téléphone.$w$),
  ('how-to-choose-who-reads', $w$Choisir qui lit une histoire, la terminer ou la retirer$w$, 'Modes d’emploi', false,
   $w$La personne qui écrit décide qui lit son histoire et peut changer d’avis à tout moment.

## Choisir qui peut la lire

Ouvre **Paramètres de l’histoire** et trouve **Qui peut la lire**.

- **Publique** : on la trouve dans Lire, la recherche, les tags et sur le profil.
- **Non répertoriée** : seules les personnes qui ont le lien peuvent la lire.
- **Privée** : personne d’autre que toi ne peut la lire, même avec des chapitres parus.

## Marquer une histoire comme terminée

Quand tu publies le chapitre final, active **C’est le dernier chapitre**. L’histoire s’affiche alors comme **Terminée**. Pour écrire la suite, remets **État** sur **En cours** dans **Paramètres de l’histoire**.

## Retirer un chapitre

Dans **Gérer les chapitres**, ouvre le menu du chapitre et appuie sur **Retirer de la publication**. Le public ne peut plus l’ouvrir. Ses commentaires sont masqués, pas supprimés.

## Supprimer un chapitre

Dans le même menu, appuie sur **Supprimer**. Le chapitre disparaît aussitôt pour le public. Il reste 30 jours dans **Supprimés récemment**, et **Restaurer** le fait revenir. Ensuite, il est effacé définitivement.

## Supprimer une histoire

1. Dans **Paramètres de l’histoire**, trouve **Supprimer cette histoire** et appuie sur **Supprimer l’histoire**.
2. Écris le titre pour confirmer.

Les chapitres et tous leurs commentaires disparaissent avec elle. **Annuler la suppression** marche pendant 30 jours. Pour en garder une copie, [télécharge d’abord l’histoire](/help/how-to-download-data).$w$),
  ('how-to-class-space', $w$Rejoindre ou gérer un espace de classe$w$, 'Modes d’emploi', false,
   $w$Un espace privé pour une seule classe. Rien n’y est public, et il n’y a ni publicité ni sponsor.

## Entrer comme élève

1. Ouvre le lien partagé par la personne qui enseigne, ou ouvre **Ensemble** dans la barre du haut et choisis **Rejoindre une classe**.
2. Saisis le **Code de la classe** qu’elle t’a donné. Les tirets sont facultatifs.
3. Appuie sur **Trouver la classe**, puis sur **Rejoindre la classe**.

Pas encore de compte ? Le code de la classe est aussi une invitation : inscris-toi avec lui et la classe s’ouvre dès que le compte existe.

## Gérer une classe comme enseignant ou enseignante

1. Ouvre les [Paramètres](/settings) et trouve **Badge Enseignement**. Confirme une adresse e-mail scolaire ou importe une preuve que tu enseignes. Nous vérifions la preuve en deux jours ouvrés environ.
2. Crée l’espace de classe et un code de classe.
3. Partage le code ou imprime la feuille d’invitation pour la classe.

La personne qui enseigne s’occupe de la modération. La classe partage des histoires, participe à des concours d’écriture et reçoit des diplômes.$w$),
  ('how-to-comments-and-reactions', $w$Commentaires, J’aime et réactions$w$, 'Modes d’emploi', false,
   $w$Dis aux auteurs et aux autrices ce que tu as pensé. Avec bienveillance : une personne lit chaque signalement.

## Aimer un chapitre

À la fin d’un chapitre, appuie sur **Aimer ce chapitre**.

## Commenter

1. Sous le chapitre, écris dans **Ajouter un commentaire**.
2. S’il dévoile quelque chose, coche **Masquer comme spoiler**.
3. Appuie sur **Publier le commentaire**.

Pour un seul paragraphe, utilise **Commenter ce paragraphe** à côté. Pour répondre à quelqu’un, appuie sur **Répondre** sous le commentaire.

## Réagir

Appuie sur **Ajouter une réaction** sur un commentaire et choisis : Cœur, Feu, Rire, Waouh, Triste ou Étoile. Appuie encore une fois pour la retirer.

## Quand tu écris

Dans **Paramètres de l’histoire**, **Qui peut commenter** propose trois choix : **Tout le monde**, **Seulement les abonnés** ou **Personne**. **Mettre en pause les nouveaux commentaires** les arrête pour un temps. On peut [signaler](/help/how-to-report-something) un commentaire contraire aux règles.$w$),
  ('how-to-covers-and-pictures', $w$Couvertures et images$w$, 'Modes d’emploi', false,
   $w$Chaque histoire a une couverture, et les chapitres peuvent contenir des images. Une image s’affiche dès qu’elle est importée.

## Choisir une couverture

- **Couverture automatique** : créée à partir du titre. Tu n’as rien à faire.
- **Dessiner une couverture** : choisis un des fonds, puis **Changer les couleurs** si tu veux. Elle ne demande aucun droit sur une image et s’affiche aussitôt.
- **Importer une image** : enregistre d’abord l’histoire, puis importe l’image dans **Paramètres de l’histoire**.
- **Canva** : dans **Paramètres de l’histoire**, associe un compte Canva et crée-la là-bas. Appuie sur Retourner dans Canva pour rapporter la couverture.

Tu peux changer la couverture à tout moment dans **Paramètres de l’histoire**.

## Changer l’aspect du titre

Sous **Style**, choisis **Étiquette**, **Grand titre**, **Initiale**, **Image** ou **Personnalisée**. **Personnalisée** montre l’image importée sans titre dessus. Appuie sur **Utiliser la couverture automatique** pour revenir en arrière.

## Ajouter une image à un chapitre

1. Dans l’éditeur du chapitre, place le curseur là où l’image doit aller.
2. Appuie sur **Insérer**, choisis **Image** et prends le fichier.
3. Écris le texte alternatif (obligatoire) : une courte description pour les personnes qui ne peuvent pas voir l’image.

## Ce qui est permis

- Des lieux, des objets, des dessins et des créations graphiques.
- Jamais l’image d’une personne réelle.
- Seulement des images que tu as faites ou que tu as le droit d’utiliser.

## Quand une image ne respecte pas les règles

Appuie sur **Signaler**, et la modération regarde l’image le jour même. Une image contraire aux règles est masquée ou retirée, et la personne qui l’a importée apprend pourquoi.$w$),
  ('how-to-delete-account', $w$Supprimer le compte$w$, 'Modes d’emploi', false,
   $w$Tu peux supprimer le compte à tout moment, sur le site web.

## Avant de commencer

Pour garder les histoires, [télécharge d’abord les données et les histoires](/help/how-to-download-data). Les histoires, les chapitres, les brouillons, les commentaires et les messages privés sont supprimés avec le compte.

## Le supprimer

1. Ouvre les [Paramètres](/settings#delete-account) et trouve **Supprimer le compte**.
2. Appuie sur **Supprimer le compte**.
3. **Reconnecte-toi pour confirmer**, pour que personne d’autre ne puisse le faire sur un appareil resté connecté.
4. Écris le nom d’utilisateur pour confirmer.
5. Appuie sur **Supprimer dans 14 jours**.

Le compte ferme aussitôt et personne ne peut voir le profil. Nous le supprimons définitivement 14 jours plus tard.

## Tu as changé d’avis ?

Connecte-toi pendant ces 14 jours et choisis **Garder le compte**. Ensuite, le compte ne peut plus revenir.

Les messages du forum restent sous « Compte supprimé », pour que les discussions gardent leur sens. Si un message doit disparaître aussi, supprime-le d’abord.$w$),
  ('how-to-download-data', $w$Télécharger les données et les histoires$w$, 'Modes d’emploi', false,
   $w$Emporte tout avec toi, à tout moment.

## Tout télécharger

1. Ouvre les [Paramètres](/settings#download-my-data) et trouve **Télécharger les données**.
2. Appuie sur **Demander les données** et garde l’onglet ouvert. Une notification te dit quand le fichier est prêt.
3. Appuie sur **Télécharger le ZIP** pendant que ton compte est connecté.

Le ZIP contient chaque histoire en fichier Word et en PDF, plus un fichier de données (JSON) que d’autres applis peuvent lire : les chapitres et les brouillons, les commentaires, les messages que tu as envoyés, les étagères de la bibliothèque, le compte et les paramètres.

## Télécharger une seule histoire

Sous **Télécharger les histoires** dans les [Paramètres](/settings#download-my-stories), choisis une histoire, puis **Word**, **PDF** ou **Les deux**, et appuie sur **Obtenir les fichiers**. Une histoire terminée peut aussi devenir un EPUB pour les liseuses.

Le lien de téléchargement marche pendant sept jours, et seulement quand le compte est connecté. Tu peux faire une nouvelle copie à tout moment.$w$),
  ('how-to-follow-writers', $w$Suivre des auteurs, des autrices et des histoires$w$, 'Modes d’emploi', false,
   $w$Suis une personne ou une histoire pour savoir quand un nouveau chapitre paraît.

## Suivre une personne qui écrit

1. Ouvre son profil depuis son nom, sur une histoire ou un commentaire.
2. Appuie sur **Suivre**. Le bouton indique maintenant **Suivi**.
3. Chaque nouveau chapitre t’envoie une notification. Appuie de nouveau sur **Suivi** pour arrêter.

## Suivre une histoire

1. Ouvre la page de l’histoire.
2. Appuie sur **Suivre l’histoire** pour recevoir seulement les nouveaux chapitres de cette histoire.

## Notifications

Les nouveaux chapitres s’affichent dans la **Boîte de réception**. Choisis ceux qui arrivent aussi par e-mail sous **Notifications**, dans les [Paramètres](/settings#notifications).$w$),
  ('how-to-forums-and-spaces', $w$Forums et espaces$w$, 'Modes d’emploi', false,
   $w$Les forums servent à parler d’écriture et de lecture. Les espaces sont des groupes plus petits, créés par des membres.

## Lancer une discussion

1. Ouvre **Ensemble** dans la barre du haut, puis **Forums**, et choisis un forum.
2. Choisis **Nouvelle discussion**, donne-lui un titre et écris le premier message.
3. Appuie sur **Publier la discussion**.

Réponds à une discussion avec **Répondre**, tout en bas.

## Rejoindre un espace

Ouvre un espace et appuie sur **Rejoindre l’espace**. Dans certains, on entre aussitôt ; dans d’autres, la personne responsable accepte chaque demande.

## Créer un espace

1. Ouvre **Ensemble**, puis **Espaces**, et choisis **Créer un espace**.
2. Donne-lui un nom, une description et, si tu veux, des règles. Choisis qui peut lire, qui peut écrire et comment on entre.
3. Appuie sur **Créer l’espace**. Comme responsable, choisis des personnes pour t’aider à la modération.

Les espaces gardent les groupes d’âge séparés : un espace créé par un membre de moins de 16 ans accepte seulement les moins de 16 ans, et un espace créé par un membre de 16 ans ou plus accepte seulement les 16 ans et plus.$w$),
  ('how-to-log-in', $w$Se connecter et retrouver l’accès à un compte$w$, 'Modes d’emploi', false,
   $w$Il y a plusieurs façons d’entrer : un mot de passe perdu ne veut donc jamais dire un compte perdu.

## Se connecter sans mot de passe

1. Ouvre [Se connecter](/sign-in) et saisis l’adresse e-mail du compte.
2. Appuie sur **M’envoyer un lien** ou **M’envoyer un code**.
3. Ouvre le lien, ou saisis le code à 6 chiffres. Les deux sont valables une heure.

Rien reçu ? Regarde dans les spams ou les promotions, puis renvoie l’e-mail.

## Changer un mot de passe oublié

1. Sur la page de connexion, appuie sur **Mot de passe oublié ?**
2. Saisis l’adresse e-mail et appuie sur **Envoyer le lien**.
3. Ouvre le lien et choisis un nouveau mot de passe. Le lien marche une seule fois, pendant une heure.

Un nouveau mot de passe déconnecte tous les autres appareils.

## Se connecter avec Google, Microsoft ou Discord

Appuie sur le bouton de ce nom sur la page de connexion. Pour associer un de ces services à un compte, ouvre les [Paramètres](/settings#ways-to-log-in) et trouve **Moyens de connexion**.

## Utiliser une clé d’accès

Une clé d’accès ouvre le compte avec une empreinte, un visage ou le code PIN de l’appareil. Ajoutes-en une sous **Moyens de connexion** avec **Ajouter une clé d’accès**. La fois suivante, appuie sur **Utiliser une clé d’accès**.

## Trop d’essais ratés

La connexion est en pause pendant quelques minutes. La page dit quand réessayer. Changer le mot de passe marche tout de suite.

## Quelqu’un d’autre est connecté

Ouvre **Appareils connectés** dans les [Paramètres](/settings#account), déconnecte l’appareil que tu ne connais pas et change le mot de passe.

Tu n’arrives toujours pas à entrer ? [Écris-nous](/contact).$w$),
  ('how-to-messages', $w$Messages$w$, 'Modes d’emploi', false,
   $w$Les messages privés restent entre deux personnes. La modération les lit seulement quand l’une des deux signale un message.

## Commencer une conversation

1. Ouvre **Boîte de réception** et appuie sur **Nouvelle conversation**.
2. Choisis quelqu’un dans la liste. Elle montre les personnes que tu suis et qui peuvent recevoir des messages.
3. Pour quelqu’un d’autre, ouvre son profil et appuie sur **Message**.

## Demandes de message

Le premier message d’une personne que tu ne suis pas arrive sous **Demandes**. Elle ne peut pas en envoyer d’autre tant que tu n’appuies pas sur **Accepter la demande**. **Supprimer la demande** la retire sans rien dire. **Non merci** envoie une réponse courte et gentille, et cette personne ne peut plus demander pendant 30 jours.

## Qui peut t’envoyer un message

Choisis-le sous **Qui peut t’envoyer un message** dans les [Paramètres](/settings#messages). Au départ, c’est **Tout le monde** pour les adultes et **Les personnes que tu suis** pour les membres de moins de 18 ans.

- Un adulte ne peut jamais envoyer de message à un membre de moins de 16 ans.
- À 16 ou 17 ans, les messages d’adultes restent désactivés, sauf si tu les actives.

## Un problème ?

Ouvre **Plus d’options** dans la conversation pour bloquer ou signaler. Voir [Bloquer quelqu’un](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Classifications et mentions$w$, 'Modes d’emploi', false,
   $w$La classification dit à qui s’adresse une histoire. Personne ne voit une histoire classée au-dessus de son âge.

## Les trois classifications

- **Tout public** : pour toute personne qui a l’âge de s’inscrire, et convient en classe. Peut contenir une violence légère et du danger, quelques gros mots, de l’amour sans détail sexuel, des thèmes tristes ou effrayants.
- **Jeunes adultes** : à partir de 16 ans. Peut contenir un langage grossier, une violence plus forte, du sexe mentionné mais pas décrit, des drogues et de l’alcool. Peut aussi contenir de l’automutilation traitée avec soin, avec un avertissement sur le contenu si nécessaire.
- **Adultes** : à partir de 18 ans. Peut contenir du sexe explicite entre adultes, une violence crue et le genre Érotique, qui entraîne toujours la classification Adultes.

Avant 16 ans, on peut choisir seulement Tout public. Avant 18 ans, on peut choisir Tout public ou Jeunes adultes.

## Choisir la classification

1. Quand tu commences une histoire, ou plus tard dans **Paramètres de l’histoire**, trouve **Mentions**.
2. Choisis la **Classification**.
3. Pour Jeunes adultes et Adultes, coche chaque raison qui s’applique, par exemple un langage cru ou des thèmes sombres. Le public voit les raisons avant de commencer.

## Les autres mentions

- **Fan fiction** et **Parodie**, quand l’histoire s’appuie sur l’œuvre de quelqu’un d’autre.
- **Parle de violences, d’abus ou de contrainte** : demande une classification Jeunes adultes ou Adultes et un avertissement sur le contenu.
- **Avertissement sur le contenu** : quelques mots à toi sur ce que contient l’histoire.
- **As-tu utilisé l’IA ?** : dis si l’IA a aidé, et comment.

Si la modération pense qu’une classification est fausse, elle peut la changer et te dit pourquoi. Elle ne change jamais les mots de l’histoire.$w$),
  ('how-to-reading-settings', $w$Réglages de lecture$w$, 'Modes d’emploi', false,
   $w$Rends les chapitres plus agréables à lire. Tes choix s’appliquent à chaque chapitre, sur chaque appareil.

## Les changer

1. Ouvre un chapitre.
2. Appuie sur **Réglages de lecture** (le bouton **Aa**).
3. Change ce que tu veux. Le chapitre change aussitôt, et tes choix s’enregistrent tout seuls.

## Ce que tu peux changer

- **Police** : Literata, Inter, OpenDyslexic ou Atkinson.
- **Taille du texte** : plus grande ou plus petite, ou **Utiliser la taille de l’appareil**.
- **Interligne** : Serré, Normal ou Large.
- **Largeur des lignes** : Étroite, Moyenne ou Large.
- **Papier** : Blanc, Sépia, Gris ou Noir. **Nuit à heures fixes** passe en mode nuit entre deux heures de ton choix.
- **Temps restant** : montre les minutes restantes du chapitre, dans la barre ou sur la page.
- **Règle de lecture** : une bande qui suit la ligne que tu lis.

Le bouton jour et nuit en bas de page change le reste du site.$w$),
  ('how-to-report-something', $w$Signaler quelque chose$w$, 'Modes d’emploi', false,
   $w$Signale tout ce qui ne respecte pas les règles ou la loi. Une personne de l’équipe de modération lit chaque signalement.

## Signaler depuis l’appli

1. Trouve le bouton **Signaler** à côté de l’histoire, du chapitre, du commentaire, du profil, de l’image, du message, de la discussion ou de l’espace.
2. Sous **Pourquoi ?**, choisis la raison qui convient le mieux.
3. Ajoute quelques mots sous **Autre chose ? (facultatif)** si cela aide.
4. Appuie sur **Envoyer le signalement**.

La personne que tu signales n’apprend pas qui l’a signalée.

## Sans compte

Tout le monde peut utiliser le [formulaire public de signalement](/report). Les autorités envoient les injonctions de retrait par le même formulaire.

## La suite

Une personne de la modération décide et t’informe. Suis chaque signalement dans [Signalements et décisions](/my-reports). [Signalements et sécurité](/help/reporting-and-safety) explique les décisions et les réclamations.

En danger en ce moment ? Appelle le numéro d’urgence local. Dans l’UE, c’est le 112.$w$),
  ('how-to-run-class-competitions', $w$Concours de classe, points et diplômes$w$, 'Modes d’emploi', false,
   $w$Ces outils marchent dans un [espace de classe](/help/how-to-class-space). Seule la personne qui enseigne dans la classe les lance et les gère.

## Organiser un concours

1. Dans les paramètres de la classe, indique le **Niveau de la classe**.
2. Sur la page de la classe, appuie sur **Lancer un concours de classe**.
3. Donne-lui un nom, des dates et de 1 à 6 critères, puis appuie sur **Ouvrir le concours**.
4. À la fin, appuie sur **Évaluer les participations** et note chacune d’elles.
5. Choisis un seul gagnant ou une seule gagnante et, si tu veux, des finalistes, puis appuie sur **Publier les résultats**. Ensuite, les résultats ne peuvent plus changer.

C’est toujours la personne qui enseigne qui choisit. L’appli ne le fait jamais. Avant la 8e année d’école (4e en France), il n’y a ni gagnant ni finaliste : chaque élève inscrit reçoit la mention A participé.

## Participer comme élève

Ouvre la page de la classe et appuie sur **Participer au concours**. La participation est facultative, et tu peux te retirer jusqu’à la fin des inscriptions. Les critères sont sur la même carte dès le début.

## Donner des points de classe

Les points de classe sont désactivés jusqu’à ce que la personne qui enseigne les active. Chaque élève reçoit alors des points chaque semaine, à donner aux chapitres de ses camarades.

1. Lis le chapitre d’un ou d’une camarade jusqu’au bout.
2. Choisis les points, ajoute un petit mot si tu veux et appuie sur **Donner des points**.

La personne qui a écrit le chapitre voit les points et le mot, jamais qui les a donnés. Seule la personne qui enseigne voit les totaux, et il n’y a pas de classement. Les points non donnés le dimanche à 23 h 59, heure de Roumanie, sont perdus.

## Signer des diplômes

Après la publication des résultats, appuie sur **Délivrer les diplômes**, vérifie la liste et appuie sur **Approuver et signer**. Le nom de la personne qui enseigne est imprimé sur chacun.

Un diplôme porte le nom de plume, ou le nom d’utilisateur s’il n’y a pas de nom de plume. Pour des copies papier avec les vrais noms, utilise **Exporter avec les vrais noms**. Les noms vont seulement dans les PDF, et nous ne les enregistrons jamais.

## Trouver ou vérifier un diplôme

Les élèves trouvent les leurs dans les [Paramètres](/settings), sous **Diplômes**. Chaque diplôme montre une adresse web et un code. Tout le monde peut ouvrir l’adresse et saisir le code pour voir si le diplôme est authentique.$w$),
  ('how-to-schedule-chapters', $w$Programmer des chapitres$w$, 'Modes d’emploi', false,
   $w$Écris à l’avance et laisse les chapitres paraître tout seuls, au jour et à l’heure de ton choix.

## Programmer un chapitre

1. Ouvre le chapitre dans l’éditeur.
2. Appuie sur **Publier le chapitre**. Sous **Quand publier**, choisis **Plus tard**.
3. Choisis la date et l’heure. C’est l’heure de cet appareil, et le chapitre paraît dans les 5 minutes qui suivent.
4. Appuie sur **Programmer le chapitre**.

**Gérer les chapitres** le montre comme **Programmé**, avec l’heure de sa parution. Tu peux programmer jusqu’à un an à l’avance.

## Changer ou annuler

Ouvre le chapitre, choisis une nouvelle heure et programme-le de nouveau, ou appuie sur **Annuler la programmation** pour le garder comme brouillon.

## Changer l’ordre

Dans **Gérer les chapitres**, fais glisser un chapitre par sa poignée ou appuie sur **Plus tôt** ou **Plus tard**. Les numéros des chapitres suivent l’ordre. Une confirmation est demandée avant de déplacer un chapitre publié, parce que le public voit aussitôt les nouveaux numéros.$w$),
  ('how-to-start-a-story', $w$Commencer une histoire et publier un chapitre$w$, 'Modes d’emploi', false,
   $w$Une histoire commence comme un brouillon privé, caché tant qu’aucun chapitre n’est publié.

## Commencer l’histoire

1. Ouvre [Écrire](/write) et choisis **Nouvelle histoire**. Le formulaire a des étapes courtes, et **Suivant** ouvre la prochaine.
2. Donne-lui un titre et un résumé : quelques lignes que le public voit avant de l’ouvrir.
3. Choisis la langue de l’histoire, une catégorie et quelques tags.
4. Choisis une classification. [Classifications et mentions](/help/how-to-ratings-and-labels) explique chacune d’elles.
5. Choisis une couverture, ou garde la couverture automatique. [Couvertures et images](/help/how-to-covers-and-pictures) montre les choix.
6. Choisis qui peut la lire : **Publique**, **Non répertoriée** (seulement les personnes qui ont le lien) ou **Privée**.
7. Appuie sur **Créer et écrire le chapitre 1**.

## Écrire et publier le chapitre 1

1. Écris le chapitre. Le brouillon s’enregistre pendant que tu écris ; attends « Enregistré » avant de partir.
2. Appuie sur **Publier le chapitre**, garde **Maintenant** et confirme.
3. Une histoire publique est maintenant visible par tout le monde. Tes abonnés reçoivent une notification quand **Prévenir les abonnés** est activé.

## Ajouter d’autres chapitres

Depuis [Écrire](/write), ouvre **Gérer les chapitres** de l’histoire et choisis **Nouveau chapitre**. Pour publier plus tard, voir [Programmer des chapitres](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Préparer une histoire avec Story Atlas$w$, 'Modes d’emploi', false,
   $w$Story Atlas garde le plan de chaque histoire à côté de ses chapitres. Personne d’autre ne le voit.

## L’ouvrir

1. Ouvre [Écrire](/write).
2. Appuie sur **Story Atlas** en haut, puis choisis l’histoire.
3. Choisis une section dans la liste et commence à la remplir. Elle s’enregistre pendant que tu écris.

## Les sections

- **En un coup d’œil** : de quoi parle l’histoire, quelle longueur elle doit avoir et où tu en es.
- **Personnages** : tout le monde dans l’histoire, avec des notes et des images.
- **Relations** : les liens entre les personnages, en liste, en carte ou en arbre généalogique. Ajoutes-en une sur un personnage et elle s’affiche sur les deux.
- **Univers** : les lieux, les objets, les groupes et les règles.
- **Intrigue** : le plan des chapitres, dans l’ordre.
- **Idées** : des notes à reprendre plus tard.
- **Promotion** : la présentation, un texte de quatrième de couverture et des notes de lancement.
- **Public** : ce que le public peut voir.

Le plan reste privé tant qu’aucune partie n’est activée sous **Public** ; cette partie s’affiche alors avec l’histoire publiée. Le plan d’une histoire part avec elle quand tu [télécharges tes données](/help/how-to-download-data).$w$),
  ('how-to-use-the-library', $w$Garder des histoires dans la Bibliothèque$w$, 'Modes d’emploi', false,
   $w$La Bibliothèque garde les histoires que tu lis et l’endroit où s’est arrêtée ta lecture.

## Garder une histoire

1. Ouvre la page de l’histoire et appuie sur **Ajouter à la bibliothèque**.
2. Sous **Bibliothèque**, choisis **À lire plus tard**.

Le bouton indique maintenant **Dans la bibliothèque**.

## La retrouver

Ouvre **Bibliothèque** dans la barre du haut. Elle a quatre onglets :

- **Étagères** : les étagères que tu crées.
- **Listes de lecture** : les histoires triées en **En cours**, **À lire** et **Lu**.
- **Suivis** : les personnes, les histoires, les genres et les tags que tu suis.
- **Historique** : les histoires que tu as commencées. Appuie sur **Continuer** pour reprendre au même endroit.

Une histoire que tu ouvres va toute seule dans **En cours**. Une histoire lue jusqu’au bout va dans **Lu**.

## Créer une étagère

Une étagère réunit des histoires qui vont ensemble.

1. Sur la page d’une histoire, appuie sur **Ajouter à la bibliothèque**, puis sur **Nouvelle étagère**.
2. Écris un nom et appuie sur **Créer l’étagère**. L’histoire s’y place.

Pour ajouter une autre histoire, ouvre sa page, appuie sur le même bouton et choisis l’étagère.

## Choisir qui voit une étagère

Une nouvelle étagère est privée. Ouvre-la et trouve **Qui la voit**. **Toi seulement** la garde privée. **Toute personne qui a le lien** montre son nom, ses histoires et ton nom d’utilisateur, et l’affiche sur ton profil.

Les étagères sont privées jusqu’à 18 ans. À partir de 18 ans, tu choisis celles que les autres voient.

## Renommer ou supprimer une étagère

Ouvre l’étagère et appuie sur **Renommer** ou **Supprimer l’étagère**. La supprimer ne supprime pas les histoires.

## Fixer un objectif de lecture

Dans **Étagères**, appuie sur **Fixer un objectif** et choisis combien d’histoires lire chaque mois. Une histoire compte quand elle arrive dans **Lu**. Personne d’autre ne voit l’objectif.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Écrire des poèmes, des pièces et des traductions$w$, 'Modes d’emploi', false,
   $w$Chaque chapitre a une mise en page. Elle décide comment le texte s’affiche pour le public.

## Choisir la mise en page

Ouvre un chapitre dans l’éditeur. Sous **Mise en page**, choisis **Prose**, **Pièce** ou **Poème**.

## Écrire un poème

- Appuie sur Entrée pour un nouveau vers et deux fois sur Entrée pour une nouvelle strophe.
- Appuie sur Tab pour décaler un vers.
- Sous **Ce poème**, choisis à gauche ou au centre et active **Numéros des vers** si le public en a besoin.

Choisis la catégorie **Poésie** quand tu commences une histoire, et elle devient un recueil de poèmes. Un poème peut avoir une classification plus haute que le recueil, jamais plus basse.

## Écrire une pièce

1. Écris le nom d’un personnage et appuie sur Entrée. La ligne suivante est sa réplique.
2. Appuie de nouveau sur Entrée pour le nom suivant.
3. Commence une ligne par ( pour une didascalie.

Sous **Personnages**, appuie sur **Ajouter un personnage** pour dresser la liste. Le public la voit sur la page de l’histoire.

## Traduire une histoire

Seule la personne qui a écrit l’histoire peut ajouter une traduction. Pour traduire, il faut une tablette ou un ordinateur, parce que l’original est à côté de la traduction.

1. Ouvre les paramètres de l’histoire et trouve **Langues et classe**. Appuie sur **Gérer les langues**.
2. Sous **Ajouter une langue**, choisis la langue, écris le titre et appuie sur **Ajouter la langue**.
3. Appuie sur **Traduire** à côté d’un chapitre et écris.
4. Appuie sur **Publier en** avec le nom de la langue. Le chapitre original doit paraître d’abord.

On change de langue depuis n’importe quel chapitre. Les J’aime et les lectures de chaque langue s’additionnent sur une seule histoire. Un chapitre sans traduction renvoie à l’original.$w$),
  ('inbox-and-notifications', $w$Utiliser la Boîte de réception et choisir les notifications$w$, 'Modes d’emploi', false,
   $w$La Boîte de réception réunit les conversations et les avis. Un nombre à côté de **Boîte de réception**, dans la barre du haut, montre combien sont nouveaux.

## Trouver ce qu’il te faut

- **Tout** : les conversations et les avis ensemble.
- **Messages** : les conversations privées.
- **Notifications** : les réponses, les commentaires, les nouveaux chapitres, les nouveaux abonnés et les décisions de l’équipe de modération.
- **Demandes** : les premiers messages de personnes que tu ne suis pas.

Dans **Notifications**, appuie sur **Tout marquer comme lu** quand tu les as vus.

## Répondre à un commentaire

Ouvre l’avis, écris dessous et appuie sur **Répondre**. La réponse va dans le chapitre, où tout le monde la voit. Ce n’est pas un message privé.

## Répondre à une demande

Appuie sur **Accepter**, **Refuser** ou **Bloquer**. Une personne refusée n’est pas prévenue.

## Choisir les e-mails à recevoir

Ouvre les [Paramètres](/settings#notifications) et trouve **Notifications**. Pour chaque type, choisis **Aussitôt**, **Résumé du jour** ou **Désactivé**. Le résumé du jour est un seul e-mail le matin, seulement s’il s’est passé quelque chose. Désactiver un e-mail ne désactive pas l’avis dans la Boîte de réception.

Les e-mails sur le compte, la sécurité et les changements des textes juridiques partent toujours.

## E-mails sur les messages

Dans les [Paramètres](/settings#messages), ouvre **Confidentialité et sécurité** et trouve **E-mails sur les messages**. Ces e-mails disent qui a écrit, jamais ce que la personne a écrit.

Les heures calmes les retiennent jusqu’au matin. Avant 18 ans, les heures calmes sont toujours activées et vont de 22 h 00 à 7 h 00, heure de Roumanie.$w$),
  ('join-as-a-teenager', $w$S’inscrire à l’adolescence$w$, 'Pour commencer', true,
   $w$Les membres qui n’ont pas l’âge du consentement au traitement de leurs données dans leur pays ont besoin de l’accord d’un parent ou responsable légal avant de publier. Cet âge est de 16 ans en Roumanie. « Les âges par pays », sous les [Conditions d’utilisation](/legal/terms), donne les autres.

## Pourquoi on demande la date de naissance

Elle décide quelles histoires tu vois et quelles protections sont activées. Aucun autre membre ne la voit. Elle doit être vraie. Si nous en doutons, nous demandons d’abord une preuve. Une fausse date entraîne la fermeture du compte.

## Demander à un parent ou responsable légal

1. Saisis son adresse e-mail et appuie sur **Envoyer l’e-mail**.
2. Cette personne ouvre le lien et répond.
3. Après son oui, tu peux publier, commenter et envoyer des messages, dans les forums comme en privé.

La lecture marche pendant l’attente. Le compte et ses données sont supprimés si cette personne dit non ou ne répond pas dans les 14 jours. Un parent ou responsable légal peut retirer son accord à tout moment, et le compte passe alors en lecture seule.

## La vérification de l’âge au Royaume-Uni, en Australie et au Brésil

Là-bas, la loi demande une vérification de l’âge. Didit estime l’âge à partir d’un selfie, et nous ne recevons jamais la photo. Tant que la vérification n’est pas réussie, tu peux seulement lire. Sans vérification réussie ni justificatif d’âge, le compte est supprimé après 14 jours.

## Quand la vérification ne correspond pas

Nous ne fermons jamais un compte seulement à cause de l’estimation faite à partir du selfie. Appuie sur **Envoyer un justificatif** et envoie un document qui montre la date de naissance. Montre le document entier, sans rien cacher. Pas de pièce d’identité ? Un parent ou responsable légal peut envoyer la sienne avec l’acte de naissance. Une personne le vérifie, en général en 2 jours ouvrés. Le fichier est supprimé après la décision, au plus tard après 30 jours.

## La date de naissance est fausse

[Écris-nous](/contact). Les membres ne peuvent pas la changer eux-mêmes. Nous la corrigeons quand nous avons la conviction que la nouvelle date est juste.

## Protections pour les moins de 18 ans

- Un adulte ne peut jamais envoyer de message à un membre de moins de 16 ans.
- À 16 ou 17 ans, les messages d’adultes restent désactivés, sauf si tu les actives.
- Les histoires classées au-dessus de ton âge restent masquées.
- Seuls les membres de 18 ans et plus peuvent publier des histoires classées Adultes.$w$),
  ('night-mode-and-contrast', $w$Mode nuit, contraste élevé et moins de mouvement$w$, 'Modes d’emploi', false,
   $w$Ces choix changent l’apparence de tout le site. Ils sont enregistrés dans le compte et te suivent donc sur chaque appareil.

## Activer le mode nuit

Appuie sur **Nuit** en bas de page. Le même bouton indique **Jour** quand tu veux revenir.

Pour plus de choix, ouvre les [Paramètres](/settings#reading), puis **Lecture et apparence**. Sous **Mode**, choisis **Clair**, **Nuit** ou **Comme l’appareil**.

## Rendre le texte plus facile à voir

Au même endroit, active **Contraste élevé**. Les pages deviennent toutes blanches, ou noires la nuit, avec un texte et des bords plus foncés le jour.

## Arrêter les animations

Active **Moins de mouvement**. Les animations s’arrêtent, et les pages changent d’un coup.

## Si un réglage reste activé

Le téléphone ou l’ordinateur demande déjà plus de contraste ou moins de mouvement, et le site le suit. Pour le changer, utilise les réglages de l’appareil.

Pour changer la police et la taille du texte dans les chapitres, voir [Réglages de lecture](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Les formules et Pro gratuit$w$, 'Modes d’emploi', false,
   $w$Il y a trois formules : Gratuit, Pro et Premium. Les paiements n’ont pas commencé : chaque membre utilise donc gratuitement les fonctions de Premium.

## Voir la formule d’un compte

Ouvre les [Paramètres](/settings#plan) et trouve **Formule**. Tu y vois le nom de la formule, pourquoi le compte l’a et la date où elle se termine.

## Qui reçoit Pro gratuitement

- Les personnes qui s’inscrivent avec une invitation reçoivent Pro gratuitement pendant 24 mois.
- Toutes les personnes qui s’inscrivent au plus tard le 31 janvier 2027 le reçoivent gratuitement pendant 12 mois.

Pro s’ajoute à la création du compte : il n’y a donc aucun code à saisir.

## Comparer les formules

La [page des formules](/c/plans) montre ce que contient chacune.

## Ce que devient le travail déjà fait

Les histoires et les plans d’histoire déjà écrits restent et peuvent toujours être modifiés, même s’ils dépassent une limite de la formule Gratuit.$w$),
  ('reporting-and-safety', $w$Signalements et sécurité$w$, 'Sécurité', true,
   $w$## Signaler quelque chose

Chaque histoire, chapitre, commentaire et profil a un bouton **Signaler**. Choisis ce qui ne va pas, ajoute quelques mots si tu veux et envoie. Une personne de notre équipe de modération lit chaque signalement.

Tu peux aussi [signaler quelque chose sans compte](/report). Les autorités envoient les injonctions de retrait par le même formulaire.

## La suite

Une personne de la modération décide de la suite et te dit pourquoi. Si nous masquons ou retirons quelque chose, la personne qui l’a publié reçoit un exposé des motifs et peut faire une réclamation. Tu peux suivre tes signalements dans [Signalements et décisions](/my-reports).

## Si tu es en danger

Si toi ou quelqu’un d’autre êtes en danger en ce moment, appelle le numéro d’urgence local. Dans l’UE, c’est le 112.$w$),
  ('rules-walkthrough-1-kindness', $w$Traite les gens avec bienveillance$w$, 'Règles de la communauté', true,
   $w$Chaque histoire ici est écrite par une vraie personne. Dis ce qui t’a plu et ce qui n’a pas marché pour toi, en parlant du texte, jamais de la personne qui l’a écrit.

Pas d’insultes, de menaces ni d’attaques en groupe. Si tu ne le dirais pas en face, ne le publie pas.$w$),
  ('rules-walkthrough-2-privacy', $w$Garde tes informations personnelles pour toi$w$, 'Règles de la communauté', true,
   $w$Ne partage pas ton numéro de téléphone, ton adresse e-mail, ton adresse ni ton école, et ne demande ceux de personne.

Si quelqu’un propose de continuer la conversation ailleurs ou de te rencontrer, parles-en à un adulte de confiance et signale-le.$w$),
  ('rules-walkthrough-3-ratings', $w$Les classifications mettent chaque histoire à sa place$w$, 'Règles de la communauté', true,
   $w$Chaque histoire a une classification : Tout public, Jeunes adultes ou Adultes. Tu vois seulement les histoires classées pour ton âge.

Quand tu écris, choisis la classification qui convient. Si une histoire semble mal classée, signale-la.$w$),
  ('rules-walkthrough-4-report', $w$Signale ou bloque quand quelque chose ne va pas$w$, 'Règles de la communauté', true,
   $w$Chaque histoire, commentaire, message et profil a le bouton **Signaler**. L’équipe de modération lit chaque signalement, et la personne que tu signales n’apprend pas qui l’a envoyé.

Avec **Bloquer**, aucun de vous ne voit plus les histoires de l’autre, et l’autre personne ne peut ni trouver ton profil, ni te suivre, ni t’envoyer de message. Elle n’est pas prévenue.$w$),
  ('warnings-limits-and-appeals', $w$Avertissements, limites et réclamations$w$, 'Sécurité', true,
   $w$Quand quelque chose ne respecte pas les règles, une personne de notre équipe décide de la suite. Nous te disons pourquoi, et tu peux faire une réclamation. Nous attendons seulement quand la loi nous le demande, par exemple pendant une enquête de police.

## Voir une décision

Ouvre [Signalements et décisions](/my-reports). Chaque décision dit ce que nous avons fait, pourquoi, quelle règle est concernée et comment nous l’avons trouvé.

## L’effet d’une sanction

Pour la plupart des règles, nous donnons d’habitude d’abord un avertissement. Chaque manquement compte comme une sanction, qui reste 12 mois sur le compte.

1. **Première sanction** : un avertissement, et nous expliquons ce qu’il faut changer.
2. **Deuxième sanction** : un avertissement et une limite pendant 7 jours, par exemple pas de commentaires ni de messages.
3. **Troisième sanction** : un avertissement et une suspension de 30 jours. Tu peux toujours te connecter, lire, faire une réclamation et télécharger tes données. Tu ne peux ni publier, ni commenter, ni envoyer de message.
4. Après trois sanctions, le manquement suivant ferme le compte. Tu ne peux pas en ouvrir un autre tant que dure l’exclusion.

Un manquement grave peut sauter des étapes.

## Quand un compte ferme aussitôt

Tout manquement peut fermer un compte sans avertissement. Ne pas respecter la loi ou les règles de sécurité le ferme toujours. Par exemple : du tort fait à un enfant, de vraies menaces, une fausse date de naissance ou le contournement d’une vérification de l’âge. Les [Règles de la communauté](/legal/guidelines) donnent la liste complète.

## Contester une décision

Les réclamations sont gratuites. Tu as six mois à partir de la décision.

1. Ouvre [Signalements et décisions](/my-reports) et trouve la décision.
2. Appuie sur **Contester la décision**.
3. Écris pourquoi la décision est fausse et appuie sur **Envoyer la réclamation**.

Si possible, une autre personne de la modération l’examine. Nous t’écrivons avec le résultat et les raisons. Si nous nous sommes trompés, nous annulons la décision aussitôt.

Si tu ne peux pas te connecter, [écris-nous](/contact).

Si tu as signalé quelque chose et que tu n’es pas d’accord avec notre réponse, tu peux aussi faire une réclamation. [Écris-nous](/contact) dans les six mois.

## Ce que nous ne faisons jamais

Notre équipe ne modifie jamais tes mots et n’écrit jamais un nouveau titre à ta place.$w$),
  ('writers-rights', $w$Les droits de celles et ceux qui écrivent$w$, 'Droits', false,
   $w$Les histoires restent aux personnes qui les écrivent. Les [conditions](/legal/terms) le disent en entier ; voici les réponses courtes.

## À qui appartient ce que j’écris ?

À toi. Tu gardes le droit d’auteur sur tes histoires, poèmes, essais, commentaires, messages et images, ainsi que tes droits moraux : que ton nom soit cité comme tu le choisis et que ton œuvre reste entière.

## Que vous permet une publication ici ?

Seulement de montrer l’œuvre au public, là où tu le choisis. Nous ne pouvons pas la vendre, l’imprimer, la traduire, l’utiliser dans notre publicité en dehors de l’appli ni la donner à quelqu’un d’autre. Si un jour nous le voulons, nous te le demandons d’abord, séparément et par écrit. Il y a une exception : si une histoire est signalée et que notre équipe de modération ne sait pas lire sa langue, une machine peut la traduire pour elle, uniquement pour décider de la suite à donner au signalement. Nous ne l’utilisons pas pour entraîner une IA, et nous ne laissons personne d’autre le faire.

## Votre équipe peut-elle changer mes mots ?

Non, même si tu le demandes. Si une partie d’une histoire ne respecte pas la loi ou les règles, la modération peut masquer l’histoire ou couper ce passage exact, en laissant « [Retiré par l’équipe de modération] », et te dit pourquoi. Tu peux [contester la décision](/help/reporting-and-safety).

## Qui décide qui peut lire une histoire ?

Toi. Dans **Paramètres de l’histoire**, choisis **Publique**, **Non répertoriée** (seulement les personnes qui ont le lien) ou **Privée**.

## Puis-je emporter mes histoires ?

Oui, à tout moment : [Télécharger les données et les histoires](/help/how-to-download-data) donne chaque histoire en fichier Word et en PDF.

## Puis-je tout supprimer ?

Oui. [Supprime le compte](/help/how-to-delete-account) et les histoires disparaissent avec lui.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'fr',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$Qu’est-ce que {{productName}} ?$w$, 'home', false, 0,
   $w${{productName}} est un site gratuit pour lire et écrire des histoires, des poèmes, des pièces de théâtre et des essais. On y publie un chapitre à la fois, et chaque personne garde les droits sur ce qu’elle écrit. On commente une phrase, on discute dans les forums et on lit {{classicsCount}} classiques en entier sans compte. Les enseignants peuvent ouvrir un espace privé pour une classe.$w$),
  ('is-it-free', $w${{productName}} est-il gratuit ?$w$, 'both', false, 1,
   $w$Oui. Lire, écrire et commenter restent gratuits. Si tu t’inscris au plus tard le 31 janvier 2027, Pro est gratuit pendant 12 mois, ou 24 avec un lien d’invitation.$w$),
  ('who-owns-my-story', $w$À qui appartient une histoire ?$w$, 'both', false, 2,
   $w$L’histoire appartient à la personne qui l’écrit. Publier sur {{productName}} donne seulement à {{productName}} la permission de la montrer, et cette permission prend fin quand l’histoire est supprimée. La même histoire peut aussi être publiée ailleurs. [Conditions d’utilisation](/legal/terms)$w$),
  ('ai-training', $w$Les histoires servent-elles à entraîner une IA ?$w$, 'both', true, 3,
   $w$Non. {{productName}} n’utilise jamais les histoires pour entraîner une IA et ne les vend jamais. Le site demande aussi aux robots d’IA de ne pas collecter les chapitres, comme le disent les Conditions d’utilisation. [Conditions d’utilisation](/legal/terms)$w$),
  ('who-can-join', $w$Qui peut s’inscrire ?$w$, 'both', true, 4,
   $w$Toute personne assez âgée dans son pays peut s’inscrire ; l’âge change d’un pays à l’autre. Certains membres plus jeunes ont aussi besoin de l’accord d’un parent ou responsable légal. Au Royaume-Uni, en Australie et au Brésil, il y a en plus une vérification de l’âge.$w$),
  ('age-check', $w$Comment vérifiez-vous l’âge ?$w$, 'both', true, 5,
   $w$Tu donnes ta date de naissance complète à l’inscription. Une fausse date entraîne la fermeture du compte. Au Royaume-Uni, en Australie et au Brésil, il y a en plus une vérification de l’âge.$w$),
  ('keeping-safe', $w$Comment protégez-vous les membres ?$w$, 'both', true, 6,
   $w$Une personne lit chaque signalement et explique la décision. Les classifications masquent les histoires qui ne sont pas pour l’âge de la personne qui lit. Un adulte ne peut jamais envoyer de message à un membre de moins de 16 ans.$w$),
  ('how-do-ads-work', $w$Y a-t-il de la publicité ?$w$, 'both', false, 7,
   $w$Il n’y a pas de publicité en ce moment. Si elle revient, elle ne sera jamais personnalisée et ne s’affichera jamais dans une histoire ni dans une classe.$w$),
  ('class-space', $w$Qu’est-ce qu’un espace de classe ?$w$, 'both', false, 8,
   $w$Un espace de classe est un espace privé pour une seule classe. Les élèves entrent avec un code donné par la personne qui enseigne, et personne en dehors de la classe ne peut le voir. Un espace de classe ne montre jamais de publicité.$w$),
  ('read-without-account', $w$Peut-on lire sans compte ?$w$, 'both', false, 9,
   $w$Oui, en partie. Les classiques s’ouvrent en entier. Les autres histoires montrent le début de chaque chapitre, et un compte gratuit ouvre le reste. Il ajoute aussi les commentaires, les abonnements et une bibliothèque.$w$),
  ('pro-and-premium', $w$Qu’ajoutent Pro et Premium ?$w$, 'both', false, 10,
   $w$Pro ajoute plus d’étagères, un historique des versions plus long et des statistiques plus complètes. Premium n’a ni publicité ni limites. La lecture hors connexion arrive avec les applis. Tant que les formules n’ont pas commencé, chaque membre a gratuitement toutes les fonctions de Premium.

[Voir les formules](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'fr', $w${
  "lede": "Écris et publie des histoires, des poèmes et des essais en ligne, un chapitre à la fois. Lis d’autres plumes et des milliers de classiques, gratuitement.",
  "stay": {
    "note": "Cette phrase m’a coupé le souffle.",
    "cards": [
      {
        "body": "{{classicsCount}} classiques, de Victor Hugo à Jules Verne. Tu peux les lire sans compte.",
        "link": "Découvrir les classiques",
        "title": "Lire des classiques gratuitement"
      },
      {
        "body": "Attends-toi à des surprises : les avis reçus rendent ton monde imaginaire un peu meilleur.",
        "link": "Découvrir les commentaires",
        "title": "Un avis sur une seule phrase"
      },
      {
        "body": "Les élèves découvrent le métier d’écrire.",
        "link": "Pour l’enseignement",
        "title": "Fait pour les classes"
      }
    ],
    "answer": "Merci ! C’était la plus dure à écrire.",
    "heading": "Ce que tu reçois, gratuitement"
  },
  "steps": {
    "items": [
      {
        "body": "Avec Google, Microsoft, Discord ou une adresse e-mail. L’âge minimum change selon le pays.",
        "title": "S’inscrire gratuitement"
      },
      {
        "body": "Tu reçois des histoires qui te correspondent.",
        "title": "Choisir des genres"
      },
      {
        "body": "Lis-en un, ou commence le tien. Publie quand c’est prêt.",
        "title": "Lire ou écrire un chapitre 1"
      }
    ],
    "button": "S’inscrire gratuitement",
    "heading": "Commencer en 3 étapes"
  },
  "search": {
    "title": "Lire et écrire des histoires et des poèmes en ligne",
    "hidden": false,
    "description": "Lis gratuitement des histoires, des poèmes et des classiques en ligne. Écris une histoire, publie-la chapitre par chapitre et parles-en avec d’autres."
  },
  "closing": {
    "body": "Ce n’est pas grave si tu ne sais pas par où commencer. Les guides d’écriture gratuits montrent comment commencer une histoire, écrire des dialogues, finir un chapitre et préparer la publication.",
    "heading": "Toute histoire commence emmêlée.",
    "primaryButton": "Commencer à écrire",
    "secondaryButton": "Lire les guides d’écriture"
  },
  "eyebrow": "",
  "heroNote": "Lire et écrire, c’est gratuit.",
  "factsLine": "Des commentaires sur chaque ligne · Aucune IA entraînée sur les histoires · Inscription gratuite",
  "storyParts": {
    "lede": "Découvre ce que {{productName}} sait faire.",
    "read": {
      "tab": "Lire",
      "body": "Lis où que tu sois. Inscris-toi aujourd’hui et ton marque-page reste à la bonne page.",
      "link": "Commencer à lire",
      "heading": "Lis des histoires gratuites en ligne, chapitre par chapitre"
    },
    "write": {
      "tab": "Écrire",
      "body": "Une histoire dort dans ton appli de notes ? Donne-lui une couverture et publie le chapitre 1. Ou partage la recette secrète de ta grand-mère.",
      "link": "En savoir plus sur l’écriture",
      "button": "Garder : inscription gratuite",
      "heading": "Écris et partage tes histoires en ligne"
    },
    "classes": {
      "tab": "Classes",
      "body": "En lisant et en écrivant, les élèves développent leur imagination et leur vocabulaire. Un espace pour les cours de langue, les ateliers d’écriture et les écoles.",
      "link": "Pour l’enseignement",
      "figure": "10",
      "points": [
        "Devoirs",
        "Concours",
        "Diplômes"
      ],
      "heading": "Un espace d’écriture privé pour chaque classe",
      "figureLabel": "points de classe par semaine pour les textes remarquables"
    },
    "heading": "Tout ce qu’il faut à une histoire",
    "together": {
      "tab": "Ensemble",
      "body": "Embellis la journée de quelqu’un qui écrit. Dis ce qui t’a plu et ce qui peut être amélioré. Dans les forums, on échange des avis et on parle des textes en cours d’écriture.",
      "line": "La dernière lettre était pour elle.",
      "link": "Découvrir Ensemble",
      "note": "Je ne l’avais pas vu venir.",
      "answer": "Merci ! Je l’ai réécrite quatre fois.",
      "heading": "Dis ce que tu penses à tes plumes préférées",
      "lineRest": "Elle avait lu les autres dans l’ordre, une par soir, pendant un an."
    }
  },
  "headlineFirst": "Lis plus. Écris plus.",
  "primaryButton": "Commencer à écrire",
  "headlineSecond": "Parles-en.",
  "secondaryButton": "Commencer à lire",
  "questionsHeading": "Avant de t’inscrire"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'fr',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Guides d’écriture',
   'Des guides courts et pratiques pour écrire des histoires, des poèmes et des pièces de théâtre, chacun avec un exercice à essayer.'),
  ('start', 1, 'Se lancer',
   'Commencer une histoire, trouver une idée et continuer.'),
  ('characters', 2, 'Personnages',
   'Des personnages auxquels on s’attache : ce qu’ils veulent, ce qui les arrête et ce qu’ils pourraient perdre.'),
  ('scenes-and-structure', 3, 'Scènes et structure',
   'Les dialogues, montrer et raconter, et des scènes qui font avancer l’histoire.'),
  ('serial-writing', 4, 'Écrire un feuilleton',
   'Des chapitres qu’on lit jusqu’au bout et des fins qui donnent envie de lire le suivant.'),
  ('poems-plays-non-fiction', 5, 'Poèmes, théâtre et non-fiction',
   'Premiers poèmes, premières pièces et histoires vraies, chacun avec sa propre forme.'),
  ('edit-and-share', 6, 'Corriger et partager',
   'Retravailler son brouillon, et donner et recevoir des retours utiles.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'fr', given.name, given.description, given.posting_hint
from (values
  ('community', 'Communauté', '',
   ''),
  ('writing-craft', 'L’art d’écrire', '',
   ''),
  ('reading', 'Lecture', '',
   ''),
  ('introductions', 'Présentations', 'Dis bonjour et raconte ce que tu écris',
   ''),
  ('first-chapters', 'Premiers chapitres', 'Des débuts et les 1 000 premiers mots d’une histoire',
   'Dans Premiers chapitres, publie 2 000 mots au maximum à la fois et précise quel genre d’avis tu attends.'),
  ('fantasy-and-sci-fi-openings', 'Débuts de fantasy et de science-fiction', '',
   ''),
  ('school-and-everyday-life', 'L’école et la vie de tous les jours', '',
   ''),
  ('long-reads', 'Textes longs (plus de 3 000 mots)', '',
   ''),
  ('poetry-swaps', 'Échanges de poèmes', '',
   ''),
  ('feedback-swap', 'Échanges d’avis', 'Échangez vos chapitres et donnez-vous des avis sincères',
   ''),
  ('worldbuilding', 'Création d’univers', 'Cartes, systèmes de magie et lieux inventés',
   ''),
  ('language-help', 'Aide en langue', 'Grammaire, accents et écriture en roumain ou en anglais',
   ''),
  ('book-talk', 'On parle de livres', 'Ce que tu lis et ce que tu en penses',
   ''),
  ('school-reading-list', 'Lectures scolaires', 'Parlez des livres à lire pour l’école',
   ''),
  ('contests', 'Concours', 'Concours d’écriture, idées d’écriture et défis',
   ''),
  ('essays-and-true-stories', 'Essais et histoires vraies', '',
   ''),
  ('essays-and-opinion', 'Essais et opinions', 'Essais personnels, textes d’opinion et comment construire un argument',
   ''),
  ('true-stories-and-memoir', 'Histoires vraies et mémoires', 'Écrire sur sa vie, sa famille et les lieux qu’on connaît',
   ''),
  ('help-and-ideas', 'Aide et idées', 'Questions sur l’application, bugs à signaler et idées de nouvelles fonctions',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'fr'
);

/* ---------- 5. The offer banner ---------- */

-- The French line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'fr', $w$Inscris-toi au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'fr'
  );

/* ---------- The words of the pages at /c/ ---------- */

-- Plans, About us and the other landing pages keep each language's words beside the English ones, in
-- every block and in the search fields (S1-E18-21). Each row names the page, the fingerprint (md5) of
-- the English words a block holds, and the French words for it. A block whose English a member of
-- staff changed in the meantime has another fingerprint: it stays as it is, readers get the whole
-- English page, and the page builder shows staff which texts are missing.
create temporary table landing_words (page_slug text, english_md5 text, words jsonb) on commit drop;
insert into landing_words (page_slug, english_md5, words) values
  ('about', '7a463916a928b9b7dd350b36ce35a0c6', '{"intro": "{{productName}} est une maison gratuite pour les histoires, les poèmes, les pièces et la non-fiction. On y publie chapitre par chapitre, on y lit et on en parle, et on peut y ouvrir un espace privé pour une classe. Voici qui le fait, pourquoi il existe et où il va.", "title": "Chaque histoire commence", "button_label": "Suivre le fil", "showcase_alt": "Des histoires sur {{productName}}, mélangées à chaque visite", "title_accent": "emmêlée."}'),
  ('about', '54a790c2b12719ea81119e7bfa80a7d9', '{"values": "Libre de créer | Histoires, poèmes, pièces et essais, dans tous les genres et toutes les langues. Écris ce que personne d’autre n’écrirait, et garde tous tes droits. | notebook | Photo : Nasim Keshmiri sur Unsplash\nRespect de la vie privée | Fait en Europe, avec une protection européenne de la vie privée. Pas de publicité qui te suit, pas de données vendues, et les histoires des membres n’entraînent jamais d’IA. | journal | Photo : Tamika Rybinski sur Unsplash\nLes yeux vers l’avenir | Aujourd’hui, c’est la première étape sur sept. Nous construisons pour la plume que tu auras dans dix ans, et pour le public qui ne te connaît pas encore. | road | Photo : Rafael Peier sur Unsplash", "vision": "Un monde où chacun peut écrire, où chacun peut lire et où l’on garde ce que l’on crée.", "heading": "Mission, vision et valeurs", "mission": "Réunir les personnes qui écrivent et celles qui lisent, dans un lieu où cultiver ensemble l’art de la littérature.", "vision_label": "Notre vision", "mission_label": "Notre mission"}'),
  ('about', '7161f78589e1fa128e6b8b5a0fee19be', '{"body": "Une personne lit chaque message et répond par e-mail.", "heading": "Des questions ou des idées ?", "button_label": "Nous contacter"}'),
  ('about', 'c4becf7a05dbce24b6aeb073276b5d06', '{"intro": "Si on arrive à prononcer Häagen-Dazs, on peut prononcer {{productName}}. Découvre ce que ça veut dire. C’est du roumain.", "quote": "Chaque histoire commence comme un nœud d’idées ; ici, elle devient un fil que l’on peut suivre.", "heading": "Que cache ce nom ?", "meanings": "Pelote de laine | Un ghem est une petite pelote de laine. Ajoute -otoc, et elle devient plus petite et plus douce. | yarn\nBoule de duvet | Un {{productName}} est une petite boule de peluche, comme on en trouve au fond d’une poche. | fluff\nChat en boule | Un chat endormi, roulé en {{productName}}. | cat\nPage froissée | Une page qu’on arrache d’un cahier, qu’on roule en boule et qu’on jette. Beaucoup de textes commencent par cette page. | paper"}'),
  ('about', 'aa041ebe7d6bb335f3463e4d1a6e7f63', '{"body": "Je voulais devenir écrivain ou journaliste. Sur des forums, des inconnus lisaient mes chapitres, se disputaient à propos de mes personnages et attendaient la suite. Pour un adolescent en Roumanie, c’était un monde tout neuf.\nDes années plus tard, j’ai commencé à écrire mon propre livre, et je n’ai trouvé aucun endroit qui faisait tout : écrire, préparer, trouver un public et parler des chapitres. Et garder mes droits, sans avoir peur qu’on copie ce que j’écrivais. C’est pour ça que j’ai commencé à en construire un.\nJe construis {{productName}} pour cet ado de 14 ans, et pour toutes les personnes qui ont une histoire perdue quelque part. J’aimerais qu’on ouvre {{productName}} dans les transports, pendant une pause ou en attendant un rendez-vous, au lieu de faire défiler de mauvaises nouvelles. Et qu’un jour on dise : c’est ici que j’ai trouvé ma voix.", "name": "Robert", "role": "Fondateur", "quote": "J’ai commencé à écrire à 14 ans. L’endroit qui m’a fait croire que c’était possible, c’était un forum de fan fiction sur Harry Potter.", "photo_alt": "Robert, le fondateur de {{productName}}, souriant, avec des lunettes et un pull rose sur un fond vert."}'),
  ('about', '476e55a23613dad3aa655374708bb9de', '{"body": "D’où que nous venions, quoi que nous croyions, nous avons tous envie d’être écoutés. Viens ici et partage tes pensées avec des gens qui te comprennent.", "heading": "Rencontre Robert", "statement": "{{productName}} est construit, dirigé et détenu par une personne **migrante** et **LGBTQIA+**.", "fact_lines": "globe | Roumain, vit en Suède depuis six ans.\nheart | Ouvertement queer. A été bénévole à CinemaQueer, le festival de cinéma queer de Stockholm.\ncap | A étudié la sociologie (Coventry), l’anthropologie sociale (Stockholm, avec un mémoire sur des Roumaines parties vivre à l’étranger) et les médias, la démocratie et les droits humains (Linnaeus). Étudie maintenant le management à Stockholm.\nchat | A travaillé dans les ressources humaines, la culture d’entreprise et la communication interne de sociétés internationales, en écrivant pour des collègues de plus de 30 pays.\nlanguages | Parle roumain, anglais, français et espagnol. Apprend le suédois.", "link_label": "Robert sur LinkedIn"}'),
  ('about', '716b105495a6a16be85a3be08dd65ed1', '{"body": "Chaque année, moins de jeunes lisent pour le plaisir, et des millions de personnes n’ont jamais appris à lire. La recherche montre un chemin : la lecture et l’écriture progressent ensemble. {{productName}} réunit donc les deux au même endroit. Écris un chapitre, trouve un public, puis lis la personne qui écrit à côté de toi.", "heading": "Pourquoi c’est important", "numbers": "28 | points perdus en lecture dans les pays de l’OCDE depuis 2015, le niveau le plus bas mesuré par PISA (OCDE, 2026).\n754 M | d’adultes dans le monde ne savent pas lire. Presque deux sur trois sont des femmes (Nations unies, 2025).\n1 sur 3 | des 8 à 18 ans au Royaume-Uni aime lire, le chiffre le plus bas en 20 ans (National Literacy Trust, 2025).\n2 → 1 | Les cours qui réunissent lecture et écriture améliorent les deux (Graham et al., 2018).", "sources": "OCDE, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nNations unies, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham et al., 2018 | https://doi.org/10.1002/rrq.194"}'),
  ('about', '303780b18e13a7e63cbcd5149e94ac6d', '{"note": "{{productName}} soutient les Objectifs de développement durable des Nations unies.", "goals": "4 | Éducation de qualité | Des histoires gratuites, des guides et des espaces de classe privés aident les jeunes à lire plus et à mieux écrire. **Cibles 4.6 et 4.7 :** l’alphabétisation et l’apprentissage pour tous.\n5 | Égalité entre les sexes | Presque deux adultes sur trois qui ne savent pas lire sont des femmes. Un lieu gratuit pour lire et écrire, modéré par des personnes, aide à réduire cet écart. **Cible 5.b :** des technologies qui donnent plus de pouvoir aux femmes.\n8 | Travail décent et croissance économique | On garde tous les droits sur son œuvre, et les prochaines étapes apportent du travail payé pour l’écriture, la correction et les métiers indépendants. **Cible 8.3 :** la créativité et les petites entreprises créatives.\n10 | Inégalités réduites | Lire et écrire gratuitement, dans toutes les langues, depuis tous les pays. Construit par un fondateur migrant et queer, pour des personnes souvent laissées de côté. **Cible 10.2 :** l’inclusion de tous.\n16 | Paix, justice et institutions efficaces | Une expression libre avec une modération faite par des personnes, une rédaction à venir et une bibliothèque publique gratuite au bout du chemin. **Cible 16.10 :** l’accès public à l’information.", "intro": "Cinq des Objectifs de développement durable des Nations unies correspondent à ce que {{productName}} fait chaque jour. Voici comment.", "heading": "Les objectifs de l’ONU que nous soutenons", "link_label": "À propos des objectifs"}'),
  ('about', '64f3dc066e75262c35abdea4d3628f03', '{"intro": "Vois où nous en sommes, le chemin parcouru et la suite.", "stops": "pen | 14 ans | Un forum de fan fiction | Robert publie des chapitres et des inconnus les lisent. L’idée naît : écrire avec un public.\nbook | Des années plus tard | Un livre, et aucun endroit pour tout faire | L’écriture, la préparation, le public et les droits étaient éparpillés entre trop d’outils. Il commence donc à en construire un.\npin | Étape 1 · Maintenant | La plateforme | Écriture, lecture, commentaires, forums, messages privés et espaces de classe, plus {{classicsCount}} classiques gratuits à côté des nouveaux textes. Ouverte partout dans le monde, faite en Europe avec une protection européenne de la vie privée. | now\nnews | Étape 2 | La rédaction | Les essais, les opinions et le journalisme ont leur propre section, et on peut envoyer des newsletters sans donner son adresse e-mail personnelle.\nhands | Étape 3 | Les indépendants | Correction, traduction, écriture pour d’autres : des indépendants trouvent du travail payé auprès de personnes qui écrivent, et on peut commander des scénarios et des pièces. Un prestataire agréé s’occupe de l’argent.\nbuilding | Étape 4 | Les maisons d’édition | Des maisons d’édition cherchent de nouvelles plumes et envoient des offres. Chaque auteur ou autrice choisit, et peut toujours publier ailleurs.\nbookmark | Étape 5 | Notre propre maison d’édition | Une maison d’édition à laquelle on propose son livre. Elle paie la correction, le graphisme et la promotion de chaque livre accepté, puis ouvre des journaux, pays par pays.\ncap | Étape 6 | Le monde universitaire | Des prépublications ouvertes, un tableau des places de doctorat et des revues avec leur propre évaluation par les pairs.\nlibrary | Étape 7 | Une bibliothèque gratuite | Une association à but non lucratif, séparée, pour une bibliothèque numérique gratuite ouverte à chaque élève, une école de lecture et, un jour, une université gratuite.", "heading": "Le chemin parcouru, et la suite", "end_when": "Ensuite", "end_title": "Pas encore écrit", "end_words": "Nous ne savons pas encore ce qui vient après la bibliothèque. Mais il y aura sûrement quelque chose, et tu peux nous aider à le faire exister.", "here_label": "Nous sommes ici"}'),
  ('about', '8e8cad7ee5e1a53c18bfae628358597f', '{"tiles": "key | Tu gardes tes droits | Chaque histoire appartient à la personne qui l’a écrite. Publie-la ailleurs, télécharge-la ou supprime-la à tout moment.\nno_ai | Les histoires n’entraînent jamais d’IA | Les histoires des membres ne servent jamais à entraîner une IA, et ne sont jamais vendues ni données pour cela.\neye_off | La publicité ne suit jamais personne | Elle n’est jamais personnalisée, jamais dans une histoire et jamais dans un espace de classe.\nperson_check | Des personnes à la modération, pas des robots | Une personne lit chaque signalement, décide de la suite et dit pourquoi.", "heading": "Nos promesses"}'),
  ('about', '9f8723eb25b183815e366dd4d643e8d3', '{"body": "{{productName}} a été fondé par Robert et est fait par une petite équipe indépendante. Les idées et les retours des membres décident directement de ce que nous construisons ensuite.\n{{productName}} ne gagne pas encore d’argent : chaque coup de main compte donc. Voici quatre façons d’aider.", "ways": "pen | Écrire, lire et partager | Publie un chapitre, laisse un commentaire sur une phrase que tu as aimée et envoie une histoire à quelqu’un. Chaque personne qui reste rend la prochaine étape possible.\ncode | Prêter un talent | Design, code, traduction, illustration, marketing, modération ou droit. Dis-nous ce que tu fais et combien d’heures tu as, et nous trouverons quelque chose.\nhands | Devenir partenaire | Écoles, bibliothèques, maisons d’édition, groupes d’écriture et associations pour la lecture : organisez avec nous un espace de classe, un concours ou un programme de lecture.\ncoins | Financer la prochaine étape | Fondations, investisseurs providentiels et fonds à impact qui aiment la lecture : nous aimerions vous montrer le plan des sept étapes.", "heading": "Fait par une petite équipe, façonné par ses membres", "button_label": "Écrire à {{contactEmail}}"}'),
  ('about', '5cd9a88f9523374408244ae3cd38aeeb', '{"title": "À propos : une maison pour écrire et lire", "description": "Un site gratuit pour les histoires, les poèmes, les pièces et la non-fiction, où l’on garde ses droits et où des personnes modèrent."}'),
  ('apps', 'd8f9abb7d22a29d730ea2ade5983df18', '{"intro": "{{productName}} est un site web aujourd’hui. Les applis pour téléphones, tablettes et ordinateurs viennent ensuite.", "title": "Les applis"}'),
  ('apps', '7b9ec399af30f4f40893fef84ca8a51b', '{"entries": [{"body": "Le compte créé sur le site marche aussi dans les applis.", "title": "Un seul compte"}, {"body": "Tout ce que tu écris ou gardes sur le site est aussi dans les applis.", "title": "Les mêmes histoires"}], "heading": "À quoi s’attendre"}'),
  ('apps', '14ab227f87ed3e5209fa81daedb58ecf', '{"body": "Lis et écris dans un navigateur, dès aujourd’hui.", "heading": "Commence sur le site", "button_label": "Commencer à lire"}'),
  ('book-clubs', '3281c77487d1b09a25763f03bffa54cd', '{"intro": "Donne un nom au groupe, choisis une couleur et écris les règles. L’espace s’ouvre tout de suite.", "title": "Crée un club de lecture ou un groupe d’écriture en ligne", "button_label": "Créer un espace"}'),
  ('book-clubs', 'bdc62d8eb5269e6a21fce03fd65130b1', '{"body": "Un livre par mois, au rythme de la personne qui prend le plus son temps.", "heading": "Le club des lectures tranquilles", "owner_name": "inkwolf", "space_rules": "Dis à quel chapitre tu en es.\nNe dévoile aucune fin dans un titre.\nPas fini ? Viens quand même.", "thread_lines": "À lire d’abord : comment marche le club | inkwolf | pinned\nChapitres 1 à 5 : à qui faire confiance ? | bookfox | dernière réponse hier\nJ’en suis encore au chapitre 2 | teo_ink | dernière réponse aujourd’hui"}'),
  ('book-clubs', '754ed2df9987509b5c14d913b362eb67', '{"cards": "Un club de lecture | Un livre, une discussion par chapitre et une règle pour ne rien dévoiler. | list | Chapitres 1 à 5 ; Chapitres 6 à 10 | yellow\nUn groupe d’écriture | Publie un chapitre, lis un chapitre, dis quelque chose d’utile. | message | Qui lit le mien cette semaine ? ; J’ai lu le tien dimanche. | pink\nLe public d’une histoire | La personne qui l’écrit ouvre un espace pour celles et ceux qui la suivent. | cover | La Chorale de la mine de sel | green\nDe l’aide pour modérer | Choisis qui modère, et ce que chaque personne peut faire. | checks | Répondre aux demandes ; Retirer un message | sky", "heading": "Pour quels clubs et quels groupes ?"}'),
  ('book-clubs', '7510f6a7cd6a941734223cd5bc455df0', '{"entries": [{"body": "Avec Google, Microsoft, Discord ou une adresse e-mail. L’âge minimum change selon le pays.", "title": "S’inscrire gratuitement"}, {"body": "Un nom, une couleur et trois règles suffisent.", "title": "Créer un espace"}, {"body": "Aux deux personnes qui disent toujours oui.", "title": "Envoyer le lien"}], "heading": "Commencer en 3 étapes"}'),
  ('book-clubs', '350e6d2d59203e05e7a595ff85c49283', '{"items": [{"answer": "Tout le monde peut lire les espaces pour les membres de 16 ans et plus. Les membres de moins de 16 ans ont leurs propres espaces, et la personne responsable choisit qui peut les lire.", "question": "Qui peut lire un espace ?"}, {"answer": "La personne responsable décide : on entre tout de suite ou sur demande, et elle choisit qui peut publier.", "question": "Qui peut entrer et publier ?"}, {"answer": "Oui. Chaque membre peut créer un espace.", "question": "Est-ce gratuit ?"}, {"answer": "Oui, à une personne qui modère l’espace.", "question": "Est-ce que je peux confier l’espace à quelqu’un d’autre ?"}], "heading": "Avant d’ouvrir la porte"}'),
  ('book-clubs', '4adb3f3f80ac683316084258b6c9fa4d', '{"links": "Lire | Trouver le prochain livre | /c/read\nEnsemble | Comment marchent les commentaires | /c/together", "heading": "À essayer aussi"}'),
  ('book-clubs', '5eaaf0627345c9f94272f98bdc45edc4', '{"body": "Crée un espace et envoie un lien.", "heading": "À deux, c’est déjà un groupe", "second_label": "Voir les forums"}'),
  ('book-clubs', '84d0905cf499f387c0257d2a0755dd06', '{"title": "Créer un club de lecture ou un groupe d’écriture", "description": "Crée un espace pour un livre, une série ou un groupe d’écriture. Choisis qui entre et qui publie, écris les règles et discute en ligne. C’est gratuit."}'),
  ('cookbooks', '40ba001148cbf8f6199ff2bab8d43c69', '{"intro": "Change les portions plus bas. Les quantités suivent.", "title": "Écris un livre de cuisine en ligne, une recette à la fois", "button_label": "S’inscrire gratuitement", "member_button_label": "Commencer un livre de cuisine"}'),
  ('cookbooks', 'e4fff643d62c5bf07a4fc2d07088c32e', '{"serves": "4", "heading": "La soupe de haricots de mamie", "ingredients": "300 | g | haricots blancs secs\n2 |  | oignons\n2 |  | carottes\n2 | tbsp | concentré de tomates\n2 | l | eau", "recipe_steps": "Faire tremper les haricots toute la nuit dans l’eau froide, puis les égoutter.\nCouvrir d’eau fraîche et faire bouillir à gros bouillons pendant 10 minutes. Égoutter de nouveau. | 10\nAjouter les légumes et l’eau mesurée. Laisser mijoter jusqu’à ce que les haricots soient tendres. | 60\nIncorporer le concentré de tomates et saler à la fin."}'),
  ('cookbooks', '7810787cceeb4d374d0f2b346364e9bc', '{"body": "De grandes lettres et des minuteurs intégrés, pour lire depuis l’autre bout du plan de travail.", "heading": "En cuisine : une étape à la fois", "recipe_steps": "Faire tremper les haricots toute la nuit dans l’eau froide, puis les égoutter.\nCouvrir d’eau fraîche et faire bouillir à gros bouillons pendant 10 minutes. Égoutter de nouveau. | 10\nAjouter les légumes et l’eau mesurée. Laisser mijoter jusqu’à ce que les haricots soient tendres. | 60 | start\nIncorporer le concentré de tomates et saler à la fin."}'),
  ('cookbooks', 'c959c861687d5fcb91184bd549357043', '{"body": "Le matériel, les outils et les consignes de sécurité sont tout en haut. Un guide avec des outils tranchants, de la chaleur ou des produits chimiques doit avoir une consigne de sécurité.", "parts": "Matériel | Colle à bois, un chiffon\nOutils | Un tournevis, deux serre-joints\nSécurité | Ouvre une fenêtre pendant que la colle sèche.", "title": "Réparer une chaise qui bouge", "heading": "Des guides pratiques où la sécurité passe en premier"}'),
  ('cookbooks', 'a747310cb69b596ce2f42227bc40f3cd', '{"cards": "Des champs à remplir | Portions, temps, ingrédients, étapes et astuces. Pas de mise en page à faire. | checks | Portions ; Ingrédients ; Étapes | sky\nUne page sur papier | Une recette s’imprime sur une page. Les membres peuvent imprimer tout le livre, avec un sommaire. | list | Soupes ; Repas du dimanche ; Tout aux pommes | pink", "heading": "Un livre de famille qui sert vraiment"}'),
  ('cookbooks', '10594e01de2329d4eb55c12e6b490be1', '{"entries": [{"body": "Avec Google, Microsoft, Discord ou une adresse e-mail. L’âge minimum change selon le pays.", "title": "S’inscrire gratuitement"}, {"body": "Les champs sont déjà là.", "title": "Choisir livre de cuisine ou guide pratique"}, {"body": "Commence par celle qu’on te demande toujours.", "title": "Écrire une recette"}], "heading": "Commencer en 3 étapes"}'),
  ('cookbooks', '6db39093e98699b4e9c55b33a768bceb', '{"items": [{"answer": "Commence un livre de cuisine, ajoute une recette comme chapitre et publie-la quand elle est prête. En attendant, elle reste privée.", "question": "Comment faire un livre de recettes de famille ?"}, {"answer": "Oui. Tu peux imprimer une seule recette, ou tout le livre avec un sommaire.", "question": "Est-ce que je peux l’imprimer ?"}, {"answer": "Oui, de 1 à 99, et les quantités suivent.", "question": "Est-ce que le public peut changer les portions ?"}, {"answer": "Non. La personne qui écrit une recette en est responsable, et celles et ceux qui la lisent peuvent signaler une erreur.", "question": "Est-ce que vous testez les recettes ?"}], "heading": "Avant de passer en cuisine"}'),
  ('cookbooks', 'd9360fa89040458fce82bc3875c4c9f8', '{"links": "Écrire | Toutes les mises en page dans un seul éditeur | /c/write\nPour l’enseignement | Un guide pratique comme devoir | /c/teachers", "heading": "À essayer aussi"}'),
  ('cookbooks', 'ce5001c3294eddc746637249a5906de2', '{"body": "", "heading": "Écris la recette que tout le monde te demande", "second_label": "Comment on écrit ici"}'),
  ('cookbooks', '45e474ffbde1b1aa4a1fe6387a1b2c32', '{"title": "Écrire un livre de cuisine ou un guide pratique en ligne", "description": "Écris des recettes et des guides pratiques en ligne, étape par étape. Le public change les portions et suit une étape à la fois. C’est gratuit."}'),
  ('partners', 'f779f7545eb8e7c69f58d9b586aeb744', '{"intro": "Écoles, bibliothèques, maisons d’édition et sponsors : dites-nous ce que vous avez en tête.", "title": "Travaillons ensemble"}'),
  ('partners', '2e66d23e5efad9f43db018816911f389', '{"entries": [{"body": "Des espaces de classe privés où les élèves écrivent et se lisent entre eux, sous la responsabilité d’un enseignant ou d’une enseignante.", "title": "Écoles"}, {"body": "Des mois d’écriture, des idées de texte et des concours pour votre public.", "title": "Bibliothèques et festivals"}, {"body": "Des publicités en rapport avec la page, les mêmes pour tout le monde, jamais dans une histoire.", "title": "Sponsors"}], "heading": "Avec qui nous travaillons"}'),
  ('partners', 'a7c7593f116d3605999a93c12f28e158', '{"body": "Une personne lit chaque message.", "heading": "Écrivez-nous", "button_label": "Nous contacter"}'),
  ('plans', '23e822a590afdd68bdbfd6c1d791972f', '{"intro": "Gratuit reste gratuit. Premium est ouvert à tout le monde pour le moment. Inscription au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois.", "title": "Les formules Gratuit, Pro et Premium.", "button_label": "S’inscrire gratuitement", "title_accent": "Pro et Premium arrivent bientôt.", "member_button_label": "Retour à la lecture"}'),
  ('plans', 'c2038fe3ec88e3f4491f3fac634e38b1', '{"plans": "## Gratuit | Ouvert maintenant\nLire, écrire et commenter\nRejoindre des forums et des espaces\n3 étagères de 10 histoires\nStatistiques sur 30 jours\nHistorique des versions sur 14 jours\n## Pro | Bientôt | Tout ce qu’il y a dans Gratuit, plus :\n10 étagères, sans limite d’histoires\n30 chapitres hors connexion, dès la sortie des applis\nStatistiques sur 12 mois, avec la lecture jusqu’au bout et les pays\nHistorique des versions sur 30 jours\nStory Atlas pour 2 séries\n## Premium | Ouvert à chaque membre pendant l’essai | Tout ce qu’il y a dans Pro, plus :\nSans publicité\nDes étagères sans limite\nDes chapitres hors connexion sans limite\nStory Atlas pour chaque série\nL’historique complet des versions\nChaque statistique, avec un fichier CSV à télécharger", "heading": "Ce que donne chaque formule"}'),
  ('plans', '36576572d31baac19f5a421451327ff7', '{"note": "La publicité reste en pause pour le moment. Quand elle reviendra, elle ne sera jamais personnalisée.", "rows": "# Lecture\nHistoires et classiques | De nouvelles histoires et {{classicsCount}} classiques | ✓ | ✓ | ✓\nÉtagères | Privées jusqu’à ce que tu les partages | 3 étagères de 10 histoires | 10 étagères, sans limite d’histoires | Sans limite\nChapitres hors connexion | Dans les applis, dès leur sortie | ✗ | 30 chapitres | Sans limite\nSans publicité | Rien entre toi et la page suivante | ✗ | ✗ | ✓\n# Écriture\nÉcrire, publier et discuter | Chapitres, commentaires sur les phrases, forums et espaces | ✓ | ✓ | ✓\nHistorique des versions | Retrouve n’importe quel brouillon | 14 jours | 30 jours | Chaque version\nStory Atlas | Personnages, lieux, idées et actes à côté du brouillon | Chaque partie, avec des limites | Plus de place que dans Gratuit | Sans limite | Les parties : Personnages, Univers, Idées, Intrigue, Plans des chapitres et la page Promotion, dans chaque formule et sur chaque appareil. Gratuit : 5 personnages au plus par histoire, 3 groupes de détails par personnage, 30 fiches de l’univers, 10 idées et 3 actes. Pro : plus de tout cela que dans Gratuit, et un Atlas partagé par une série, pour 2 séries au plus. Premium : aucune limite, et un Atlas partagé pour chaque série. Quand une limite s’applique, rien de ce qui existe déjà n’est supprimé.\nAtlas de série | Un univers partagé pour chaque livre d’une série | ✗ | 2 séries | Chaque série\nCacher une histoire aux moteurs de recherche | On la trouve toujours sur {{productName}} | ✗ | ✗ | ✓\n# Public et statistiques\nTotaux depuis le chapitre 1 | Lectures, J’aime et commentaires sur chaque histoire | ✓ | ✓ | ✓\nStatistiques de l’histoire | Quels chapitres retiennent le public | 30 jours | 12 mois | Chaque statistique, depuis le début\nLecture jusqu’au bout et pays | Où la lecture s’arrête, et d’où on te lit | ✗ | ✓ | ✓\nJ’aime et commentaires pour 100 lectures | Équitable quelle que soit la longueur des chapitres | ✗ | ✓ | ✓\nStatistiques en fichier CSV | Chaque chiffre, dans un tableur | ✗ | ✗ | ✓", "columns": "Gratuit | Ouvert maintenant\nPro | Bientôt\nPremium | Ouvert à chaque membre pendant l’essai", "heading": "Les formules côte à côte"}'),
  ('plans', 'af4db99b804c244ae70cf285cd59211f', '{"body": "Premium est gratuit jusqu’à l’ouverture des formules. Personne ne paie sans l’avoir choisi.", "heading": "Chaque fonction est ouverte pendant l’essai"}'),
  ('plans', '8d10e17c630ae11f56739d6b03d9f8c3', '{"items": [{"answer": "Les prix ne sont pas encore fixés, et personne ne paie en ce moment. {{productName}} publie les prix avant le début de toute formule.", "question": "Combien coûteront Pro et Premium ?"}, {"answer": "Chaque membre reste sur Gratuit ou choisit une formule. Une inscription au plus tard le 31 janvier 2027 donne Pro gratuitement pendant 12 mois, ou 24 avec un lien d’invitation.", "question": "Que se passe-t-il à la fin de l’essai ?"}, {"answer": "Non. Les élèves d’une école qui a un espace de classe ont Premium gratuitement.", "question": "Les élèves paient-ils ?"}], "heading": "Avant de choisir"}'),
  ('plans', '00ef36d70c168eaad3b230d0d9853b2e', '{"heading": "Essaie chaque fonction maintenant", "button_label": "S’inscrire gratuitement"}'),
  ('plans', '1cea01b29edfcfa155ffddeebb23f267', '{"title": "Les formules Gratuit, Pro et Premium", "description": "Compare Gratuit, Pro et Premium. Lire et écrire reste gratuit. Pro et Premium arrivent bientôt, et chaque membre a Premium pendant l’essai."}'),
  ('plays', '76c0ce1603e143d16fb729000efb3251', '{"intro": "Saisis un nom, appuie sur Entrée et écris la réplique.", "title": "Écris une pièce de théâtre en ligne. La mise en page se fait toute seule.", "button_label": "S’inscrire gratuitement", "member_button_label": "Commencer une histoire"}'),
  ('plays', 'c9cd444b9efba1cb63928d5c2ad95569', '{"scene": "(Une cage d’ascenseur. Deux lampes de poche.)\nMARA : C’était toi ?\nTEO : J’allais te poser la même question.\n(L’ascenseur s’arrête à mi-chemin.)\nMARA : Alors, qui est-ce qui chante ?", "heading": "Essaie la mise en page d’une pièce", "typed_label": "Saisi ou collé", "readers_label": "Ce que le public voit"}'),
  ('plays', '9498158446b6fc6da75837d9dc014c67', '{"body": "Change le nom dans la distribution, et les répliques de la scène ouverte changent aussi.", "name": "Mara", "scene": "Mara : C’était toi ?\nTeo : J’allais te poser la même question.\n(L’ascenseur s’arrête à mi-chemin.)\nMara : Alors, qui est-ce qui chante ?", "heading": "Change le nom d’un personnage une seule fois", "field_label": "Nom dans la distribution"}'),
  ('plays', '381f0ef44ce88b17e94bde8c74787059', '{"cards": "Une distribution | Jusqu’à 60 personnages, avec une courte ligne pour chacun. | list | Mara, compte tout ; Teo, ne chuchote jamais\nLes noms se remplissent tout seuls | Tape une lettre et choisis dans la distribution. | pick | M ; Mara ; Mme Dobre\nDidascalies | Commence par une parenthèse. Le texte passe en italique. | direction | (Noir.)\nUn plan par actes | Le Story Atlas garde les actes et qui joue dans chaque scène. | list | Acte 1, trois scènes ; Acte 2, deux scènes", "heading": "Une mise en page faite pour la scène"}'),
  ('plays', 'e68ea4cb46a4c9500d65778159ab6881', '{"entries": [{"body": "Avec Google, Microsoft, Discord ou une adresse e-mail. L’âge minimum change selon le pays.", "title": "S’inscrire gratuitement"}, {"body": "L’éditeur s’ouvre avec la mise en page pour la scène.", "title": "Choisir Théâtre"}, {"body": "Deux personnes et un problème suffisent.", "title": "Écrire la première scène"}], "heading": "Commencer en 3 étapes"}'),
  ('plays', '34eecf270e0d12ec8dff17af210357de', '{"items": [{"answer": "Oui. Si chaque réplique commence par un nom et deux-points, les noms et les répliques se placent au bon endroit.", "question": "Est-ce que je peux coller une pièce déjà écrite ?"}, {"answer": "Oui. La bibliothèque propose des pièces classiques, à lire sans compte.", "question": "Est-ce que je peux aussi lire des pièces ici ?"}, {"answer": "Pas encore. Une seule personne écrit la pièce.", "question": "Est-ce qu’on peut écrire à deux ?"}, {"answer": "Non. La mise en page est faite pour la scène.", "question": "Est-ce que cela marche pour les scénarios de film ?"}], "heading": "Avant le lever de rideau"}'),
  ('plays', '1a45bbe7e35f461591d311818626ee83', '{"links": "Écrire | Toutes les mises en page dans un seul éditeur | /c/write\nStory Atlas | Prévoir la distribution et l’intrigue | /c/story-atlas", "heading": "À essayer aussi"}'),
  ('plays', 'abd758202d65bc7f6aa7ab27af563aaf', '{"body": "", "heading": "Écris la première scène", "second_label": "Lire une pièce classique"}'),
  ('plays', '053a1af07d24fa659c8c216c5395235a', '{"title": "Écrire une pièce de théâtre en ligne, déjà mise en page", "description": "Écris une pièce de théâtre en ligne. Saisis un nom, appuie sur Entrée et écris la réplique. La distribution et la mise en page sont là, gratuitement."}'),
  ('read', 'b6094e094dfe4d9f666a2684681deef4', '{"intro": "Arrête-toi où tu veux. Reprends demain à la même ligne.", "title": "Lis des histoires en ligne, gratuitement. Pour l’aller et pour le retour.", "button_label": "Commencer à lire"}'),
  ('read', '8dc145528c5ff9fdafd107f9e1a0eb14', '{"note": "Clique sur une ligne pour déplacer le marque-page.", "heading": "Vingt mille lieues sous les mers", "link_label": "Lire le chapitre 1", "chapter_path": "/s/vingt-mille-lieues-sous-les-mers-jacvvg/yqe8zmlg", "passage_lines": "L’année 1866 fut marquée par un événement bizarre,\nun phénomène inexpliqué et inexplicable que personne n’a sans doute oublié.\nSans parler des rumeurs qui agitaient les populations des ports\net surexcitaient l’esprit public à l’intérieur des continents,\nles gens de mer furent particulièrement émus."}'),
  ('read', 'bc38d9427f31deeb94940aa31698632f', '{"heading": "Les histoires en vue cette semaine"}'),
  ('read', 'fcf86d1ed0cf04e234e96567fee1a867', '{"body": "{{classicsCount}} classiques, avec la source indiquée sur chacun. Pas besoin de compte.", "heading": "Des classiques gratuits, dans leur langue d’origine", "link_label": "Découvrir les classiques", "classic_lines": "fr | Français | L’année 1866 fut marquée par un événement bizarre, un phénomène inexpliqué et inexplicable que personne n’a sans doute oublié. | Vingt mille lieues sous les mers, Jules Verne\nen | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nde | Deutsch | Als Gregor Samsa eines Morgens aus unruhigen Träumen erwachte, fand er sich in seinem Bett zu einem ungeheueren Ungeziefer verwandelt. | Die Verwandlung, Franz Kafka | open\nit | Italiano | C’era una volta…. — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"}'),
  ('read', 'd5d4ba445f379a9316437d3e6de66440', '{"cards": "Le prochain chapitre vient à toi | Suis une histoire et reçois une notification à chaque nouveau chapitre. | message | Le chapitre 2 est là ; La Chorale de la mine de sel | pink\nChoisir une ambiance | Cherche par ambiance, genre, langue ou longueur. | tags | Réconfortant ; Triste ; Effrayant ; Sombre ; Plein d’espoir ; Douillet ; Drôle ; Romantique ; Tendu | green\nRanger des livres sur une étagère | Donne-lui un nom, remplis-la, et partage-la ou garde-la pour toi. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nLe mode nuit à heure fixe | Entre deux heures que tu choisis, les chapitres passent sur fond noir. | clock | 22:00 ; jusqu’à 07:00 | sky", "heading": "Fait pour les petits trajets"}'),
  ('read', '9c2a87245cac140e2a0429ee4cb6400d', '{"heading": "Histoires terminées"}'),
  ('read', '6261b94147199c22a73a42778b054877', '{"items": [{"answer": "Oui. Les classiques se lisent en entier sans compte. Pour les autres histoires, on voit le début de chaque chapitre, et un compte gratuit ouvre la suite.", "question": "Est-ce que je peux lire sans compte ?"}, {"answer": "Oui. Chaque classique et chaque histoire sur {{productName}} se lit gratuitement.", "question": "Est-ce que les classiques sont gratuits ?"}, {"answer": "Oui, dans le navigateur du téléphone. Le compte garde la bonne ligne sur chaque appareil.", "question": "Est-ce que je peux lire sur mon téléphone ?"}, {"answer": "Non, {{productName}} ne montre pas de publicité en ce moment. Si elle revient, elle ne sera jamais personnalisée et ne s’affichera jamais dans une histoire.", "question": "Y a-t-il de la publicité ?"}, {"answer": "Une histoire classée au-dessus de l’âge d’un membre reste masquée pour son compte. Tout le monde peut signaler un chapitre, et une personne lit chaque signalement.", "question": "Comment {{productName}} protège-t-il les plus jeunes ?"}], "heading": "Avant de commencer"}'),
  ('read', '35277dbca207bbddad59a84cdcc9a971', '{"links": "Ensemble | Voir ce qu’on dit d’une ligne | /c/together\nClubs de lecture | Lire un livre à plusieurs | /c/book-clubs", "heading": "À essayer aussi"}'),
  ('read', '6fd3017ca2e2f0de0060a797f4888d44', '{"body": "Les classiques ne demandent pas de compte. Inscris-toi pour suivre des histoires.", "heading": "Trouve de quoi lire demain dans le bus", "second_label": "S’inscrire gratuitement"}'),
  ('read', '6e35a630f934b65d54dbfefcd566b29e', '{"title": "Lire des histoires et des classiques gratuits en ligne", "description": "Lis des histoires et des classiques gratuits en ligne, chapitre par chapitre. Avec un compte gratuit, tu reprends chaque histoire là où tu en étais."}'),
  ('story-atlas', '01d289aa31bd35e9ca414f18738a1e57', '{"intro": "Le Story Atlas garde le plan à côté des chapitres : qui sont les personnages, ce qui les relie et ce qui arrive quand.", "title": "Prépare les personnages, les lieux et l’intrigue", "button_label": "S’inscrire gratuitement", "member_button_label": "Ouvrir le Story Atlas"}'),
  ('story-atlas', 'ff353104f80b99b83a260b570792d74c', '{"ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Mme Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Mme Dobre\nMme Dobre | custom | Ilie Pavel | connaît la vérité sur", "areas": "Personnages | 10\nRelations | 11\nUnivers | 11\nIntrigue | 16\nIdées | 6", "people": "Ana Pavel | grand-mère\nIon Pavel | ancien mineur\nIlie Pavel | la quinzième voix\nMihai Rus | chauffeur de bus\nElena Rus | infirmière\nMara Rus | personnage principal | protagonist\nTeo Stan | meilleur ami\nBianca Ene | pastilles pour la gorge\nMme Dobre | cheffe de chœur\nCorina Lup | première soprano", "heading": "Story Atlas : La Chorale de la mine de sel", "cast_lines": "Mara Rus | Compte tout, chante alto\nTeo Stan | Meilleur ami, ne chuchote jamais\nMme Dobre | Dirige la chorale, tient le livre des noms\nIlie Pavel | La quinzième voix\nElena Rus | La mère de Mara, infirmière", "entry_text": "L’air reste à douze degrés toute l’année. Le son porte loin : une note chantée au mur du fond revient près de trois secondes plus tard. C’est ainsi que Mara entend la quinzième voix pour la première fois.", "idea_lines": "question | Mara Rus | Est-ce que Mara se trompe parfois en comptant ?\nidea | la mine de sel | L’écho est plus court quand Ilie est dans la salle.\ntodo | l’ascenseur | Vérifier les horaires de l’ascenseur en 1974.\ndecision | Mme Dobre | Mme Dobre savait. À révéler au chapitre 15. | done", "sheet_role": "Personnage principal · raconte 10 chapitres", "rules_label": "Les règles à respecter", "sheet_lines": "appearance | Petite, avec une écharpe verte qu’elle n’enlève jamais sous terre.\nvoice | Compte tout bas. Tape deux fois sur la rampe de l’ascenseur.\nwants | Prouver que le quinzième enfant existe vraiment.\nsecrets | Elle a pris une page du livre des noms au chapitre 9.", "world_names": "La mine de sel\nLa salle de la chorale\nL’ascenseur\nLa chorale du jeudi\nL’inondation de 1974\nLa quinzième voix : les règles", "world_rules": "L’ascenseur prend huit enfants, il fait donc deux voyages.\nLes téléphones ne captent plus rien sous la billetterie.", "act_chapters": "Acte 1 · Quinze | 1 | Quinze | Mara Rus | 2400 | published\nActe 1 · Quinze | 2 | Le garçon au pull gris | Mara Rus | 1980 | published\nActe 1 · Quinze | 3 | Mara pose des questions | Mara Rus | 2500 | published\nActe 2 · La recherche | 6 | Les photos des touristes | Mara Rus | 2200 | published\nActe 2 · La recherche | 8 | L’ascenseur s’arrête | Mme Dobre | 2520 | published\nActe 3 · Le quinzième nom | 14 | Le livre des noms | Mara Rus | 1840 | published\nActe 3 · Le quinzième nom | 16 | Le printemps | Mara Rus | 240 | draft"}'),
  ('story-atlas', 'db6ce08d42ca7cdbacaa30fbbf97886e', '{"body": "Le plan reste privé jusqu’à ce que tu ouvres une partie au public. Chaque personnage apparaît alors à partir du chapitre que tu choisis.", "title": "Ouvert au public", "heading": "Montre le plan sans dévoiler la suite", "story_name": "La Chorale de la mine de sel", "shared_cast": "Mara Rus | Compte tout, chante alto | 1\nTeo Stan | Meilleur ami, ne chuchote jamais | 1\nElena Rus | La mère de Mara, infirmière | 3\nMme Dobre | Dirige la chorale, tient le livre des noms | 9", "reached_label": "Lu jusqu’au :"}'),
  ('story-atlas', '1e8a6a61e396b952d9d211ecbfa9d9e3', '{"cards": "Relier un nom à sa page | Écris un nom entre doubles crochets et il devient un lien. | link | Est-ce que [[Mara Rus]] se trompe parfois ? ; Saisi comme [[Mara Rus]] | pink\nChercher dans tout le plan | Personnages, lieux, chapitres, scènes et notes. | search | ascenseur ; L’ascenseur ; Univers ; L’ascenseur s’arrête ; Chapitre 8 | green\nUn seul Atlas pour une série | Les livres partagent les personnages et les lieux. | series | Livre 1 ; Livre 2 ; Livre 3 | yellow\nÀ emporter en PDF | Choisis ce que tu veux télécharger. | checks | Personnages ; Univers ; Intrigue ; Idées | sky", "heading": "Personnages, lieux et intrigue sont reliés"}'),
  ('story-atlas', 'eb3e3035c620a3918f3f65bf9051b570', '{"entries": [{"body": "Avec Google, Microsoft, Discord ou une adresse e-mail. L’âge minimum change selon le pays.", "title": "S’inscrire gratuitement"}, {"body": "L’Atlas arrive avec elle.", "title": "Donner un titre à l’histoire"}, {"body": "Un nom suffit. Le reste peut attendre.", "title": "Ajouter un premier personnage"}], "heading": "Commencer en 3 étapes"}'),
  ('story-atlas', 'b4e7138165c2b745017aca19e0d98c08', '{"note": "[Comment fonctionne le Story Atlas](/help/how-to-story-atlas)", "items": [{"answer": "Donne à chacun sa page dans le Story Atlas : apparence, voix, envies et secrets. La carte des relations et l’arbre généalogique montrent ce qui les relie.", "question": "Comment ne pas perdre le fil de mes personnages ?"}, {"answer": "Seulement les parties que tu lui ouvres, et seulement jusqu’au chapitre déjà lu. Un personnage ou un lieu peut rester privé.", "question": "Est-ce que le public peut voir le plan ?"}, {"answer": "Oui. Tant que les formules n’ont pas commencé, chaque membre utilise tout l’Atlas gratuitement.", "question": "Est-ce que le Story Atlas est gratuit ?"}], "heading": "Avant de préparer ton histoire"}'),
  ('story-atlas', '8149c90cbddc9333360f31c097bf8ec0', '{"links": "Écrire | Essayer l’éditeur | /c/write\nGuides d’écriture | Construire un personnage | /guides", "heading": "À essayer aussi"}'),
  ('story-atlas', '23748e63da1cb1c2d2fdb7c56ce6c6bc', '{"body": "", "heading": "Commence par un seul nom", "second_label": "Voir un Atlas déjà rempli"}'),
  ('story-atlas', '4c437d2c02fd6afe4f941a5f5bbe212e', '{"title": "Construire une histoire avec le Story Atlas", "description": "Prépare une histoire au même endroit : personnages, relations, lieux, intrigue et idées. Le plan reste privé jusqu’à ce que tu en ouvres une partie."}'),
  ('teachers', '448573fe4a17642e82ac55cf8555a07e', '{"intro": "Les élèves écrivent, se lisent et commentent les textes des autres. Seule la classe y entre.", "title": "L’écriture créative à l’école, dans un espace privé", "button_label": "Créer un espace de classe"}'),
  ('teachers', 'a7b23cd4ef24e6a8cb1ded0d93c0a6c1', '{"heading": "Écriture créative", "task_due": "À rendre vendredi à 23 h 59", "room_meta": "Privé · 24 élèves", "task_title": "Une histoire de fantômes en 500 mots", "student_lines": "Lou Mousset | Rendu mardi\nEncre & Lierre | Brouillon, 640 mots\nTeo Vale | Rendu lundi", "task_reminder": "Rappel jeudi"}'),
  ('teachers', '996ab10fab16736daba731ed91e39f28', '{"entries": [{"body": "Créez un espace de classe et partagez le code. Les élèves entrent avec ce code.", "title": "Préparer l’espace"}, {"body": "Une consigne, une date limite et un rappel la veille.", "title": "Donner le premier devoir"}, {"body": "Les élèves commentent une ligne écrite par un camarade et donnent des points de classe. Pas de classement.", "title": "Échanger des avis"}, {"body": "Pour les élèves qui ont terminé, ou après un concours de classe.", "title": "Imprimer les diplômes"}], "heading": "Des devoirs d’écriture pour les quatre premières semaines"}'),
  ('teachers', '777258fc8e04052c341ead978ef62caa', '{"body": "Chaque élève a 10 points par semaine et en donne de 1 à 3 au chapitre d’un camarade. L’élève qui l’a écrit voit les points et le commentaire, jamais qui les a envoyés. L’enseignant ou l’enseignante active les points.", "heading": "Des points de classe pour les textes qui se démarquent", "point_lines": "La maison au numéro 0 | Lou Mousset | 2\nUn fantôme bien élevé | Teo Vale | 1\nDes devoirs à minuit | Encre & Lierre | 0"}'),
  ('teachers', '18e07a03303082afcf03349e19bd5e81', '{"body": "Choisissez une couleur, un motif et le sceau : notre chat ou le logo de l’école. Le diplôme montre le nom de plume. L’enseignant ou l’enseignante peut saisir les vrais noms pour l’impression, et {{productName}} ne les enregistre jamais.", "heading": "Des diplômes aux couleurs de l’école", "class_name": "Écriture créative", "person_name": "Lou Mousset", "teacher_name": "Claire Morel", "programme_name": "le concours d’histoires de fantômes"}'),
  ('teachers', 'ac2d2481e7d95ada318aafd5ea93a2b4', '{"entries": [{"body": "Par école. Écrivez-nous pour recevoir un devis.", "title": "Prix"}, {"body": "Pas de vrais noms. Nous gardons un nom d’utilisateur, une adresse e-mail et une date de naissance, dans l’UE, en Irlande.", "title": "Données des élèves"}, {"body": "Aucune dans les espaces de classe.", "title": "Publicité"}, {"body": "Chaque élève donne une date de naissance. Un parent donne son accord là où la loi le demande.", "title": "Âge et consentement"}, {"body": "Ouvert aux écoles du monde entier.", "title": "Pays"}], "heading": "Les premières questions d’une direction d’école"}'),
  ('teachers', '2b684333fbf6f26ad83cd623a3f88b8a', '{"items": [{"answer": "L’enseignant ou l’enseignante et les élèves de cette classe. Notre équipe de modération peut l’ouvrir pour traiter un signalement. Les moteurs de recherche n’y ont pas accès.", "question": "Qui peut voir ce que les élèves écrivent ?"}, {"answer": "Avec le code de classe ou le lien donné en cours. On peut créer un nouveau code à tout moment, et l’ancien ne fonctionne alors plus.", "question": "Comment les élèves rejoignent-ils une classe ?"}, {"answer": "Non. Chaque école, publique ou privée, paie une licence pour ses espaces de classe. La licence permet de garder la classe sans publicité. Les données des élèves ne sont jamais vendues.", "question": "Est-ce gratuit pour les écoles ?"}], "heading": "Avant le premier cours"}'),
  ('teachers', '936264540ba9835e2e31264b502a4658', '{"links": "Écrire | L’éditeur que les élèves utilisent | /c/write\nThéâtre | Une pièce pour l’atelier théâtre | /c/plays", "heading": "À essayer aussi"}'),
  ('teachers', '440b00a382347de47cf0dd2434c23525', '{"body": "Indiquez l’école et le nombre de classes.", "heading": "Créez un espace de classe", "button_label": "Nous écrire"}'),
  ('teachers', 'db6ce06d1f00bc84a23e833aec09977c', '{"title": "Écriture créative en classe, dans un espace privé", "description": "Un espace d’écriture privé pour chaque classe : devoirs avec date limite, concours sans classement et diplômes. Pas de publicité dans les espaces de classe."}'),
  ('together', 'fdcc4ec694a35f8e34bd548ddb7e2f7c', '{"intro": "Clique sur une ligne pour voir ce que les autres en ont dit.", "title": "Une communauté d’écriture qui parle des histoires, ligne par ligne", "button_label": "S’inscrire gratuitement", "member_button_label": "Voir les forums"}'),
  ('together', '86d34f7211775db117804c712415bbc3', '{"note": "Pas encore de commentaire ici.", "heading": "La Chorale de la mine de sel, chapitre 1", "talk_lines": "# Mara recompta les voix.\n@bookfox | Elle compte quand elle a peur. Joli détail.\n> @inkwolf · écrit l’histoire | Ça lui vient de sa grand-mère.\n# Quatorze.\n# Puis, du fin fond de la mine, une de plus. | open\n@teo_ink | Je l’ai lue deux fois, celle-là.\n@bookfox | C’est Ilie ? Dis-moi que c’est Ilie.\n> @inkwolf · écrit l’histoire | Réponse au chapitre 3.\n# Personne ne se retourna.\n@teo_ink | Quatre mots, et j’ai dû poser la théière."}'),
  ('together', 'a07bff484dc9d4c704a1bb5a2d0395aa', '{"body": "Les forums sont ouverts à tout le monde. Un espace appartient à un groupe, avec ses propres règles.", "heading": "Des forums et des espaces pour écrire", "left_link": "Voir les forums | /forums", "left_intro": "Par exemple :", "left_lines": "Échange : deux chapitres contre deux chapitres | Avis de lecture\nUn méchant qui croit avoir raison | Conseils d’écriture\nQue lisez-vous dans les transports ? | Lecture", "left_title": "Discuter dans les forums", "right_link": "Comment marchent les espaces | /spaces", "right_intro": "Un espace peut être consacré à :", "right_lines": "Une histoire | Tout le monde lit ensemble, chapitre par chapitre\nUn genre | Fantasy, policier, lettres d’amour\nUne habitude | Un poème chaque mardi", "right_title": "Créer un espace"}'),
  ('together', '2f2fc85d88988dfcb520423fa5b6bbb4', '{"cards": "Sur une seule ligne | Les commentaires se placent sur les mots exacts, pas seulement à la fin. | message | « … une de plus. » ; 3 commentaires | yellow\nLes messages, comme tu veux | Tu choisis qui peut t’écrire : tout le monde, les personnes que tu suis ou personne. | tags | Tout le monde ; Les personnes que je suis ; Personne | sky\nBloquer quelqu’un | Une personne bloquée ne peut ni commenter ni t’écrire. | lock | Bloqué | green\nUne personne lit chaque signalement | On peut signaler sans compte. | flag | Signaler | pink", "heading": "Des avis utiles pour le chapitre suivant"}'),
  ('together', '3288801fd5fb52eabe434202f1146dec', '{"entries": [{"body": "Avec Google, Microsoft, Discord ou une adresse e-mail. L’âge minimum change selon le pays.", "title": "S’inscrire gratuitement"}, {"body": "Une histoire, un forum ou un espace.", "title": "Choisir un endroit"}, {"body": "Une phrase sur une ligne suffit.", "title": "Écrire un premier commentaire"}], "heading": "Participer en 3 étapes"}'),
  ('together', 'be350e58a63bcb9d14ced090743d3340', '{"items": [{"answer": "Sur les lignes d’un chapitre publié, et dans les forums, où l’on échange des chapitres.", "question": "Où avoir un avis sur ce que j’écris ?"}, {"answer": "Toute personne qui a un compte et qui peut ouvrir l’histoire. La personne qui l’écrit peut désactiver les commentaires.", "question": "Qui peut commenter une histoire ?"}, {"answer": "Tu choisis qui peut t’envoyer un message : tout le monde, les personnes que tu suis ou personne. Un adulte ne peut jamais écrire à un membre de moins de 16 ans. À 16 et 17 ans, les messages d’adultes restent désactivés jusqu’à ce que tu les actives.", "question": "Qui peut m’écrire ?"}, {"answer": "Notre équipe, avec les personnes chargées de la modération dans chaque espace. Une personne lit chaque signalement. Aucune machine ne filtre ce que les gens écrivent.", "question": "Qui s’occupe de la modération ?"}], "heading": "Avant de participer"}'),
  ('together', 'a49854b9dcaf1262df079067be809542', '{"links": "Clubs de lecture | Créer un groupe | /c/book-clubs\nÉcrire | Publier un premier chapitre | /c/write", "heading": "À essayer aussi"}'),
  ('together', '78f59bded7ade4a8a94ec586f4f1ef48', '{"body": "Commence par la ligne qui te reste en tête.", "heading": "Rejoins la conversation", "second_label": "Voir les forums"}'),
  ('together', '016993b376d3d3340b6ecc448c560b5c', '{"title": "Communauté d’écriture en ligne et avis sur tes textes", "description": "Rejoins une communauté d’écriture en ligne. Commente une ligne précise, demande un avis dans les forums et crée un espace. Une personne lit chaque signalement."}'),
  ('write', '7b63487bb9538c0911e90ee4a7feedfa', '{"note": "Écris ce que tu veux. Rien n’est enregistré avant ton inscription.", "intro": "Trouve les personnes qui ont envie de les lire. Elles suivent l’histoire et commentent les lignes qui leur plaisent.", "title": "Écris des histoires en ligne, un chapitre à la fois", "button_label": "S’inscrire gratuitement", "member_button_label": "Commencer une histoire"}'),
  ('write', '414cbbb134c649081e64c97c6f193ab3', '{"body": "", "heading": "Essaie l’éditeur", "button_label": "Garder ce texte : s’inscrire"}'),
  ('write', '27cd1cf7cb2e4f9c02c0c5efbbabd8c0', '{"body": "Un paragraphe, trois étapes.", "note": "Lu deux fois dans le bus.", "heading": "De l’appli de notes au premier chapitre", "note_by": "@bookfox", "passage": "Mara recompta les voix. Quatorze. Puis, du fin fond de la mine, une de plus.", "highlight": "Puis, du fin fond de la mine, une de plus.", "notes_meta": "Notes · 23:14", "notes_label": "Dans l’appli de notes", "editor_label": "Dans l’éditeur", "editor_title": "Quinze", "published_label": "Publié, avec un commentaire", "published_title": "La Chorale de la mine de sel · Chapitre 1"}'),
  ('write', '06c2fea64a21e875aed232697a09422d', '{"body": "Dans le Story Atlas, les personnages, les lieux, l’intrigue et les idées sont juste à côté des chapitres. Tout reste privé jusqu’à ce que tu ouvres une partie au public.", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Mme Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Mme Dobre\nMme Dobre | custom | Ilie Pavel | connaît la vérité sur", "areas": "Personnages | 10\nRelations | 11\nUnivers | 11\nIntrigue | 16\nIdées | 6", "people": "Ana Pavel | grand-mère\nIon Pavel | ancien mineur\nIlie Pavel | la quinzième voix\nMihai Rus | chauffeur de bus\nElena Rus | infirmière\nMara Rus | personnage principal | protagonist\nTeo Stan | meilleur ami\nBianca Ene | pastilles pour la gorge\nMme Dobre | cheffe de chœur\nCorina Lup | première soprano", "heading": "Garde chaque personnage en tête", "link_label": "Voir le Story Atlas"}'),
  ('write', 'd8fa00db9f9d2cea301092a3aa8fd452', '{"cards": "Chaque histoire sur un seul profil | Sous un nom de plume. Les brouillons restent privés. | cover | La Chorale de la mine de sel | sky\nUn public qui revient | Les personnes qui te suivent reçoivent chaque nouveau chapitre. | message | Le chapitre 2 est là ; La Chorale de la mine de sel | pink\nRien ne se perd | Tout s’enregistre pendant que tu écris, sur chaque appareil. | devices | Enregistré ; Enregistré ; Enregistré | green\nTu gardes tous tes droits | Nous ne vendons pas les histoires et n’entraînons aucune IA avec. | byline | Écrit par ; toi | yellow", "heading": "Ce que tu as dès le premier chapitre"}'),
  ('write', '6a111fcba22b84bc34da5b720155a821', '{"entries": [{"body": "Avec Google, Microsoft, Discord ou une adresse e-mail. L’âge minimum change selon le pays.", "title": "S’inscrire gratuitement"}, {"body": "Une couverture apparaît toute seule.", "title": "Donner un titre à l’histoire"}, {"body": "Publie-le aujourd’hui, ou garde-le privé.", "title": "Écrire le chapitre 1"}], "heading": "Commencer en 3 étapes"}'),
  ('write', 'b9d268e2bcc5e79b38a38adc80d96528', '{"items": [{"answer": "Oui, écrire sur {{productName}} est gratuit. Tant que les formules n’ont pas commencé, chaque membre a aussi Premium gratuitement. [Voir les formules](/c/plans)", "question": "Est-ce gratuit d’écrire ?"}, {"answer": "L’histoire appartient à la personne qui l’écrit. {{productName}} peut seulement la montrer, et seulement jusqu’à ce que cette personne la supprime. [Conditions d’utilisation](/legal/terms)", "question": "À qui appartient l’histoire ?"}, {"answer": "Toute personne assez âgée pour la classification de l’histoire. Sans compte, on voit le début de chaque chapitre. Les histoires classées Adultes sont fermées aux membres de moins de 18 ans.", "question": "Qui peut la lire ?"}], "heading": "Avant de commencer"}'),
  ('write', '91ea9119062446186e4e991d5111caa3', '{"links": "Story Atlas | Garder le fil des personnages et des lieux | /c/story-atlas\nThéâtre | Écrire une scène, la mise en page suit | /c/plays\nLivres de cuisine | Des recettes et des guides pratiques, étape par étape | /c/cookbooks", "heading": "À essayer aussi"}'),
  ('write', 'dd9967688a30200231a7fcd1a262559d', '{"body": "", "heading": "Publie le chapitre 1", "second_label": "Lire les guides d’écriture"}'),
  ('write', 'fe0b73c58f20dabac81ad0248a3b414d', '{"title": "Écrire et publier des histoires en ligne", "description": "Écris des histoires, des poèmes et des essais en ligne, gratuitement, un chapitre à la fois. Tout s’enregistre. Le Story Atlas garde les personnages."}'),
  ('plans', 'ac36421a8a201dd3ad4ff3d9dfc559bd', '{"intro": "Gratuit reste gratuit. Premium est ouvert à tout le monde pour le moment. Inscription au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois.", "title": "Les formules Gratuit, Pro et Premium.", "button_label": "S’inscrire gratuitement", "title_accent": "Pro et Premium arrivent bientôt.", "member_button_label": "Retour à la lecture"}'),
  ('plans', '724edb495ea8e451ea521041f69477f6', '{"items": [{"answer": "Les prix ne sont pas encore fixés, et personne ne paie en ce moment. {{productName}} publie les prix avant le début de toute formule.", "question": "Combien coûteront Pro et Premium ?"}, {"answer": "Chaque membre reste sur Gratuit ou choisit une formule. Une inscription au plus tard le 31 janvier 2027 donne Pro gratuitement pendant 12 mois, ou 24 avec un lien d’invitation.", "question": "Que se passe-t-il à la fin de l’essai ?"}, {"answer": "Non. Les élèves d’une école qui a un espace de classe ont Premium gratuitement.", "question": "Les élèves paient-ils ?"}], "heading": "Avant de choisir"}');

-- The version readers see now, and the newest one of each later date (Plans from 1 February 2027).
-- Older versions stay as they were. Blocks and search fields go in one update, because each update of
-- a version checks every language of it again.
with shown_versions as (
  select live.id from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where live.id is not null
  union
  (select distinct on (planned.page_id, planned.show_from) planned.id
   from public.landing_page_versions as planned
   where planned.status = 'published' and planned.show_from > public.romania_today()
   order by planned.page_id, planned.show_from, planned.published_at desc, planned.created_at desc)
),
new_content as (
  select versions.id,
    versions.content || jsonb_build_object('blocks', (
      select jsonb_agg(
        case when translated.words is null then blocks.block
             else blocks.block || jsonb_build_object('fr', translated.words) end
        order by blocks.place)
      from jsonb_array_elements(versions.content -> 'blocks') with ordinality as blocks (block, place)
      left join landing_words as translated on translated.page_slug = pages.slug
        and translated.english_md5 = md5((blocks.block -> 'en')::text)))
    || case when search_words.words is null then '{}'::jsonb
            else jsonb_build_object('search',
              versions.content -> 'search' || jsonb_build_object('fr', search_words.words)) end
      as content
  from public.landing_page_versions as versions
  join shown_versions on shown_versions.id = versions.id
  join public.landing_pages as pages on pages.id = versions.page_id
  left join landing_words as search_words on search_words.page_slug = pages.slug
    and search_words.english_md5 = md5((versions.content -> 'search' -> 'en')::text)
)
update public.landing_page_versions as versions
set content = new_content.content
from new_content
where new_content.id = versions.id and new_content.content is distinct from versions.content;
