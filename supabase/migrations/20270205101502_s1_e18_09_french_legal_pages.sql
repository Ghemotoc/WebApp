/*
 * Migration: the five legal pages in French: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-09).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until French opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages fr, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/674-french-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'fr', $legal_text$Conditions d’utilisation$legal_text$,
  $legal_text$## En bref

- Ce document est le contrat entre toi et {{operatorName}}, le fondateur, qui exploite {{productName}}.
- Donne ta vraie date de naissance à l’inscription. Si elle se révèle fausse, nous fermons le compte.
- Tes textes restent à toi. Tu nous donnes une autorisation limitée et gratuite de les montrer, qui prend fin quand tu les supprimes. Nous ne nous en servons jamais pour entraîner une IA.
- Classe tes histoires honnêtement et respecte les Règles de la communauté.
- Une personne lit chaque signalement. Nous pouvons masquer un contenu, en limiter l’accès ou en retirer une partie illégale, mais nous ne changeons jamais tes mots, et nous te disons toujours pourquoi.
- Tu peux contester toute décision, et tu gardes tous les droits que la loi te donne en tant que consommateur.

## Ce que nous croyons

Ce qu’on écrit appartient à la personne qui l’écrit. Sur {{productName}}, tout le monde peut écrire, être lu et parler d’histoires. Pour cela, personne n’a à renoncer à son œuvre, à être pisté ou à se sentir en danger. Ces conditions disent ce que nous faisons, ce que nous ne faisons jamais et ce que nous te demandons.

## 1. Ce contrat

**En bref**

- Ces conditions, la Politique de confidentialité et les Règles de la communauté forment un seul contrat.
- Tu l’acceptes quand tu crées un compte. Les personnes qui lisent seulement, sans compte, acceptent les parties sur l’utilisation du site.

**Texte complet**

Ces conditions sont le contrat entre toi et {{operatorName}} (« nous »), qui exploite {{productName}} en tant que personne privée. Si une société reprend {{productName}} plus tard, nous te le dirons avant. Le contrat passe alors à cette société, aux mêmes conditions. Nos coordonnées sont sur la page Contact.

La Politique de confidentialité et les Règles de la communauté font partie de ce contrat. Certaines fonctions ont leurs propres règles, par exemple un concours ou un espace de classe. Nous te montrons ces règles avant que tu utilises la fonction. Elles s’ajoutent à ces conditions. Elles ne t’enlèvent jamais un droit que ces conditions te donnent.

Si tu lis {{productName}} sans compte, les sections 6, 7, 8 et 16 s’appliquent aussi à toi.

## 2. Qui peut s’inscrire

**En bref**

- L’âge minimum pour s’inscrire dépend du pays où tu habites. La liste « Les âges par pays », sous ces conditions, l’indique.
- Nous te demandons ta date de naissance complète. Elle doit être vraie. Personne d’autre ne la voit sur {{productName}}.
- Au Royaume-Uni, en Australie et au Brésil, Didit vérifie aussi ton âge à l’inscription. Nous ne gardons que le résultat.
- Si ta date de naissance se révèle fausse, nous fermons le compte.
- Si tu n’as pas l’âge du consentement au traitement des données dans ton pays (16 ans en Roumanie), un parent ou responsable légal doit aussi dire oui.

**Texte complet**

Âge. L’âge minimum pour s’inscrire dépend du pays où tu habites. « Les âges par pays », sous ces conditions, donne la liste de toutes les règles que nous appliquons. Si tu n’as pas encore l’âge, tu ne peux pas t’inscrire, et nous ne gardons rien de ce que tu as écrit dans le formulaire. Tu peux réessayer quand tu auras l’âge.

Ton pays. Nous ne te demandons pas dans quel pays tu habites. Nous le lisons à partir de ta connexion quand tu crées ton compte. Nous appliquons ensuite les règles de ce pays à ton compte. Si tu déménages, ou si nous nous sommes trompés de pays, dis-le-nous par la page Nous contacter.

Ne cache pas où tu te trouves quand tu crées ton compte, par exemple avec un VPN. Si tu le fais, nous pouvons appliquer les règles du mauvais pays. C’est alors ta responsabilité, pas la nôtre. Tu dois quand même respecter les règles d’âge du pays où tu habites. Nous pouvons fermer ton compte si nous découvrons que tu as caché où tu te trouvais, avec un VPN ou autrement.

En dehors du Royaume-Uni, de l’Australie et du Brésil, c’est par ta date de naissance que nous connaissons ton âge. Les protections pour les moins de 18 ans, dans ces conditions et dans les Règles de la communauté, s’appliquent selon la date que tu donnes.

Ta date de naissance. À l’inscription, nous te demandons ta date de naissance complète. Elle nous sert à appliquer les règles d’âge le bon jour. Ces règles décident :

- quelles histoires tu peux voir ;
- quand les protections pour les moins de 18 ans s’appliquent ;
- si un parent ou responsable légal doit donner son accord, là où ton pays le demande.

Personne d’autre sur {{productName}} ne peut voir ta date de naissance, ton âge ni le résultat d’une vérification. Tu ne peux pas changer ta date de naissance toi-même. S’il y a une erreur, écris-nous. Nous la corrigeons une fois que nous avons la conviction que la nouvelle date est juste.

Ta date de naissance doit être vraie. Une fausse date de naissance est contraire à ces conditions. Parfois, nous avons de bonnes raisons de penser qu’une date est fausse, par exemple à cause :

- d’un signalement ;
- d’une chose que tu as publiée ;
- d’une chose que tu nous as dite.

Nous pouvons alors te demander un justificatif d’âge, et une personne de notre équipe le vérifie. Pendant la vérification, tu peux seulement lire. Nous fermons le compte si la date était fausse, ou si tu n’envoies pas de justificatif d’âge dans les 14 jours. Les règles de fermeture de la section 15 s’appliquent alors. Si tu envoies un justificatif plus tard et qu’il montre que la date était vraie, nous rouvrons le compte.

Vous êtes parent ou responsable légal ? Si vous pensez que votre enfant s’est inscrit avec une fausse date de naissance, écrivez-nous et nous agirons.

La vérification de l’âge au Royaume-Uni, en Australie et au Brésil. La loi de ces pays demande aux plateformes de vérifier l’âge correctement. Si tu t’inscris depuis l’un d’eux, Didit vérifie donc ton âge à l’inscription. Tu prends un selfie rapide sur la page de Didit. Didit estime ton âge à partir de ce selfie.

Nous gardons seulement le résultat (par exemple « 18 ans ou plus »), la méthode de la vérification et sa date. Nous ne recevons jamais la photo. Tant qu’aucune vérification n’est réussie, tu peux seulement lire.

Parfois, l’estimation ne correspond pas à la date de naissance que tu as donnée. Nous ne fermons jamais un compte à cause de la seule estimation. Nous ouvrons une demande d’assistance et te demandons un justificatif d’âge. Envoie le document entier, pas une copie masquée ou recadrée. Une personne de notre équipe le vérifie. La Politique de confidentialité l’explique sous « Justificatif d’âge ».

Nous supprimons le compte si aucune vérification n’est réussie dans les 14 jours et que tu n’as pas envoyé de justificatif d’âge. Si tu as écrit quelque chose sur {{productName}}, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Nous pouvons ajouter la vérification dans d’autres pays quand leur loi le demande. Nous le dirons d’abord aux membres de ces pays.

Les 14 jours de la vérification de l’âge commencent à ton inscription. Ils recommencent si tu déménages dans un pays où la loi demande la vérification, ou quand nous te demandons un justificatif d’âge. Si un parent ou responsable légal envoie le justificatif, nous attendons que son lien expire.

Si tu n’as pas l’âge du consentement numérique de ton pays. Dans chaque pays, il existe un âge en dessous duquel un parent ou responsable légal doit aussi dire oui au traitement des données. C’est 16 ans en Roumanie, 13 ans au Royaume-Uni et 14 ans au Québec. C’est 16 ans dans tout pays absent de notre tableau.

Tu nous donnes l’adresse e-mail de ton parent ou responsable légal et nous lui envoyons un lien. Tant qu’il n’y a pas d’accord, tu peux seulement lire. Si la réponse est non, ou s’il n’y a pas de réponse dans les 14 jours, nous supprimons le compte et ses données, et nous te le disons. S’il n’y a pas de réponse et que tu as écrit quelque chose sur {{productName}}, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Ton parent ou responsable légal accepte ces conditions avec toi.

Membres inscrits avant le 12 décembre 2026. À ta prochaine connexion, nous te demandons ta date de naissance complète. Nous te demandons aussi de confirmer ton adresse e-mail si ce n’est pas encore fait. Tant que les deux ne sont pas faits, tu peux lire, mais tu ne peux pas publier, commenter ni envoyer de messages.

Connexion avec Google, Microsoft ou Discord. Ces services ne nous disent pas quel âge tu as. La date de naissance et, là où elle est demandée, la vérification de l’âge s’appliquent donc quand même.

Enseignement. Un adulte peut demander un badge Enseignement en confirmant une adresse e-mail d’école ou en envoyant une preuve qu’il enseigne. Notre équipe vérifie la preuve, puis la supprime. Le badge permet de créer des espaces de classe. Ce n’est pas une vérification des antécédents.

## 3. Ton compte

**En bref**

- Une personne, un compte. Garde ton mot de passe pour toi.
- Dis-le-nous tout de suite si quelqu’un d’autre entre dans ton compte.
- Les comptes de notre équipe sont séparés et ne peuvent pas servir de comptes de membre.

**Texte complet**

Ton compte est pour toi et personne d’autre. Ne le partage pas, ne le vends pas et ne laisse personne d’autre s’en servir. Utilise une adresse e-mail à laquelle tu as accès, car elle nous sert à protéger ton compte. Si tu perds cette adresse, nous ne pourrons peut-être pas te rendre le compte.

Garde ton mot de passe en lieu sûr et choisis-en un différent de ceux de tes autres comptes. Si tu penses que quelqu’un est entré dans ton compte, change ton mot de passe, déconnecte tous les appareils depuis les Paramètres et dis-le-nous. Tu n’es pas responsable de ce que quelqu’un a fait après que tu nous as dit qu’il était entré.

Tu choisis un nom d’utilisateur et tu peux ajouter un nom de plume. Les deux doivent respecter les Règles de la communauté et ne doivent pas te faire passer pour quelqu’un d’autre, y compris notre équipe. Les noms d’utilisateur qui finissent par _{{productName}} sont ceux de notre équipe. Tu peux changer ton nom de plume une fois tous les 30 jours.

Tu peux avoir un seul compte. Si nous avons fermé un de tes comptes parce que tu n’as pas respecté les règles, tu ne peux pas en ouvrir un autre tant que l’exclusion dure, sauf si nous l’acceptons par écrit. La section 15 dit combien de temps dure une exclusion.

## 4. Tes textes restent à toi

**En bref**

- Tu gardes tous les droits sur ce que tu écris.
- Tu nous donnes une autorisation limitée et gratuite de conserver tes textes et de les montrer au public que tes paramètres permettent. Elle prend fin quand tu supprimes l’œuvre.
- Nous ne vendons et n’adaptons jamais ton œuvre. Nous ne l’utilisons jamais pour entraîner une IA, et nous ne laissons jamais personne d’autre le faire.

**Texte complet**

Ce que tu écris t’appartient. Tu gardes les droits d’auteur sur tes histoires, poèmes, pièces, essais, commentaires, messages et images. Tu gardes aussi tes droits moraux. Tu choisis le nom que porte ton œuvre, et ton œuvre reste entière.

L’autorisation que tu nous donnes. Quand tu enregistres ou publies quelque chose sur {{productName}}, tu nous donnes une licence aux conditions suivantes :

- Ce qu’elle couvre. Nous pouvons conserver ton œuvre et la montrer au public que tes paramètres permettent. Nous pouvons la montrer sur le site {{productName}} et, quand elles existeront, dans les applis {{productName}}. Nous ne pouvons la copier que dans la mesure où le fonctionnement de {{productName}} le demande. Cela veut dire notre base de données, nos sauvegardes et des caches de courte durée (des copies temporaires qui aident les pages à s’afficher plus vite).
- Les versions techniques nécessaires. Nous pouvons changer la taille des images et ajuster le texte à différents écrans. Nous pouvons montrer la carte de ton histoire (couverture, titre, résumé et nom de plume) dans les rayons, dans les listes et dans les aperçus de liens. Nous pouvons laisser les moteurs de recherche voir ce que tes paramètres et ton âge permettent. Nous pouvons mettre ton œuvre dans les fichiers que tu demandes à exporter.
- Ce qu’elle ne couvre jamais. Nous ne pouvons pas vendre ton œuvre, l’imprimer ni en faire un livre numérique. Nous ne pouvons pas la traduire, l’adapter ni la modifier. Il y a une exception. Si ton œuvre est signalée et que notre équipe de modération ne sait pas lire sa langue, une machine peut la traduire pour elle, uniquement pour qu’elle puisse décider de la suite à donner au signalement. Nous ne pouvons pas l’utiliser dans de la publicité en dehors de {{productName}}. Nous ne pouvons la donner à personne pour ses propres besoins. Nous ne pouvons pas l’utiliser, ni laisser quelqu’un l’utiliser, pour entraîner ou améliorer une IA. Si un jour nous voulons l’une de ces choses, nous te le demandons d’abord, à part et par écrit.
- Non exclusive, mondiale et gratuite. Non exclusive veut dire que tu peux publier ton œuvre partout ailleurs. Mondiale veut dire qu’on peut la voir partout où {{productName}} est ouvert. Gratuite veut dire qu’aucun de nous ne paie l’autre pour la licence.
- Les entreprises qui nous aident. Certaines entreprises hébergent et font fonctionner {{productName}} pour nous, et la Politique de confidentialité en donne la liste. Elles ne peuvent traiter ton œuvre que pour faire ce travail pour nous.
- Combien de temps elle dure. Elle prend fin quand tu supprimes l’œuvre, ou quand l’œuvre est supprimée avec ton compte. Des copies peuvent rester jusqu’à 7 jours dans les caches et jusqu’à 30 jours dans les sauvegardes. Nous gardons une copie plus longtemps dans deux cas seulement. Soit la loi l’exige, soit nous en avons besoin pour un signalement en cours, une affaire en justice ou l’injonction d’une autorité. Nous la gardons alors seulement tant que cela dure.
- Qui la détient : l’exploitant nommé sur la page Contact. Si une société reprend {{productName}} plus tard, la licence lui est transmise aux mêmes conditions.

IA et extraction automatique. Nous réservons les droits sur les textes des membres contre la fouille de textes et de données. La fouille de textes et de données veut dire l’utilisation de logiciels pour analyser de grandes quantités de texte. Nous l’indiquons dans le format lisible par machine que le droit de l’UE reconnaît, pour que les logiciels puissent aussi le lire.

Le texte des histoires des membres (leurs chapitres) est fermé à tous les robots d’IA que nous connaissons. Il ne sert jamais à entraîner une IA. Chaque entreprise qui traite ton œuvre pour nous s’engage par contrat à ne pas l’utiliser pour entraîner une IA.

Les moteurs de recherche et les outils d’IA peuvent ouvrir la page de présentation d’une histoire et les profils des membres adultes, pour qu’on puisse les trouver. La page de présentation montre le titre, le nom de plume, le résumé et les tags. Les moteurs de recherche et les outils de recherche par IA peuvent aussi lire le texte de la plupart des classiques du domaine public.

Messages des forums. Quand tu supprimes ton compte, tes messages dans les forums restent, pour que les conversations gardent leur sens. Ils s’affichent sous « Compte supprimé ». La licence sur ces messages dure tant qu’ils restent en ligne. Supprime un message avant de partir si tu veux qu’il disparaisse, ou demande-nous d’en retirer tes informations personnelles.

Ta copie. Tu peux télécharger tes histoires en fichiers Word depuis les Paramètres à tout moment. Garde ta propre copie de tout ce qui compte pour toi.

Protection contre la copie. Nous désactivons le clic droit et la copie sur le texte des chapitres. Cela rend la copie plus difficile, mais ne peut pas l’empêcher : les captures d’écran marchent toujours.

## 5. Ce que tu publies

**En bref**

- Publie seulement ce que tu as écrit ou ce que tu as le droit de partager.
- Classe chaque histoire honnêtement : Tout public, Jeunes adultes ou Adultes.
- Indique la fan fiction, la parodie et l’aide de l’IA.
- Une classification ne rend jamais permis un contenu interdit.

**Texte complet**

Tu es responsable de tout ce que tu publies, commentes, téléverses ou envoies.

Ton propre travail. Publie seulement des œuvres que tu as écrites ou que tu as le droit de partager. Les œuvres du domaine public sont permises si tu l’indiques. Les courtes citations sont permises pour une critique, une analyse, un commentaire ou une parodie, si tu nommes l’auteur et la source. Copier le texte de quelqu’un d’autre et le présenter comme le tien, c’est du plagiat, et nous le retirons.

Fan fiction. Tu peux publier de la fan fiction, de la parodie et d’autres œuvres construites sur l’univers de quelqu’un d’autre si tu respectes ces règles :

- c’est toi qui l’as écrite ;
- elle n’est pas vendue ;
- elle ne copie pas de longs passages de l’original ;
- tu l’indiques quand tu publies.

Si le titulaire des droits nous dit qu’une œuvre de fan porte atteinte à ses droits, nous suivons la section 7.

Personnes réelles. Tu peux écrire de la fiction sur de vraies personnalités publiques si tu indiques clairement que c’est de la fiction. Tu ne peux pas :

- écrire du contenu sexuel sur une personne réelle, quelle qu’elle soit ;
- mettre dans une histoire des informations privées de personnes réelles ;
- te servir de la fiction pour harceler, menacer ou ridiculiser une personne privée.

Classification. Classe chaque histoire Tout public, Jeunes adultes ou Adultes, selon son passage le plus fort. Le « i » à côté de chaque classification dit à qui elle s’adresse, et les Règles de la communauté le disent aussi. Avant l’âge d’une classification, on ne peut ni trouver ni ouvrir l’histoire, et on ne peut pas publier avec cette classification. Seuls les membres de 18 ans et plus peuvent donc lire ou publier des histoires Adultes. Si nous pensons qu’une classification est trop basse, nous la relevons et te disons pourquoi. Nous n’abaissons jamais une classification que tu as choisie. Une classification ne permet jamais ce que les Règles de la communauté interdisent.

Écrire avec l’IA. Quand tu publies, choisis « Sans IA », « IA pour chercher des idées ou faire un plan » ou « Écrite en partie par l’IA ». Il arrive que plusieurs personnes signalent qu’une histoire a été écrite par l’IA sans que ce soit indiqué. Si notre équipe de modération le confirme, l’histoire reçoit la mention « Écrite par l’IA, non indiqué » et tu reçois un avertissement. Nous n’utilisons jamais les scores des détecteurs d’IA pour décider, car ils se trompent souvent.

Images. Tu peux téléverser toute image qui ne montre aucune personne réelle et qui ne contient jamais de nudité ni de contenu sexuel. Cela vaut aussi pour les histoires Adultes. Nous pouvons vérifier les images quand elles sont téléversées, et une personne regarde chaque image signalée. Si une image montre une personne de moins de 18 ans de façon sexuelle, nous la retirons immédiatement et fermons le compte. Nous la signalons aussi là où la loi l’exige.

## 6. Ce que personne ne peut faire sur {{productName}}

**En bref**

- Ne pas enfreindre la loi, les Règles de la communauté ni les droits des autres.
- Pas de robots, d’extraction automatique, de faux comptes, de fausses lectures ni de contournement de nos limites.
- Pas de faux signalements.

**Texte complet**

Que tu aies un compte ou non, tu ne peux pas :

- publier ou envoyer quoi que ce soit d’illégal, ou d’interdit par les Règles de la communauté ;
- te faire passer pour quelqu’un d’autre, y compris notre équipe ;
- envoyer du spam ou des chaînes de messages, t’abonner en masse à des comptes, ou faire de la publicité en dehors des endroits que nous autorisons ;
- gonfler les lectures, les J’aime, les abonnements ou les rangs avec des robots, des comptes en plus ou des échanges ;
- copier, extraire, parcourir ou télécharger le contenu de {{productName}} par des moyens automatisés (les moteurs de recherche peuvent parcourir ce que nos paramètres permettent) ;
- utiliser le contenu de {{productName}} pour construire un jeu de données ou entraîner une IA ;
- contourner nos règles d’âge, nos fonctions de sécurité, les blocages, les limites de fréquence ou une suspension ;
- ouvrir un nouveau compte tant que tu es sous le coup d’une exclusion ;
- casser, surcharger, sonder ou attaquer {{productName}} ;
- essayer d’atteindre des données que tu n’as pas le droit de voir ;
- faire des signalements que tu sais faux, ou signaler la même chose encore et encore pour harceler quelqu’un.

Si tu fais des signalements faux ou répétés, nous pouvons arrêter de traiter tes signalements pendant un certain temps. Nous te disons pourquoi. Si tu trouves un problème de sécurité, écris-nous à l’adresse de contact.

## 7. Signaler une atteinte au droit d’auteur ou un plagiat

**En bref**

- Si quelqu’un a publié ton œuvre sans autorisation, dis-le-nous avec le formulaire de signalement.
- La personne qui a publié le texte peut répondre. Nous décidons selon les faits et vous le disons à tous les deux.
- Trois atteintes confirmées au droit d’auteur ferment un compte.

**Texte complet**

Si tu penses que quelque chose sur {{productName}} porte atteinte à ton droit d’auteur ou à un autre droit, utilise le formulaire de signalement. Choisis « Copié d’une œuvre publiée » si le texte vient d’un livre ou d’un article. Choisis « Droit d’auteur » pour toute autre copie de ton œuvre, et « Autre » pour tout autre droit. Dis-nous :

- qui tu es ;
- quelle œuvre est à toi ;
- où se trouve la copie sur {{productName}} ;
- pourquoi tu penses qu’elle porte atteinte à tes droits.

Nous pouvons te demander une preuve.

Nous disons à la personne qui a publié le texte ce qui a été signalé, et elle peut répondre. Si le signalement est clair et fondé, nous retirons ou masquons la copie. Nous envoyons à cette personne un exposé des motifs, c’est-à-dire un message qui dit ce que nous avons fait et pourquoi (section 8). Si elle montre que le signalement était erroné, nous remettons l’œuvre en ligne et vous le disons à tous les deux.

Chaque atteinte confirmée au droit d’auteur compte comme une sanction. Une sanction dure 12 mois. Un compte qui a trois sanctions en cours est fermé. Un seul cas grave, comme la mise en ligne d’un livre publié entier, peut fermer un compte immédiatement. Une sanction est retirée si une réponse au signalement ou une réclamation aboutit.

## 8. Comment marche la modération

**En bref**

- Une personne lit chaque signalement. Les plus graves passent en premier.
- Tout manquement peut fermer un compte immédiatement. Enfreindre la loi ou les règles de sécurité le ferme toujours.
- Pour les Règles de la communauté, nous avertissons d’habitude d’abord. Après trois sanctions, le manquement suivant ferme le compte.
- Nous ne modifions jamais tes mots, et tu sais toujours pourquoi.

**Texte complet**

C’est notre propre équipe qui modère {{productName}}, en roumain et en anglais. Nous ne faisons pas appel à des entreprises de modération extérieures. Nous n’analysons pas tes textes automatiquement. Nous agissons sur signalement. Si notre équipe de modération ne sait pas lire la langue d’un signalement, une machine peut le traduire pour elle. C’est toujours une personne qui décide. Tout le monde peut signaler une histoire, un chapitre, un commentaire, un profil, un espace, une discussion, un message du forum, une image ou un message privé, avec ou sans compte. Nous traitons en premier tout ce qui peut mettre un enfant en danger.

Ce que nous pouvons faire. Si quelque chose enfreint la loi, ces conditions ou les Règles de la communauté, nous pouvons :

- masquer une histoire, un chapitre ou un message, ou limiter les personnes qui peuvent le voir ;
- changer ses paramètres : où on peut le lire, si les commentaires sont ouverts, sa classification (seulement la relever) et ses mentions ;
- corriger ses détails : catégorie, tags ou langue ;
- retirer une partie illégale, ou les informations personnelles de quelqu’un. Nous coupons exactement ce passage et laissons une marque visible : « [Retiré par l’équipe de modération] » ;
- masquer une couverture (une couverture automatique s’affiche à la place) ou masquer un titre sur les pages publiques jusqu’à ce que tu le changes ;
- ajouter une note à une histoire dont nous avons confirmé qu’elle était copiée, ou la retirer ;
- t’avertir, limiter ce que tu peux faire pendant un certain temps, suspendre ton compte ou le fermer.

Comment nous choisissons. Un manquement à ces conditions ou aux Règles de la communauté peut entraîner la fermeture immédiate de ton compte, sans avertissement préalable. Ce que nous faisons d’habitude dépend du type de règle que tu n’as pas respectée.

Fermé immédiatement. Certaines règles gardent {{productName}} légal et sûr. Si tu enfreins la loi ou l’une de ces règles, nous fermons le compte immédiatement, sans avertissement. Cela concerne :

- faire du mal à un enfant, ou l’approcher à des fins sexuelles ;
- le contenu terroriste ;
- les vraies menaces de violence ;
- le partage d’images intimes de quelqu’un ;
- donner une fausse date de naissance ;
- cacher où tu te trouves à l’inscription, par exemple avec un VPN ;
- contourner une vérification de l’âge, le consentement d’un parent ou responsable légal, ou une exclusion ;
- utiliser le compte ou l’identité de quelqu’un d’autre ;
- acheter ou vendre des comptes.

Si nous devons d’abord vérifier quelque chose, par exemple une traduction, nous suspendons le compte jusqu’à la fin de la vérification.

Nous pouvons aussi prévenir la police.

Des avertissements d’abord. Les Règles de la communauté portent sur la façon dont nous nous traitons les uns les autres, sur les classifications et les mentions, sur le spam et sur l’honnêteté. Si tu ne respectes pas l’une d’elles, nous essayons d’abord de comprendre ce qui s’est passé. D’habitude, nous avançons étape par étape. Chaque étape est une sanction, et une sanction reste sur le compte pendant 12 mois :

1. Première sanction : un avertissement, et nous expliquons ce qu’il faut changer.
1. Deuxième sanction : un avertissement et une limitation de 7 jours, par exemple pas de commentaires ni de messages.
1. Troisième sanction : un avertissement et une suspension de 30 jours.
1. Après trois sanctions, le manquement suivant ferme le compte.

Un manquement grave peut faire sauter des étapes.

Ce que nous ne faisons jamais. Notre équipe ne modifie jamais tes mots, même si tu le demandes. Nous n’écrivons jamais un nouveau titre à ta place.

Nous te répondons toujours. Nous gardons une trace de chaque étape. Nous pouvons annuler chaque étape sauf une : quand nous supprimons une image qui montre des violences sexuelles sur un enfant, elle disparaît définitivement. Si nous retirons ou limitons quelque chose, ou si nous limitons ton compte, tu reçois un exposé des motifs. Il te dit :

- ce que nous avons fait ;
- les faits ;
- si un outil automatique est intervenu ;
- la règle ou la loi sur laquelle nous nous appuyons ;
- comment contester la décision.

Nous ne pouvons attendre avant de te le dire que là où la loi l’exige, par exemple pendant une enquête de police.

Les messages privés ne sont pas chiffrés de bout en bout, ce qui veut dire que nous pouvons techniquement les lire. Nous en avons besoin pour vérifier les messages signalés. Notre équipe ne lit un message privé que s’il fait partie d’un signalement ou si la loi l’exige.

Espaces. Les personnes responsables d’un espace, et celles qu’elles choisissent pour le modérer, s’occupent de leur propre espace. Dans un espace de classe, c’est la personne qui enseigne qui modère. Notre équipe de modération peut agir dans tous les espaces, et sa décision passe en premier.

Autorités. Nous exécutons une injonction de retrait de contenu terroriste dans l’heure. Si nous apprenons que la vie ou la sécurité de quelqu’un est en danger, nous pouvons prévenir la police ou les services d’urgence.

## 9. Contester une décision

**En bref**

- Tu peux nous demander de réexaminer une décision pendant six mois.
- Si tu n’es toujours pas d’accord, tu peux saisir un organe de règlement extrajudiciaire des litiges certifié ou un tribunal.

**Texte complet**

Tu peux contester toute décision sur ton contenu ou ton compte. Toute personne qui a fait un signalement peut aussi contester notre décision sur ce signalement. Tu as six mois. Utilise le lien dans notre message, ou les Paramètres. Si possible, une autre personne que celle qui a pris la première décision l’examine. Nous te disons le résultat et pourquoi. Si nous nous sommes trompés, nous annulons la mesure.

Si tu es dans l’UE, tu peux aussi porter le litige devant un organe de règlement extrajudiciaire des litiges certifié au titre du règlement sur les services numériques. Nous y participons de bonne foi. Tu peux saisir un tribunal à tout moment.

## 10. Comment nous classons et recommandons

**En bref**

- Les rayons se servent des lectures, des J’aime, des commentaires, des partages et des chapitres terminés de tout le monde.
- Un seul rayon, « Parce que tu as lu », se sert des histoires que tu as terminées. Tu peux la désactiver.
- Un sponsor ne peut jamais faire monter une histoire dans une liste.

**Texte complet**

La page Lire mélange des rayons comme Populaires, Nouveau, Terminées et Nouveautés qui montent, pour qu’on y trouve de nouvelles plumes aussi bien que des plumes connues. La place d’une histoire dans Populaires vient des lectures, des J’aime, des commentaires, des partages et du nombre de personnes qui terminent ses chapitres. L’activité récente compte plus. Nous n’utilisons jamais les votes contre, qui sont privés. Notre équipe choisit À la une cette semaine.

Un seul rayon se base sur ce que tu lis. « Parce que tu as lu » propose des histoires à partir de celles que tu as terminées. Au départ, il est activé pour les adultes et désactivé pour toute personne de moins de 18 ans. Tu peux le désactiver ou l’activer dans Paramètres › Confidentialité. « Histoires similaires » utilise seulement les totaux de ce que beaucoup de personnes ont terminé, sans noms. Les catégories et les tags que tu choisis décident quels rayons tu vois en premier, et tu peux les changer dans les Paramètres. Tu vois seulement les histoires classées pour ton âge. La page « Comment marche le classement » donne la liste de tous les signaux avec des mots simples.

## 11. Publicité et sponsors

**En bref**

- Il n’y a pas de publicité sur {{productName}} aujourd’hui.
- Si nous en ajoutons, elle sera signalée et jamais personnalisée. Elle n’apparaîtra jamais dans une histoire. Nous mettrons d’abord ces conditions à jour.

**Texte complet**

Il n’y a ni publicité ni contenu sponsorisé sur {{productName}} aujourd’hui. Si nous ajoutons de la publicité :

- nous la signalons par le mot « Publicité » ;
- nous la choisissons seulement d’après la page affichée, jamais d’après quoi que ce soit sur toi ;
- nous ne la montrons jamais dans le texte d’une histoire ni dans les espaces de classe ;
- nous ne la montrons jamais sur les pages d’inscription, de sécurité, d’aide ni sur les pages juridiques ;
- nous mettons ces conditions à jour et te prévenons avant qu’elle commence.

Les sponsors n’auront jamais leur mot à dire sur ce que nous publions, classons ou retirons.

## 12. Formules et Pro gratuit

**En bref**

- {{productName}} est gratuit. Pro est gratuit pendant un certain temps pour les premiers membres.
- Pro gratuit ne devient jamais une formule payante tout seul.
- Nous n’acceptons pas encore de paiements.

**Texte complet**

La durée de ton Pro gratuit dépend de ton inscription :

- avec un lien d’invitation, 24 mois à partir du jour de ton inscription ;
- avec une inscription au plus tard le 31 janvier 2027 (heure de Roumanie), 12 mois ;
- si les deux s’appliquent, la durée la plus longue.

Pro gratuit ne coûte rien et nous ne demandons jamais ta carte bancaire. Il ne devient jamais une formule payante tout seul. Quand il se termine, ton compte revient à la formule gratuite, sauf si tu choisis toi-même une formule payante. Nous montrons sur {{productName}} ce que Pro comprend. Nous te prévenons au moins 30 jours avant la fin de ton Pro gratuit.

Nous n’acceptons pas de paiements aujourd’hui. Tant que c’est le cas, chaque membre a toutes les fonctions Premium gratuitement. Premium veut dire ce que {{productName}} décrit comme Premium à ce moment-là. Avant d’accepter des paiements, nous ajouterons les conditions des formules payantes et nous te le dirons d’abord. Elles comprendront ton droit de rétractation de 14 jours là où la loi le donne.

## 13. Autres services et liens

Les liens dans les histoires et les messages mènent à des sites que nous ne contrôlons pas.

## 14. Quand ces conditions changent

**En bref**

- Nous prévenons au moins 30 jours avant un changement important, et tu l’acceptes avant de publier à nouveau.
- Un changement ne s’applique jamais au passé.

**Texte complet**

Nous changeons ces conditions seulement pour une bonne raison :

- un changement de la loi, ou l’injonction d’une autorité ;
- une fonction ajoutée ou retirée ;
- un changement dans la façon dont nous exploitons {{productName}}, par exemple si une société le reprend ;
- un abus ou un risque pour la sécurité que nous devons traiter ;
- pour rendre les conditions plus claires.

Pour un changement important, nous te disons sur {{productName}} et par e-mail ce qui a changé et pourquoi. Nous te prévenons au moins 30 jours avant, sauf si la loi ou un risque pour la sécurité demande d’aller plus vite. Tu peux continuer à lire, mais tu acceptes la nouvelle version avant de publier à nouveau. Si tu ne veux pas l’accepter, tu peux télécharger tes données et supprimer ton compte.

Un changement ne s’applique jamais à ce qui s’est passé avant lui. La correction d’une faute ou une formulation plus claire qui ne change pas le sens prend effet dès que nous la publions.

Tu peux lire ces conditions dans toutes les langues que {{productName}} propose. Toutes les versions ont la même valeur. Si elles diffèrent un jour, c’est la plus favorable pour toi qui s’applique. Si une version courte et le texte complet semblent se contredire, c’est le texte complet qui s’applique, et nous corrigeons la version courte.

## 15. Départ, suspension et fermeture

**En bref**

- Tu peux supprimer ton compte à tout moment, et tu as 14 jours pour changer d’avis.
- Nous pouvons suspendre ou fermer un compte qui ne respecte pas les règles (section 8), et nous te disons pourquoi.
- Les comptes inutilisés sont fermés après 5 ans.

**Texte complet**

Départ. Tu peux supprimer ton compte à tout moment depuis les Paramètres. Nous le désactivons tout de suite et le supprimons définitivement après 14 jours. Tu peux changer d’avis avant. Les sauvegardes qui le contiennent encore sont écrasées dans les 30 jours qui suivent. Nous supprimons tes histoires, tes chapitres et tes commentaires avec le compte. Tes messages dans les forums restent, sous « Compte supprimé ». Télécharge d’abord tes données et tes histoires si tu veux les garder.

Suspension. Pendant que ton compte est suspendu, tu peux toujours te connecter, lire, faire une réclamation et télécharger tes données. Tu ne peux pas publier, commenter ni envoyer de messages. Nous te disons combien de temps cela dure.

Fermeture. Si nous fermons ton compte parce que tu n’as pas respecté les règles, il reste fermé. Tu ne peux pas en ouvrir un autre tant que l’exclusion dure. Nous bloquons l’adresse e-mail que tu utilisais. Nous pouvons fermer tout nouveau compte dont nous avons des raisons sérieuses de penser qu’il est à toi. Avant de fermer un compte, nous te le disons et te laissons la possibilité de répondre. Nous ne le faisons pas quand le dommage est grave ou que la loi nous en empêche.

Combien de temps dure une exclusion. Une exclusion dure 3 ans. Les 3 ans commencent le jour où nous fermons le compte. Si tu fais une réclamation, ils commencent le jour où nous décidons de la réclamation. Si nous avons fermé le compte à cause d’une image sexuelle d’un enfant, tu ne pourras jamais en ouvrir un autre. Si nous l’avons fermé seulement parce que tu n’as pas envoyé de justificatif d’âge, l’exclusion dure 12 mois. Si tu avais moins de 18 ans au moment de l’exclusion, tu peux nous demander de mettre fin à l’exclusion plus tôt. Une personne décide et te dit pourquoi.

Une copie de tes données. Quand nous fermons ton compte, nous t’envoyons par e-mail un lien vers une copie de tes données, avec tes histoires dedans. Tu n’as pas à la demander. De ce que tu as créé, nous laissons de côté seulement ce qu’il est illégal de partager. Nous te disons ce que nous avons laissé de côté et pourquoi. La copie ne contient pas non plus les informations sur d’autres personnes, nos notes internes ni certaines données de sécurité et de protection. Elles sont absentes de tout téléchargement de données. Si la loi ou une affaire de police nous oblige à attendre, nous envoyons la copie plus tard. Si tu n’as jamais confirmé ton adresse e-mail, écris-nous depuis cette adresse et nous t’envoyons le lien. Le lien marche pendant 7 jours au plus. S’il ne marche plus, demande-nous-en un nouveau.

Ce que nous supprimons. Nous supprimons les histoires et tout le reste du compte fermé 12 mois après le début de l’exclusion. Nous t’écrivons par e-mail 30 jours avant. Nous les supprimons plus tôt, 30 jours après la fermeture du compte, dans deux cas. Soit nous avons de bonnes raisons de penser que tu n’as pas l’âge de t’inscrire dans ton pays, soit un parent ou responsable légal doit donner son accord et ne l’a pas fait. Nous t’envoyons d’abord la copie. Tu peux nous demander de les supprimer plus tôt. Nous t’envoyons alors d’abord la copie, et nous les supprimons dans le mois qui suit ta demande. Tant qu’une réclamation, une affaire ou l’injonction d’une autorité est en cours, nous attendons pour les éléments concernés. Une fois que nous avons supprimé quelque chose, nous ne pouvons pas le récupérer, même si ta réclamation aboutit. La Politique de confidentialité dit ce que nous gardons.

Les comptes que personne n’utilise. Si personne ne se connecte à un compte pendant 5 ans, nous le fermons et le supprimons. Nous envoyons d’abord les e-mails décrits dans la Politique de confidentialité. Nous gardons ensuite ses histoires, ses chapitres et son Story Atlas (pas les images) dans une archive privée pendant 5 ans de plus. Personne ne lit l’archive. Pour récupérer les histoires, ouvre un nouveau compte avec la même adresse e-mail et prouve que l’ancien était à toi. Si tu supprimes toi-même ton compte, nous n’archivons rien.

Si nous fermons {{productName}}, nous te le disons au moins 60 jours avant, pour que tu puisses télécharger tes données et tes histoires.

Si un membre meurt. Un membre de sa famille ou la personne chargée de sa succession peut nous écrire. Nous fermons le compte et, là où la loi le permet, nous lui disons comment les histoires peuvent être conservées.

Ce qui reste après la fin. Les sections 4 (pour les messages de forum qui restent en ligne), 7, 9, 16 et 17 continuent de s’appliquer après la fin du contrat.

## 16. Notre responsabilité

**En bref**

- Nous travaillons pour que {{productName}} reste sûr et disponible, mais il peut parfois tomber en panne.
- Nous sommes responsables du dommage que nous causons, comme le dit la loi. Tu gardes tes droits de consommateur.
- Certains classiques sont des documents historiques que nous n’approuvons pas. Tu choisis de les ouvrir et tu réponds de ce que tu en fais.

**Texte complet**

Nous travaillons pour que {{productName}} reste sûr, privé et disponible, et pour respecter ces conditions. Nous ne pouvons pas promettre qu’il sera toujours disponible ou sans erreur. Nous pouvons changer ou retirer des fonctions. Si nous en retirons une dont tu as besoin, nous te le disons suffisamment à l’avance.

La loi donne aux consommateurs une garantie légale pour les services numériques, et tu la gardes. Si {{productName}} ne marche pas comme ces conditions le décrivent, nous le réparons. Tu as aussi les autres recours que la loi prévoit.

Nous sommes responsables du dommage prévisible que nous causons en ne respectant pas ces conditions ou la loi. Rien dans ces conditions ne limite :

- notre responsabilité en cas de décès ou de dommage corporel ;
- notre responsabilité pour un dommage causé volontairement ou par une faute lourde ;
- tout droit que tu as en tant que consommateur et que la loi ne nous permet pas de limiter.

Nous ne sommes pas responsables de ce que les autres publient. Nous agissons en revanche sur les signalements, comme ces conditions l’expliquent.

Documents historiques de la bibliothèque. Certains classiques de la bibliothèque sont des documents historiques qui expriment des idées que nous rejetons. C’est le cas, par exemple, d’écrits politiques extrémistes d’extrême droite ou d’extrême gauche. Nous les hébergeons seulement pour qu’on puisse étudier et comprendre l’histoire. Les héberger ne veut pas dire que nous sommes d’accord avec eux ni que nous les recommandons.

- Classification Adultes : ces œuvres sont classées Adultes.
- Confirmation obligatoire : tu dois confirmer un avis avant de les lire.
- Limites légales : elles sont masquées dans les pays où la loi les interdit.
- Ta responsabilité : les lire est ton choix, et tu es responsable de ce que tu fais de ce que tu lis. Dans la mesure où la loi le permet, nous ne sommes pas responsables des opinions, des choix ou des actes des personnes qui les lisent. Nous gardons toute responsabilité que la loi ne nous permet pas de limiter (voir plus haut).

## 17. Réclamations, droit applicable et tribunaux

**En bref**

- Parle-nous-en d’abord. Nous répondons en roumain ou en anglais.
- Le droit suédois s’applique, mais tu gardes la protection des consommateurs du pays où tu habites et tu peux y saisir un tribunal.

**Texte complet**

Si quelque chose ne va pas, dis-le-nous d’abord par la page Nous contacter ou à l’adresse de contact. Pour les décisions sur un contenu ou un compte, utilise la procédure de réclamation de la section 9.

Si la façon dont nous avons traité une réclamation ne te satisfait pas, tu peux t’adresser :

- à Allmänna reklamationsnämnden (ARN, la commission suédoise des litiges de consommation), ou à l’organisme de consommation de ton lieu de résidence ;
- à Konsumentverket (l’autorité suédoise de la consommation), ou à l’autorité de la consommation de ton lieu de résidence, par exemple l’ANPC en Roumanie ;
- à la PTS (appelée Digitaliseringsmyndigheten à partir du 1er janvier 2027), l’autorité suédoise qui surveille les plateformes en ligne, ou au coordinateur pour les services numériques de ton propre pays de l’UE, par exemple l’ANCOM en Roumanie.

Le droit suédois régit ces conditions. Où que tu habites, dans l’UE ou ailleurs, tu gardes la protection des lois de consommation impératives de ton pays. Tu peux y saisir un tribunal. Nous ne demandons jamais aux consommateurs de renoncer au droit de saisir un tribunal ou de se joindre à une action de groupe.

Si un tribunal juge qu’une partie de ces conditions n’est pas valable, le reste s’applique toujours. Si nous ne faisons pas appliquer une clause tout de suite, nous pouvons encore le faire plus tard.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'fr', $legal_text$Politique de confidentialité$legal_text$,
  $legal_text$## En bref

- Nous recueillons le moins de données possible : ton e-mail, ton nom d’utilisateur, ta date de naissance et ce que tu choisis de publier.
- Nous nous en servons pour faire marcher ton compte, protéger les gens et respecter la loi. Nous ne nous en servons jamais pour choisir des publicités et nous ne te pistons pas.
- En dessous de l’âge du consentement numérique de ton pays (16 ans en Roumanie), un parent ou responsable légal doit aussi donner son accord.
- Quelques entreprises nous aident, la plupart dans l’UE. Chacune est nommée ici.
- Tu peux voir, télécharger, corriger et supprimer tes données. Tu peux aussi introduire une réclamation auprès d’IMY, l’autorité suédoise de protection des données, ou auprès de celle du pays où tu habites.

## 1. Qui s’occupe de tes données

**En bref**

- {{operatorName}}, le fondateur, qui exploite {{productName}}, est responsable de tes données.
- Des questions sur tes données : {{privacyEmail}}.

**Texte complet**

{{productName}} est exploité par son fondateur, {{operatorName}}, en tant que personne privée. Si une société le reprend plus tard, nous te le dirons avant. Notre adresse postale est sur la page Contact. Nous sommes le « responsable du traitement » de tes données personnelles. Cela veut dire que nous décidons comment et pourquoi elles sont utilisées, et que nous avons la responsabilité d’en prendre soin.

Comment nous joindre au sujet de tes données : {{privacyEmail}}, ou Nous contacter dans les Paramètres. Tu peux écrire en roumain ou en anglais.

Vu notre taille, nous n’avons pas à désigner de délégué à la protection des données. Les questions sur tes données vont à {{privacyEmail}}.

Espaces de classe. Dans un espace de classe, l’école est responsable des informations que fournit la personne qui enseigne, comme les documents de cours, les notes et les retours. Les élèves sont propriétaires de leur travail, et nous sommes responsables de tout le reste sur {{productName}}.

Cette politique peut changer. Si nous faisons un changement important, nous te le disons sur {{productName}} avant qu’il s’applique. Nous gardons chaque version précédente avec sa date. Si tu veux en lire une, demande-la-nous.

## 2. Ce que nous recueillons

**En bref**

- Ton e-mail, ton mot de passe, ta date de naissance, ton nom d’utilisateur et ton nom de plume, si tu en ajoutes un. Nous conservons ton mot de passe sous une forme que personne ne peut lire.
- Ce que tu écris, commentes et envoies dans des messages, et les images que tu téléverses.
- Au Royaume-Uni, en Australie et au Brésil, le résultat de ta vérification de l’âge par Didit : réussie ou non. Jamais la photo.
- Ton pays, que nous lisons à partir de ta connexion quand tu crées ton compte. Si ton inscription date du 12 décembre 2026 au plus tard, tu l’as peut-être choisi toi-même, avec ta province ou ton État. La section 3 dit à quoi il nous sert.
- Au Canada et aux États-Unis seulement : ta province ou ton État, s’il a ses propres règles d’âge. Nous le lisons à partir de ta connexion quand tu crées ton compte.

**Texte complet**

Nous recueillons le moins de données possible. Voici tout.

Ce que tu nous donnes :

- Ton compte : ton adresse e-mail, ton mot de passe et ta date de naissance. Nous conservons le mot de passe sous une forme illisible que personne ne peut lire, pas même nous. Nous ne te demandons jamais ton nom légal.
- Pro, si tu l’as gratuitement : la raison pour laquelle tu l’as et la date où il se termine. La raison est soit un lien d’invitation, soit une inscription au plus tard le 31 janvier 2027. Personne d’autre ne la voit sur {{productName}}.
- Ton profil : ton nom d’utilisateur, et ton nom de plume et ta bio si tu les ajoutes. Nous gardons l’avatar dessiné que tu composes comme une liste des choix que tu as faits. Ce n’est jamais une photo, et rien n’est téléversé.
- Tes paramètres : la langue de l’interface et l’apparence du site pour toi (thème, clair ou nuit, thèmes de saison activés ou non). Nous gardons aussi les catégories et les tags que tu aimes, et ton département ou ta région si tu en choisis un.
- Ton mois d’anniversaire, si tu en ajoutes un : le mois seulement, jamais le jour ni l’année. Personne d’autre ne le voit, et il nous sert seulement à te souhaiter un bon mois d’anniversaire. Tu peux le retirer dans les Paramètres à tout moment.
- Ce que tu crées : histoires, chapitres, brouillons, commentaires, messages de forum, messages privés, images et dessins. Aussi les classifications et les mentions que tu donnes à tes histoires.
- Ce que tu fais : les J’aime, les abonnements, ta bibliothèque et l’endroit où tu en es dans une histoire, et les votes contre, qui sont privés (seule notre équipe peut les voir). Les lectures sont comptées par jour, en totaux, et non comme une liste de qui a lu quoi. Il y a une exception. Dans une classe qui utilise des points, nous notons quels chapitres de tes camarades tu as ouverts, parce que tu peux donner des points seulement à un chapitre que tu as ouvert. La personne qui enseigne et tes camarades ne peuvent pas voir cette note.
- Tes jours d’écriture : combien de mots tu ajoutes à tes chapitres chaque jour. Nous gardons seulement le nombre, jamais les mots eux-mêmes. Aucun autre membre ne peut le voir.
- Quand tu nous contactes : tes messages à l’assistance, les signalements que tu fais, tes réclamations et tes demandes sur les données.
- Badge Enseignement, si tu en demandes un : ton adresse e-mail d’école ou la preuve que tu envoies. Nous supprimons la preuve une fois que nous l’avons vérifiée.
- Justificatif d’âge, seulement si nous te le demandons : un document comme un passeport, une carte d’identité ou un acte de naissance. Une personne de notre équipe s’en sert pour vérifier ton âge et pour rien d’autre. Nous le supprimons dès que nous avons décidé, dans les 30 jours au plus tard. Si tu n’as aucun document, un parent ou responsable légal peut t’aider. Nous avons alors son adresse e-mail, sa pièce d’identité et ton acte de naissance.

Ce que nous recevons d’autres personnes ou services :

- Didit : le résultat de ta vérification de l’âge, qui est « 13 ans ou plus », « 18 ans ou plus » ou non réussie. Nous recevons aussi la date et la méthode (estimation par selfie ou vérification par une personne). Didit ne nous envoie jamais la photo. Notre serveur lit l’âge estimé une seule fois, pour le comparer à ta date de naissance, et ne le garde jamais.
- Ton parent ou responsable légal, si tu n’as pas l’âge du consentement numérique de ton pays : son adresse e-mail et sa réponse. Nous gardons aussi la date et la version de cette politique qui lui a été montrée.
- Google, Microsoft ou Discord, si tu te connectes avec eux : ton adresse e-mail. Si tu l’autorises, nous recevons aussi ton nom (de Discord, ton nom d’utilisateur). Ils ne nous disent pas ton âge.
- Ton pays : à l’inscription, nous le lisons à partir de ta connexion internet et gardons seulement le code du pays. Au Canada et aux États-Unis, nous lisons aussi ta province ou ton État. Nous gardons son code seulement si cet endroit a ses propres règles d’âge.
- Ton fuseau horaire, comme Europe/Stockholm : nous le lisons à partir de ton appareil quand tu utilises {{productName}}. Nous gardons seulement le dernier. Aucun autre membre ne peut le voir, et les pages de notre équipe ne l’affichent pas.
- Ton adresse IP (le numéro qui identifie ta connexion internet) : quand tu crées un compte, nous gardons l’adresse sous une forme rendue illisible, pendant 30 jours, pour la sécurité. Supabase, qui gère notre connexion, garde aussi l’adresse complète de chaque connexion jusqu’à ce que tu te déconnectes sur cet appareil. Nous n’utilisons pas l’adresse complète et nous ne la montrons à personne, à une exception près. Si notre équipe confirme une image soupçonnée d’être une image sexuelle d’un enfant, nous gardons les adresses IP que nous avons pour ce compte, pour la police. Si un compte exclu a utilisé la même adresse rendue illisible au cours des 30 derniers jours, une personne de la modération regarde le nouveau compte. Nous ne bloquons personne à cause de cela, car des écoles et des familles partagent leur connexion.
- Comment l’appli marche pour toi : nous gardons une note chaque fois que l’appli demande quelque chose à nos serveurs. Elle dit de quel type de demande il s’agissait, si elle a marché, son code d’erreur et combien de temps elle a pris. Elle dit aussi sur quelle page tu étais, la version de l’appli et, si ta session est ouverte, l’identifiant de ton compte. Elle ne dit jamais ce que tu as envoyé ni ce que tu as vu. Seuls le propriétaire et les administrateurs peuvent la consulter, et nous enregistrons chaque consultation des demandes d’une personne. Nous supprimons les notes après 30 jours.
- Les autres : des signalements sur toi ou sur tes contenus et, dans un espace de classe, ce qu’ajoute la personne qui enseigne.
- Les autorités : les injonctions et les demandes qu’elles nous envoient.
- Notre équipe : de courtes notes que ses membres laissent sur ton compte les uns pour les autres. Par exemple, ce que tu as demandé à l’assistance ou ce que la modération a vérifié. Les notes contiennent des faits et ne sont jamais publiques. Tu peux demander à les voir.

Ton identifiant d’utilisateur. Chaque compte reçoit un identifiant aléatoire et permanent qui relie tout ce que tu crées sur {{productName}}. Aucun autre membre ne le voit jamais. Notre équipe peut le voir, pour trouver le bon compte. Tu le trouves dans les fichiers de données que tu télécharges.

Ce que nous ne recueillons jamais :

- ton nom légal ;
- ta position exacte ;
- tes contacts ;
- aucun selfie.

Les diplômes montrent ton nom de plume ou ton nom d’utilisateur. La personne qui enseigne peut imprimer des diplômes de classe avec les vrais noms. Elle écrit ces noms au moment d’imprimer, et nous ne les gardons pas.

Les seuls documents d’identité que nous détenons sont les justificatifs d’âge, envoyés pour qu’une personne les vérifie. Nous les supprimons dès que nous avons décidé (voir « Justificatif d’âge » plus bas).

Ce que tu dois nous donner. Pour créer un compte, nous avons besoin de ton adresse e-mail, d’un mot de passe ou d’un lien de connexion et de ta date de naissance. Si tu n’as pas l’âge du consentement numérique de ton pays, nous avons aussi besoin de l’accord de ton parent ou responsable légal. Sans cela, nous ne pouvons pas ouvrir de compte pour toi. Tout le reste dépend de toi.

Vérification de l’âge au Royaume-Uni, en Australie et au Brésil. Si tu t’inscris depuis l’un de ces pays, il te faut aussi une vérification de l’âge par Didit.

## 3. Pourquoi nous les utilisons

**En bref**

- Pour faire marcher ton compte et montrer ton travail au public.
- Pour protéger les gens, avec la vérification de l’âge, le consentement parental et la modération, qui peut comprendre la vérification des images.
- Nous utilisons tes données pour te donner le service que tu as demandé en t’inscrivant, parce que la loi l’exige, ou pour que {{productName}} reste sûr. Quelques options en plus demandent ton consentement. Chaque utilisation et sa raison sont indiquées plus bas.

**Texte complet**

La loi dit qu’il nous faut une raison valable, appelée « base légale », pour chaque façon d’utiliser tes données. Voici les raisons que nous utilisons :

- Contrat : nous avons besoin des données pour te donner ce que tu as demandé en t’inscrivant.
- Obligation légale : une loi nous dit d’utiliser les données.
- Consentement : toi, ou ton parent ou responsable légal, avez dit oui.
- Intérêt légitime : nous avons une bonne raison d’utiliser les données, et tes droits ne pèsent pas plus lourd. Tu peux t’y opposer.
- Intérêts vitaux : nous devons protéger la vie ou la sécurité de quelqu’un.

Voici chaque utilisation et sa raison.

Faire marcher ton compte et montrer ton travail. Cela comprend :

- créer ton compte, et te donner Pro gratuitement si tu y as droit ;
- montrer tes histoires, tes commentaires et tes messages au public que tes paramètres permettent ;
- les messages privés, les notifications, ta bibliothèque et tes paramètres.

Base légale : le contrat entre nous. C’est ce que tu as demandé en acceptant les Conditions d’utilisation (RGPD, art. 6, par. 1, point b)). Si tu n’as pas l’âge du consentement numérique de ton pays, ton parent ou responsable légal doit aussi donner son accord.

Ta date de naissance. Elle nous sert à appliquer les règles d’âge le bon jour. Ces règles décident quelles histoires tu peux voir et quand les protections pour les moins de 18 ans s’appliquent. Là où ton pays le demande, elles décident aussi si un parent ou responsable légal doit donner son accord. Nous demandons la date entière parce que l’année seule ne nous dit pas quel jour exactement tu as 13, 16 ou 18 ans.

Base légale : le contrat avec toi (RGPD, art. 6, par. 1, point b)) et nos obligations légales de protéger les mineurs (RGPD, art. 6, par. 1, point c) ; règlement sur les services numériques, art. 28).

Vérifier ton âge. La loi exige une vraie vérification de l’âge au Royaume-Uni, en Australie et au Brésil. Si tu t’inscris depuis l’un de ces pays, Didit vérifie ton âge. Nous gardons le résultat, la méthode et la date. Dans les autres pays, il n’y a pas de selfie. Nous utilisons la date de naissance que tu donnes. Si nous avons de bonnes raisons de penser qu’elle est fausse, nous te demandons un justificatif d’âge (Conditions d’utilisation, section 2).

Base légale : notre obligation légale dans ces pays. Pour l’estimation par selfie, c’est ton consentement explicite sur l’écran de Didit (RGPD, art. 9, par. 2, point a)).

Justificatif d’âge. Parfois, une personne doit vérifier ton âge. Par exemple, une vérification de l’âge peut ne pas correspondre à la date de naissance que tu as donnée. Ou nous pouvons avoir de bonnes raisons de penser qu’une date de naissance est fausse. Nous ouvrons alors une demande d’assistance et te demandons un justificatif d’âge. Jusqu’à notre décision, tu peux seulement lire.

Nous te demandons aussi un justificatif d’âge si tu nous dis que ta date de naissance est fausse, alors que la date de ton compte indique moins de 18 ans et que la bonne date te donne un âge plus élevé. Pendant que nous vérifions cela, tu peux utiliser ton compte comme avant.

Tu peux envoyer un passeport, une carte d’identité ou un acte de naissance. Tout document officiel qui montre ta date de naissance convient, car tout le monde n’a pas de carte d’identité à ton âge. Envoie le document entier, sans rien de masqué ni de coupé, pour que nous puissions voir qu’il est authentique.

Si tu n’as aucun document, un parent ou responsable légal peut t’aider. Tu nous donnes son adresse e-mail et nous lui envoyons un lien privé. Cette personne envoie sa propre pièce d’identité et ton acte de naissance. Les deux nous servent seulement à confirmer ton âge et le fait qu’elle est bien ton parent ou responsable légal. Les règles de suppression ci-dessous s’appliquent aussi à ces fichiers.

Une personne de notre équipe vérifie le document. Nous regardons seulement ta date de naissance et si le document est authentique. Nous n’en copions rien d’autre, et il nous sert seulement à confirmer ton âge. Nous supprimons le fichier dès que nous avons décidé, dans les 30 jours au plus tard. Nous gardons seulement le résultat, la date et la personne qui a décidé.

Si nous corrigeons ta date de naissance, nous enregistrons la nouvelle date sur ton compte. Le journal de notre équipe garde l’ancienne et la nouvelle date pendant 3 ans.

Base légale : notre obligation légale de protéger les mineurs (RGPD, art. 6, par. 1, point c) ; règlement sur les services numériques, art. 28) et le contrat avec toi (RGPD, art. 6, par. 1, point b)).

Membres inscrits avant le 12 décembre 2026. À ta prochaine connexion, nous te demandons ta date de naissance complète. Nous te demandons aussi de confirmer ton adresse e-mail si ce n’est pas encore fait. Nous gardons l’année et le mois à côté de la date complète, parce que certaines de nos règles d’âge ne lisent que ces deux-là.

Consentement d’un parent ou responsable légal en dessous de l’âge du consentement numérique de ton pays. Le demander, l’enregistrer et vérifier la demande d’un parent en la comparant à cet enregistrement. Base légale : la loi exige que nous l’obtenions et que nous puissions montrer que nous l’avons obtenu.

Suggérer des auteurs à d’autres membres. Nous montrons ton nom d’utilisateur ou ton nom de plume, ton avatar et tes histoires publiées dans des listes comme Nouveaux auteurs qui montent et Auteurs à suivre. Nous le faisons seulement tant que « Me suggérer aux autres, avec mes histoires » est activé dans Paramètres › Confidentialité. Au départ, ce choix est activé pour les adultes et désactivé pour toute personne de moins de 18 ans.

Si tu n’as pas l’âge du consentement numérique de ton pays, ton parent ou responsable légal doit aussi dire oui. Cet accord est séparé du consentement pour le compte, et il peut être retiré à tout moment.

Base légale : pour les adultes, notre intérêt légitime à aider le public à trouver des auteurs. Tu peux désactiver ce choix à tout moment. Pour les membres de moins de 18 ans, ton consentement, parce que tu l’actives toi-même. En dessous de l’âge du consentement numérique de ton pays, le consentement de ton parent ou responsable légal aussi.

Protéger les gens. Nous lisons les signalements, modérons, avertissons, suspendons, envoyons des exposés des motifs et traitons les réclamations. Nous vérifions aussi les images quand elles sont téléversées, tant que cette vérification est activée. Base légale : nos obligations légales selon le droit de l’UE sur les plateformes. C’est aussi notre intérêt légitime à ce que {{productName}} reste sûr, surtout pour les jeunes.

Protéger une personne en danger. Si la vie ou la sécurité de quelqu’un est en danger, nous pouvons transmettre ce qui est nécessaire à la police ou aux services d’urgence. Base légale : notre obligation légale de signaler les menaces pour la vie ou la sécurité, et la protection des intérêts vitaux d’une personne.

Des adresses IP pour la police. Si notre équipe confirme une image soupçonnée d’être une image sexuelle d’un enfant, nous gardons les adresses IP que nous avons pour ce compte, afin que la police puisse trouver qui les a utilisées. Base légale : notre intérêt légitime à protéger les enfants.

Comptes fermés par une exclusion. Nous masquons le compte et tout ce qu’il contient à tout le monde, sauf à notre équipe. Nous le gardons comme preuve pendant 12 mois, pour pouvoir répondre à une réclamation. Nous gardons aussi une forme rendue illisible de l’adresse e-mail, pour qu’elle ne puisse pas servir à une nouvelle inscription tant que l’exclusion dure.

Quand nous fermons ton compte, nous t’envoyons par e-mail un lien vers une copie de tes données, avec tes histoires dedans. Tu n’as pas à la demander. De ce que tu as créé, nous laissons de côté seulement ce qu’il est illégal de partager. Nous te disons ce que nous avons laissé de côté et pourquoi. La copie ne contient pas non plus les informations sur d’autres personnes, nos notes internes ni certaines données de sécurité et de protection. Elles sont absentes de tout téléchargement de données. Si la loi ou une affaire de police nous oblige à attendre, nous envoyons la copie plus tard. Si tu n’as jamais confirmé ton adresse e-mail, écris-nous depuis cette adresse et nous t’envoyons le lien. Le lien marche pendant 7 jours au plus. S’il ne marche plus, demande-nous-en un nouveau. Base légale pour la copie : notre contrat avec toi, les Conditions d’utilisation.

Nous supprimons tes histoires, tes commentaires, tes messages de forum, tes messages privés et ton profil 12 mois après le début de l’exclusion. Nous t’écrivons par e-mail 30 jours avant. La section 5 donne deux cas où nous les supprimons après 30 jours. Si tu nous demandes de les supprimer plus tôt, nous t’envoyons d’abord la copie et nous les supprimons dans le mois qui suit ta demande. Une fois supprimés, nous ne pouvons pas les récupérer, même si ta réclamation aboutit. Nous gardons plus longtemps l’exclusion, le dossier qui la concerne et l’adresse e-mail rendue illisible. Nous gardons aussi les enregistrements que la section 5 indique avec leur propre durée. Si la loi nous oblige à garder quelque chose plus longtemps, nous gardons seulement cela.

Si nous levons l’exclusion, nous supprimons l’adresse rendue illisible et tu peux supprimer le compte. Tu peux t’opposer à ce que nous gardons. Une personne examine alors tes raisons et te répond. Base légale pour ce que nous gardons : notre intérêt légitime à empêcher le retour des personnes exclues et à montrer pourquoi nous avons fermé le compte.

Injonctions des autorités. Exécuter les injonctions de retrait et les autres injonctions, et conserver le contenu retiré comme la loi l’exige. Base légale : obligation légale.

Sécurité et lutte contre le spam. Les adresses IP rendues illisibles, l’adresse IP de chaque connexion, les limites de connexion et les limites contre le spam. Base légale : notre intérêt légitime à ce que les comptes et {{productName}} restent sûrs.

Garder l’appli en état de marche. L’enregistrement des demandes de l’appli (voir plus haut), pour trouver et réparer les pannes et pour retrouver la cause d’un problème dont tu nous parles. Base légale : notre intérêt légitime à avoir une appli qui marche.

Ton pays. Nous ne te le demandons pas. Nous le lisons à partir de ta connexion quand tu crées ton compte, et nous ne lisons jamais ta position exacte. Il fixe les âges qui s’appliquent à toi : l’âge pour s’inscrire, et l’âge en dessous duquel un parent ou responsable légal doit donner son accord. Il nous sert aussi à masquer les histoires qui ne sont pas disponibles là où tu es. Et nous comptons les lectures, les J’aime, les commentaires et les membres par pays, en totaux.

Base légale : notre obligation légale d’appliquer les règles d’âge là où tu habites. Pour les autres utilisations, c’est notre intérêt légitime à respecter le droit d’auteur et à montrer ce qui est populaire dans chaque pays.

Ta province ou ton État, au Canada et aux États-Unis seulement. Certaines provinces et certains États ont leurs propres règles d’âge (voir « Les âges par pays »). Quand tu y crées ton compte, nous lisons ta province ou ton État à partir de ta connexion, pour que les bons âges s’appliquent. Nous ne lisons jamais ta position exacte. Nous le gardons seulement si cet endroit a ses propres règles d’âge, et il ne nous sert à rien d’autre.

Parfois, nous ne pouvons pas savoir dans quelle province ou quel État tu te trouves. Les âges les plus stricts de ce pays s’appliquent alors :

- au Canada, un parent ou responsable légal doit donner son accord si tu as moins de 14 ans ;
- aux États-Unis, tu ne peux pas t’inscrire si tu as moins de 14 ans. Un parent ou responsable légal doit donner son accord si tu as moins de 18 ans.

Si nous nous sommes trompés, écris-nous et nous le corrigerons. Base légale : notre intérêt légitime à respecter les lois sur l’âge de l’endroit où tu habites et à protéger les mineurs.

Te répondre. Nous répondons aux demandes d’assistance et aux demandes sur les données. Base légale pour l’assistance : le contrat entre nous (RGPD, art. 6, par. 1, point b)). Base légale pour les demandes sur les données : notre obligation légale de répondre aux demandes sur tes données.

Badges Enseignement et diplômes. Vérifier que tu enseignes, et imprimer des diplômes avec ton nom de plume ou ton nom d’utilisateur. Base légale : ton consentement pour le badge Enseignement ; le contrat avec toi pour les diplômes (RGPD, art. 6, par. 1, point b)).

Garder les messages de forum après la suppression d’un compte. Pour que les conversations gardent leur sens, les messages restent sous « Compte supprimé ». Base légale : notre intérêt légitime à ce que les discussions restent lisibles. Tu peux nous demander d’en retirer les informations personnelles.

Garder des traces en cas de litige. Garder les signalements et les décisions pendant une durée limitée après leur clôture. Base légale : notre intérêt légitime à pouvoir montrer ce qui s’est passé si une décision est contestée.

Compter ce qui marche. Nous comptons ces choses en totaux, sans cookies et sans pister personne :

- les œuvres, les chapitres et les commentaires publiés ;
- les lectures et les chapitres terminés ;
- les inscriptions, les membres actifs et les personnes qui reviennent lire ;
- les personnes qui ajoutent des mots à leurs chapitres, et combien de mots elles ajoutent ensemble ;
- les minutes passées dans l’appli et à lire.

Pour compter les membres actifs, nous gardons une date par membre : le dernier jour où tu as utilisé l’appli. Chaque nouveau jour remplace le précédent, donc cette date ne devient jamais une liste de jours ou de pages. Nous supprimons la date 35 jours après ta dernière visite.

Pour compter les personnes qui écrivent et les mots, nous utilisons les jours d’écriture de tous les membres. Nous gardons seulement les totaux, et les totaux ne montrent jamais qui a écrit. Nous pouvons montrer les totaux d’un mois sur nos pages, mais seulement si au moins cinq membres ont écrit ce mois-là.

Nous comptons aussi combien de membres a chaque pays. Nous pouvons montrer ce total sur nos pages, seulement pour les pays qui ont au moins cinq membres. Le total comprend des membres de tous les âges et ne montre jamais le nom ni l’âge de personne.

Base légale : notre intérêt légitime à savoir comment va {{productName}} et à le montrer.

Supprimer les comptes que personne n’utilise. Pour cela, nous gardons une deuxième date, séparée de la précédente : le jour de ta dernière connexion ou de ta dernière utilisation de l’appli. Chaque nouveau jour remplace le précédent. Nous gardons cette date aussi longtemps que tu as un compte. Tant que personne n’utilise un compte, voici ce qui se passe :

- nous envoyons un rappel par e-mail une fois par an, et tous les 3 mois pendant la cinquième année ;
- après 5 ans, nous t’écrivons que le compte ferme dans 30 jours ;
- le jour de la fermeture, nous envoyons par e-mail un lien pour télécharger une copie de tes données. Le lien marche pendant 14 jours à partir de ce jour-là, et il faut te connecter pour l’utiliser ;
- ensuite, nous supprimons le compte et tout ce qu’il contient, de la même façon que quand tu le supprimes toi-même.

Pour garder le compte, connecte-toi et utilise le site à n’importe quel moment avant cela. Télécharger la copie ne suffit pas à le garder. Base légale : nous gardons les données personnelles seulement tant qu’elles sont nécessaires (RGPD, art. 5, par. 1, point e)).

L’archive des histoires. Quand nous supprimons un compte inutilisé, nous gardons ses histoires, ses chapitres et son Story Atlas (pas les images) dans une archive privée pendant 5 ans de plus. Nous le faisons pour que la personne qui les a écrits puisse les récupérer. Personne ne lit l’archive, pas même notre équipe. Rien n’est archivé quand tu supprimes toi-même ton compte.

Avec les histoires, nous gardons ce qui nous permet de reconnaître la personne qui les a écrites : l’année de naissance, le nom de plume et le nom d’utilisateur. Nous gardons aussi une forme rendue illisible de l’adresse e-mail (un hash), jamais l’adresse elle-même.

Pour récupérer les histoires, ouvre un nouveau compte avec la même adresse e-mail et confirme-la. Donne ensuite l’année de naissance, plus le nom de plume, le nom d’utilisateur ou le titre d’une histoire. Trois essais faux bloquent le formulaire pendant un jour.

Nous supprimons l’archive après 5 ans. Nous la supprimons plus tôt si les histoires sont récupérées, si tu nous le demandes ou si {{productName}} ferme. Base légale pour l’archive : notre intérêt légitime, et celui de la personne qui a écrit, à ne pas perdre son œuvre (RGPD, art. 6, par. 1, point f)). Tu peux t’y opposer à tout moment.

Suggestions tirées de tes lectures. Quand tu termines une histoire, elle peut compter pour « Histoires similaires ». Cette liste montre des histoires qu’au moins 5 mêmes personnes ont terminées. Elle utilise des totaux sans noms. La page Lire montre aussi « Parce que tu as lu », à partir des histoires que tu as terminées. C’est activé pour les adultes et désactivé pour toute personne de moins de 18 ans. Tu peux le désactiver ou l’activer dans Paramètres › Confidentialité. Base légale : notre intérêt légitime. Pour les membres de moins de 18 ans, l’activer est leur propre choix.

Ton fuseau horaire et tes jours de lecture. Ton fuseau horaire nous sert pour les heures calmes, les rappels, les heures dans tes e-mails et ton graphique de lecture. Il ne nous sert à rien d’autre. Si nous ne le connaissons pas, nous utilisons le fuseau horaire principal de ton pays. Si tu nous demandes de compter tes jours de lecture, avec ou sans série de jours, nous gardons aussi les minutes que tu lis chaque jour, ton objectif quotidien et l’heure de ton rappel. Aucun autre membre ne peut les voir. Base légale : le contrat avec toi. Pour les heures calmes qui protègent les membres de moins de 18 ans, c’est notre intérêt légitime à les laisser se reposer la nuit.

Tes jours d’écriture. Nous te montrons les jours où tu as écrit et où tu en es dans ton mois d’écriture. Base légale : le contrat avec toi.

En train d’écrire. Ton avatar peut apparaître dans la rangée des personnes en train d’écrire sur la page d’accueil si :

- tu as 18 ans ou plus ;
- ton profil est ouvert à tout le monde ;
- tu as enregistré ou publié un chapitre dans les 7 derniers jours.

Chaque visage mène à un profil. La rangée ne montre jamais ce que quelqu’un écrit, et le nombre à côté est un total. Quand personne n’a écrit, la rangée ne s’affiche pas. Les personnes que tu as bloquées ne t’y voient jamais. Nous n’y montrons jamais une personne de moins de 18 ans.

C’est activé pour les adultes. Tu peux le désactiver à tout moment dans Paramètres › Confidentialité (« Me montrer dans En train d’écrire »). Nous n’enregistrons rien de nouveau pour cela, à part ce choix. Base légale : notre intérêt légitime à montrer que de vraies personnes écrivent ici. Tu peux t’y opposer en le désactivant.

Clés d’accès. Une clé d’accès te permet de te connecter avec ton empreinte digitale, ton visage ou le verrouillage de ton écran à la place d’un mot de passe. Si tu en ajoutes une, nous gardons seulement sa clé publique et un nom pour elle. La clé publique est un code qui nous permet de vérifier que c’est bien toi, et elle ne peut pas servir à se connecter. Le nom te permet de distinguer tes clés d’accès. Ton empreinte digitale, ton visage ou le verrouillage de ton écran ne quittent jamais ton appareil.

Liens et codes de connexion. Si tu te connectes avec un lien ou un code, nous l’envoyons par e-mail à l’adresse de ton compte, avec Brevo. Il marche une seule fois et expire au bout d’une heure.

Quand nous nous appuyons sur l’intérêt légitime, tu peux t’y opposer, comme l’explique « Tes droits ».

Retirer ton consentement. Nous nous appuyons sur ton consentement seulement pour des options en plus. Tu peux le retirer à tout moment en écrivant à {{privacyEmail}} ou par Nous contacter. Ce que nous avons fait avant que tu le retires reste légal. Pour que nous n’utilisions plus tes données pour faire marcher ton compte, supprime ton compte.

En dessous de l’âge du consentement numérique de ton pays. L’endroit où tu habites fixe l’âge à partir duquel tu peux accepter toi-même l’utilisation de tes données. C’est 16 ans en Roumanie. « Les âges par pays » donne les autres pays. En dessous de cet âge, un parent ou responsable légal doit aussi donner son accord. Nous lui envoyons un lien par e-mail. Tant qu’il n’y a pas d’accord, tu peux seulement lire. Un parent ou responsable légal peut retirer son consentement à tout moment. Tu peux alors seulement lire, et nous vous disons à tous les deux ce qui se passe ensuite.

Protections pour les moins de 18 ans. Si tu as moins de 18 ans, tes paramètres commencent par les choix les plus privés. Un adulte ne peut jamais envoyer de message à une personne de moins de 16 ans. Si tu as 16 ou 17 ans, les messages d’adultes sont désactivés sauf si tu les actives, et personne d’autre ne peut le faire. Rien sur {{productName}} ne dit à un adulte quel âge tu as. Tu ne reçois aucun e-mail publicitaire, et des heures calmes s’appliquent aux notifications.

Décisions automatiques. Nous ne laissons jamais un ordinateur prendre seul à ton sujet une décision qui a des effets juridiques ou d’une gravité similaire. Certaines choses sont en partie automatiques, et une personne est toujours disponible :

- La vérification de l’âge. L’estimation par selfie de Didit décide dans quel groupe d’âge tu es. Si le résultat est faux, tu peux demander à une personne de notre équipe de vérifier ton âge. Elle peut te demander un justificatif d’âge.

Ce que nous ne faisons jamais. Nous ne vendons pas tes données. Nous ne nous en servons pas pour choisir des publicités, pour personne. Seul « Parce que tu as lu » te fait des suggestions à partir des histoires que tu as terminées. « Histoires similaires » utilise seulement des totaux sans noms. Un seul réglage empêche les deux d’utiliser les histoires que tu termines (voir « Suggestions tirées de tes lectures »).

## 4. Qui d’autre les voit

**En bref**

- Didit, pour la vérification de l’âge.
- Les entreprises qui hébergent {{productName}} et envoient nos e-mails, chacune avec un contrat avec nous. La plupart sont dans l’UE.
- Nous n’utilisons pas tes données pour choisir des publicités.

**Texte complet**

Les autres personnes sur {{productName}}. Le public que tes paramètres et tes classifications permettent voit ce que tu publies, sous ton nom de plume ou ton nom d’utilisateur. Les personnes à qui tu écris voient tes messages. Les membres d’un espace ou d’une classe voient ce que tu publies dans cet espace, et la personne qui enseigne voit ce que tu partages avec la classe. Si tu es adulte et que tu ne l’as pas désactivé, les visiteurs peuvent voir que tu es en train d’écrire (section 3). Ils ne voient jamais ce que tu écris.

Quand tu écris, tu vois ton public seulement en totaux. En dessous de cinq personnes, tu vois « moins de 5 ». Personne d’autre ne voit ton adresse e-mail, ton âge, ta date de naissance ni le résultat de ta vérification de l’âge.

Moteurs de recherche et outils d’IA. Les moteurs de recherche et les outils d’IA, comme la recherche par IA, peuvent ouvrir deux choses, pour qu’on puisse les trouver :

- les pages de présentation des histoires publiées (titre, nom de plume, résumé et tags) ;
- les profils des membres de 18 ans et plus.

Ces entreprises conservent et utilisent ce qu’elles lisent selon leurs propres règles. Elles ne peuvent pas ouvrir le texte de tes chapitres, les profils des membres de moins de 18 ans, tes messages ni tes listes de lecture. Nous ne donnons jamais tes textes à qui que ce soit pour entraîner une IA. Base légale : notre intérêt légitime à aider le public à trouver des histoires et des auteurs (RGPD, art. 6, par. 1, point f)).

Notre équipe. Seules les personnes de notre équipe qui ont besoin de tes données pour leur travail peuvent les voir. Nous l’enregistrons quand elles ouvrent quelque chose de sensible, comme ton adresse e-mail complète, un message signalé, une image en attente ou ton justificatif d’âge. Elles lisent des messages privés seulement quand ces messages font partie d’un signalement ou que la loi l’exige. Quand une personne vérifie ton âge, elle voit ta date de naissance et tout justificatif d’âge que tu envoies. Personne d’autre dans notre équipe ne les voit.

Les entreprises qui travaillent pour nous. Ces entreprises traitent des données selon nos instructions, avec un contrat qui les protège (un accord sur le traitement des données). Seul Didit utilise aussi certaines données pour son propre but, et son paragraphe ci-dessous dit lequel :

- Didit (vérification de l’âge). Notre contrat est avec Didit Identity, Inc., une société aux États-Unis. La vérification elle-même se fait dans l’UE (Irlande) et y est conservée. Didit traite le selfie pour vérifier ton âge et garde seulement ce que notre contrat avec cette société permet. Didit utilise aussi certaines données des vérifications pour empêcher la fraude, sous une forme qui cache qui tu es. Pour cette utilisation, c’est Didit qui est responsable, pas nous.
- Supabase (notre base de données, la connexion et le stockage des fichiers), dans l’UE (Irlande).
- Cloudflare (hébergement du site, avec Cloudflare Pages), une société américaine couverte par le cadre de protection des données UE-États-Unis.
- Brevo (envoi de nos e-mails), dans l’UE.
- Google Workspace (notre boîte de réception). Google reçoit les e-mails que tu nous envoies. Il est couvert par le cadre de protection des données UE-États-Unis.

- Cloudflare Workers AI (recherche intelligente). Quand tu fais une recherche, Cloudflare transforme tes mots en nombres. Il fait la même chose avec les titres, les résumés et les tags publics des histoires. Cela nous permet de trouver des histoires qui veulent dire la même chose, même quand les mots sont différents ou mal écrits. Cloudflare le fait seulement pour nous, ne garde rien et n’entraîne jamais d’IA avec. Pour la recherche, nous n’envoyons jamais le texte des chapitres, les messages privés ni quoi que ce soit sur toi. Cloudflare est couvert par le cadre de protection des données UE-États-Unis.
- Cloudflare Workers AI (traduction des signalements). Quand notre équipe de modération ne sait pas lire la langue d’un signalement, elle peut faire traduire le texte par une machine. Cloudflare reçoit le texte signalé, les notes des personnes qui l’ont signalé et la réclamation, s’il y en a une. Si un message privé est signalé, Cloudflare reçoit aussi jusqu’à cinq messages qui le précèdent. Nous n’ajoutons pas de noms d’utilisateur, mais le texte peut contenir des noms que des personnes ont écrits. Cloudflare le fait seulement pour nous et n’entraîne jamais d’IA avec. Cloudflare ne garde pas le texte, sauf si la loi ou ses propres conditions l’exigent. C’est toujours une personne qui prend la décision. Cloudflare est couvert par le cadre de protection des données UE-États-Unis.

Les services que tu choisis d’utiliser. Quand tu te connectes avec Google, Microsoft ou Discord, cette société reçoit des données selon ses propres règles de confidentialité. Rien ne se charge depuis ces services avant que tu appuies sur leur bouton.

Écoles. Si tu fais partie d’un espace de classe, l’école reçoit les informations que la personne qui enseigne traite pour la classe, comme les notes et les retours.

Ton parent ou responsable légal. Si tu n’as pas l’âge du consentement numérique de ton pays, cette personne reçoit la demande de consentement et peut demander tes données en ton nom.

Autorités. Nous transmettons des données aux autorités seulement quand la loi l’exige, ou quand la vie ou la sécurité de quelqu’un est en danger. Ce peut être la police, le parquet, les tribunaux, la PTS (appelée Digitaliseringsmyndigheten à partir du 1er janvier 2027), IMY ou d’autres.

Conseillers. Nos avocats et nos comptables, quand ils en ont besoin pour nous conseiller, avec une obligation de confidentialité.

Données en dehors de l’UE. La plupart de tes données restent dans l’UE. Cloudflare est couvert par le cadre de protection des données UE-États-Unis, un ensemble de règles de protection des données auquel des sociétés américaines adhèrent. Nous envoyons des données en dehors de l’UE dans deux cas seulement :

- la Commission européenne a décidé que le pays protège correctement les données ;
- la société a signé les clauses contractuelles types de la Commission, qui sont des règles fixes pour protéger les données.

Tu peux nous demander une copie de ces garanties à {{privacyEmail}}.

Vérifications de l’âge en dehors de l’UE. Didit est une société aux États-Unis, mais elle fait la vérification de l’âge dans l’UE (Irlande). Quelques fournisseurs de Didit, par exemple pour les e-mails et les rapports d’erreur, sont aux États-Unis. Quand ils traitent des données personnelles, Didit utilise le cadre de protection des données UE-États-Unis ou les clauses contractuelles types de la Commission.

Publicité. Nous n’utilisons pas tes données pour choisir des publicités, pour personne.

## 5. Combien de temps nous les gardons

**En bref**

- Chaque type de données a sa propre durée, indiquée plus bas. Les signalements sont gardés pendant 3 ans après leur clôture.
- Quand tu supprimes ton compte, nous supprimons tes données et tes histoires, sauf ce que la loi nous oblige à garder. Tes messages de forum restent, sous « Compte supprimé ».
- Si personne n’utilise un compte pendant 5 ans, nous t’écrivons par e-mail et le fermons 30 jours plus tard. Nous le supprimons de la même façon 14 jours après. Ses histoires restent dans une archive privée pendant 5 ans de plus.

**Texte complet**

Nous gardons les données seulement tant que nous en avons besoin. Ensuite, nos systèmes les suppriment automatiquement.

Ton compte

- Données du compte et du profil : aussi longtemps que tu as un compte. Quand tu supprimes ton compte, nous le désactivons tout de suite et le supprimons définitivement après 14 jours, sauf si tu changes d’avis.
- Le contenu et le profil d’un compte fermé par une exclusion : 12 mois après le début de l’exclusion (30 jours dans les deux cas ci-dessous), ou dans le mois si tu nous demandes de les supprimer. Tant qu’une réclamation, une affaire ou l’injonction d’une autorité est en cours, nous attendons pour les éléments concernés. Si l’exclusion a commencé avant cette version de la politique, les 12 mois commencent le jour où cette version est mise en ligne.
- L’exclusion, le dossier qui la concerne et l’adresse e-mail rendue illisible : 3 ans après le début de l’exclusion, ou après notre décision sur ta réclamation si elle est plus récente. Si nous avons confirmé une image sexuelle d’un enfant, 5 ans. Si nous avons fermé le compte seulement parce que tu n’as pas envoyé de justificatif d’âge, 12 mois. Ensuite, nous les supprimons.
- L’enregistrement du fait que tu as accepté les Conditions d’utilisation et cette politique, avec la version et la date : nous le gardons après la suppression de ton compte, comme preuve. Nous le supprimons quand plus personne ne peut engager d’action en justice à ce sujet.
- Ton identifiant d’utilisateur n’est jamais donné à quelqu’un d’autre, même après la suppression de ton compte.
- Les inscriptions qui ne vont jamais au bout : si tu ne confirmes pas ton e-mail, nous te le rappelons après 7 jours. Après 30 jours, nous supprimons le compte et tout ce qu’il contient.
- Dans un pays où la loi demande la vérification de l’âge, nous supprimons le compte et tout ce qu’il contient si aucune vérification n’est réussie dans les 14 jours et que tu n’as pas envoyé de justificatif d’âge. Si tu as écrit quelque chose sur {{productName}}, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Dans les autres pays, si nous demandons un justificatif d’âge parce que nous pensons que ta date de naissance est fausse et que tu ne l’envoies pas dans les 14 jours, nous fermons le compte. Nous le supprimons, avec l’exclusion et l’adresse e-mail rendue illisible, après 12 mois. Nous supprimons aussi le compte et tout ce qu’il contient si un parent ou responsable légal ne donne pas son accord dans les 14 jours. Ici aussi, si tu as écrit quelque chose, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Si un parent ou responsable légal dit non, nous le supprimons tout de suite.
- Pour un compte que nous avons fermé, nous supprimons le contenu et le profil après 30 jours dans deux cas. Soit nous avons de bonnes raisons de penser que tu n’as pas l’âge de t’inscrire dans ton pays, soit un parent ou responsable légal doit donner son accord et ne l’a pas fait. Nous t’envoyons d’abord la copie. Cela ne concerne pas les nouveaux comptes qui attendent la réponse d’un parent ou responsable légal : pour eux, ce sont les 14 jours ci-dessus qui s’appliquent.
- Les 14 jours de la vérification de l’âge commencent à ton inscription. Ils recommencent si tu déménages dans un pays où la loi demande la vérification, ou quand nous te demandons un justificatif d’âge. Si un parent ou responsable légal envoie le justificatif, nous attendons que son lien expire.
- Si tu n’as pas l’âge de t’inscrire dans ton pays, nous ne gardons rien de ce que tu as écrit dans le formulaire.

Vérification de l’âge

- Ton résultat, sa méthode et sa date : aussi longtemps que tu as un compte.
- Le lien temporaire entre ton compte et ta session Didit : supprimé dès que le résultat arrive.
- Chez Didit : nous supprimons la vérification, avec sa photo, dès que nous avons le résultat. Didit supprime ce qui reste après 30 jours au plus tard.

Consentement d’un parent ou responsable légal

- L’enregistrement du consentement : aussi longtemps que le compte existe. Il dit qui a donné son accord, quand, à quelle adresse e-mail la demande est partie et quelle version de cette politique a été montrée.

Ce que tu crées

- Histoires, chapitres, commentaires et images : jusqu’à ce que tu les supprimes, ou jusqu’à la suppression de ton compte. Les éléments supprimés sont retirés de nos systèmes dans les 30 jours.
- Messages de forum : ils restent après la suppression de ton compte, sous « Compte supprimé », jusqu’à ce que la modération ou l’espace les retire.
- Points dans une classe, et la note des chapitres que tu y as ouverts : supprimés 30 jours après l’archivage de la classe, ou quand tu quittes la classe.
- Messages privés : supprimés quand les deux personnes ont supprimé la conversation.
- Copies dans les sauvegardes : écrasées dans les 30 jours.

Sécurité des personnes

- Signalements, avec le nom et l’e-mail de la personne qui a signalé : 3 ans après la clôture du signalement, puis supprimés.
- Décisions de modération, exposés des motifs et réclamations : 3 ans après la clôture du dossier, puis supprimés.
- Messages privés signalés, avec jusqu’à 20 messages avant chacun : 3 ans après notre décision, puis supprimés.
- Contenu retiré après une injonction de retrait de contenu terroriste : gardé pendant 6 mois, comme la loi l’exige, sauf si une autorité demande plus longtemps.
- Contenu concerné par une affaire en justice en cours : gardé jusqu’à la fin de l’affaire.
- Preuves gardées pour la police dans une affaire de protection de l’enfance : aussi longtemps que la police ou un tribunal en a besoin pour l’affaire. Nous les supprimons ensuite.
- Notes que notre équipe laisse sur ton compte : 3 ans à partir de la date de chaque note. Nous gardons le journal de ce que notre équipe a fait pendant la même durée.
- Une image soupçonnée d’être une image sexuelle d’un enfant : nous supprimons l’image elle-même immédiatement et ne la gardons jamais. Nous gardons les preuves pendant 5 ans. Les preuves sont le dossier, le compte, et les dates où l’image a été téléversée et trouvée. Elles comprennent aussi l’empreinte du fichier (un hash SHA-256, un code calculé à partir du fichier) et une courte description écrite par la modération pour la police. Nous les gardons plus longtemps seulement si la police les demande dans ce délai. Les adresses IP ont leur propre durée, sous « Sécurité technique » plus bas. Si nous découvrons plus tard que l’image ne montrait pas cela, nous supprimons les preuves immédiatement, avec les adresses IP. Nous les gardons seulement si la police les a demandées. Si nous avons déjà prévenu la police, nous lui disons aussi que notre décision était erronée.

Sécurité technique

- L’enregistrement des demandes de l’appli : 30 jours.
- L’adresse IP complète que Supabase garde pour une connexion : jusqu’à ce que tu te déconnectes sur cet appareil. Une image soupçonnée d’être une image sexuelle d’un enfant est l’exception (voir ci-dessous).
- Adresses IP rendues illisibles : supprimées après 30 jours. Une image soupçonnée d’être une image sexuelle d’un enfant est l’exception (voir ci-dessous).
- Adresses IP gardées pour la police, quand notre équipe confirme une image soupçonnée d’être une image sexuelle d’un enfant : nous gardons ces adresses IP, complètes et rendues illisibles, pendant 12 mois. Nous les gardons plus longtemps seulement si la police les demande dans ce délai. Seules les personnes de notre équipe qui s’occupent de la protection des enfants peuvent les voir.
- La liste des appareils où ta session est ouverte : un appareil y reste jusqu’à ce que tu t’y déconnectes ou que tu te déconnectes partout. La liste disparaît quand tu supprimes ton compte.

Demandes et assistance

- Tes fichiers de données à télécharger : supprimés 7 jours après qu’ils sont prêts.
- Enregistrements des demandes sur les données : 3 ans après la clôture de la demande. Ils disent ce qui a été demandé, quand, comment nous avons vérifié qui demandait, et ce que nous avons envoyé. Ils ne contiennent pas les fichiers.
- Demandes d’assistance : 2 ans après la clôture de la demande.

Options en plus

- Preuve pour le badge Enseignement : supprimée dès que nous l’avons vérifiée. Nous gardons seulement la façon dont tu l’as demandé, notre décision, la date et la personne qui a décidé.
- Justificatif d’âge : supprimé dès que nous avons décidé, dans les 30 jours au plus tard. Nous gardons seulement le résultat, la date et la personne qui a décidé. Si un parent ou responsable légal a aidé, nous supprimons son adresse e-mail et le lien dans les 30 jours après l’utilisation ou l’expiration du lien.
- Ton fuseau horaire : seulement le dernier, jusqu’à la suppression de ton compte.
- Tes jours de lecture : les minutes de chaque jour sont supprimées après 14 jours. Si tu désactives le compte des jours, nous supprimons tout de suite les minutes, l’objectif et l’heure du rappel.
- Tes jours d’écriture : 400 jours. Si ton compte est supprimé avant, nous les supprimons avec lui.
- Diplômes : supprimés quand ton compte est supprimé. Le code du diplôme affiche alors « n’est plus disponible ».

Ce que la loi nous oblige à garder

- Factures et documents comptables, si des sponsors ou des écoles nous paient : 7 ans après la fin de l’année à laquelle ils se rapportent. La loi suédoise sur la comptabilité l’exige.

## 6. Tes droits

**En bref**

- Vois tes données et télécharges-en une copie complète depuis les Paramètres. Tu peux l’ouvrir dans d’autres applis. Tu reçois aussi tes histoires en fichiers Word.
- Corrige-les, supprime-les ou oppose-toi à la façon dont nous les utilisons.
- Introduis une réclamation auprès d’IMY, l’autorité suédoise de protection des données, ou auprès de celle du pays où tu habites.

**Texte complet**

Tu as ces droits sur tes données. Les exercer est gratuit.

- Voir tes données et en avoir une copie. Dans les Paramètres, tu peux télécharger tout ce que tu as mis sur {{productName}}, plus les données de ton compte et ton identifiant d’utilisateur. D’autres applis peuvent lire le fichier. Tu peux aussi télécharger tes histoires en fichiers Word, une par une ou toutes à la fois.
- Emporter tes données ailleurs. Le même téléchargement te donne tes données sous une forme que tu peux transférer vers un autre service.
- Les corriger. Tu peux changer la plupart des choses toi-même dans les Paramètres. Pour tout le reste, demande-nous.
- Les supprimer. Tu peux supprimer ton compte et ses données depuis les Paramètres, sur n’importe quel appareil ou sur le site. Tu peux aussi supprimer une histoire, un commentaire ou un message à tout moment.
- Limiter la façon dont nous les utilisons, par exemple pendant que nous examinons une réclamation que tu as faite.
- T’opposer à la façon dont nous les utilisons, quand nous nous appuyons sur notre intérêt légitime. Nous arrêterons, sauf si nous avons des raisons impérieuses que la loi accepte.
- Retirer ton consentement à tout moment. Voir « Pourquoi nous les utilisons ».
- Demander qu’une personne réexamine toute décision prise avec un outil automatique.

Comment demander. Utilise les Paramètres, Nous contacter ou {{privacyEmail}}. Nous répondons dans un délai d’un mois. Si une demande est compliquée, il peut nous falloir jusqu’à deux mois de plus. Nous te le dirons au cours du premier mois.

Si tu demandes depuis l’extérieur de ton compte, nous vérifions d’abord que tu es bien la personne que tu dis être. Nous envoyons un lien à l’adresse e-mail de ton compte ou nous te demandons de te connecter. Nous n’envoyons jamais tes données à une autre adresse.

Si tu n’as pas l’âge du consentement numérique de ton pays. Tu peux télécharger tes propres données depuis ton propre compte. Un parent ou responsable légal peut aussi le demander en ton nom ; nous vérifions d’abord son identité avec l’enregistrement du consentement.

Réclamations. Si tu penses que nous avons fait une erreur, dis-le-nous d’abord si tu le peux. Tu peux toujours introduire une réclamation auprès d’Integritetsskyddsmyndigheten (IMY), l’autorité suédoise de protection des données (imy.se). Tu peux aussi introduire une réclamation auprès de l’autorité du pays où tu habites ou travailles, par exemple l’ANSPDCP en Roumanie (dataprotection.ro).

## 7. Cookies et stockage

**En bref**

- Pas de cookies de pistage.
- Nous conservons sur ton appareil seulement ce dont l’appli a besoin pour marcher, par exemple pour que ta session reste ouverte. C’est pourquoi il n’y a pas de bandeau de cookies.

**Texte complet**

Nous n’utilisons pas de cookies de pistage, et nous ne laissons personne d’autre te pister à travers {{productName}}.

Ce que nous conservons sur ton appareil. Seulement ce dont {{productName}} a besoin pour marcher, parce que tu as demandé à l’utiliser. Rien de tout cela n’est un cookie. Ta connexion et les réponses que tu donnes avant d’ouvrir certaines histoires partent vers nos serveurs avec chaque demande, pour que nous sachions quoi te montrer. Le reste demeure sur ton appareil jusqu’à ce que tu l’envoies, ou jusqu’à ce que nous l’enregistrions sur ton compte :

- auth-session : garde ta session ouverte. Jusqu’à ce que tu te déconnectes.
- interface-language : la langue que tu as choisie. Jusqu’à ce que tu la changes.
- theme-preference, theme-look-choice et theme-shown-look : le mode clair ou nuit et l’apparence que tu as choisie, pour que la page s’ouvre ainsi. Jusqu’à ce que tu les changes.
- high-contrast et less-motion : tes choix d’affichage. Jusqu’à ce que tu les changes.
- tmc-reading-settings : tes réglages de lecture, comme la taille et la police du texte. Jusqu’à ce que tu les changes.
- story-reading-language : l’édition que tu as choisie pour une histoire, dans une langue donnée. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- remembered-… (un élément pour chaque type d’endroit) : où tu en étais dans une histoire ou son Story Atlas, pour qu’elle s’y rouvre. Nous gardons au plus 200 endroits de chaque type. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- recent-searches : tes dernières recherches, montrées à toi seulement. Jusqu’à ce que tu les effaces.
- story-list-sort : la façon dont tu as trié une liste d’histoires. Supprimé quand tu fermes l’onglet.
- path-after-sign-up : la page où te ramener après ton inscription. Supprimé une fois que tu y es.
- visitor-said-adult : le fait que tu as dit avoir 18 ans ou plus avant d’ouvrir une histoire 18+ sans connexion à un compte. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- forum-thread-draft:… et writing-drafts : une discussion de forum ou un chapitre que tu n’as pas fini d’envoyer. Rien n’est perdu si la connexion se coupe. Supprimé dès que nous l’avons reçu.
- tmc-atlas-visits, atlas-storyline-view et atlas-tree-swipe-seen : les conseils du Story Atlas que tu as vus et la vue que tu as choisie. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- website-content:… : la dernière copie d’une page du site que tu as ouverte, montrée si la page ne se charge pas. Jusqu’à ce qu’une copie plus récente la remplace.
- reader-counted-chapters, forum-counted-threads et tmc-atlas-visit-counted : le fait que cette visite a déjà compté un chapitre, une discussion ou une visite du Story Atlas. Ainsi, nous ne comptons rien deux fois. Supprimé quand tu fermes l’onglet.
- closed-notices : les avis que tu as fermés en haut de la page. Supprimé quand tu fermes l’onglet.
- offer-banner-hidden : l’offre que tu as fermée en haut de la page. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- joinPrompt.visit et joinPrompt.notNow : si nous t’avons déjà proposé de t’inscrire, et le fait que tu as répondu « Pas maintenant ». Ainsi, nous ne te le demandons pas trop souvent. Le premier est supprimé quand tu fermes l’onglet. Le second reste jusqu’à ce que tu effaces le stockage de ton navigateur.
- kept-sketch : ce que tu as écrit dans le petit éditeur de la page d’accueil, pour en faire un brouillon dans ton nouveau compte. Supprimé à ton inscription. Nous ne l’utilisons plus après 30 jours.
- reading-place-before-sign-in : où tu en étais dans une histoire avant de te connecter, pour qu’elle arrive dans ta bibliothèque. Supprimé dès que tu te connectes. Nous ne l’utilisons plus après un jour.
- social-sign-up-answers : tes réponses d’inscription, y compris ta date de naissance, pendant que tu es chez Google, Microsoft ou Discord. Supprimé quand tu reviens ou que tu fermes l’onglet.
- visitor-said-mature et visitor-said-historical : le fait que tu as accepté d’ouvrir une histoire au contenu pour adultes ou un document historique sans connexion à un compte. Supprimé quand tu fermes l’onglet.
- finish-account-shown-… : le fait que nous t’avons montré la page pour terminer ton compte pendant cette visite. Supprimé quand tu fermes l’onglet.
- recipe-ticks:… et cook-view:… : les ingrédients que tu as cochés dans une recette et l’étape où tu en es. Les coches restent jusqu’à ce que tu les effaces. Nous oublions l’étape après 12 heures.
- canva-trip : l’histoire dont tu crées la couverture, pendant que tu es sur Canva. Supprimé quand tu fermes l’onglet.
- staleBuildReloadAt : quand la page s’est rechargée pour la dernière fois afin de recevoir une version plus récente de {{productName}}. Supprimé quand tu fermes l’onglet.
- staff-… : la façon dont notre équipe a organisé ses propres pages. Seule notre équipe en a.

Ce que nous ne conservons pas. Pas de cookies publicitaires, pas de cookies d’analyse et rien qui te suive sur d’autres sites. Nos comptages de visites se font sans cookies.

Comme tout ce que nous conservons est nécessaire pour que {{productName}} marche, la loi ne nous oblige pas à demander d’abord. C’est pourquoi il n’y a pas de bandeau de cookies.

Chaque nouveau script ou élément conservé est vérifié avant sa mise en ligne, pour que cette liste reste vraie.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.4')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'fr', $legal_text$Règles de la communauté$legal_text$,
  $legal_text$## En bref

- Écris librement et prends soin des autres.
- Une histoire peut montrer tout ce dont une bonne histoire a besoin. Elle ne peut pas servir à faire du mal à de vraies personnes.
- Protège tout le monde, surtout les moins de 18 ans.
- Publie ton propre travail, classe-le honnêtement et indique la fan fiction, la parodie et l’aide de l’IA.
- Signale ce qui ne va pas. Une personne lit chaque signalement.

## Pourquoi nous avons des règles

{{productName}} est un lieu pour écrire, et les histoires sombres, étranges et douloureuses y ont aussi leur place. On ne publie et on ne dit ce qu’on pense que quand on se sent en sécurité. C’est pourquoi ces règles donnent une grande liberté à tes histoires et te demandent de prendre soin des autres.

Elles s’appliquent partout : histoires, chapitres, commentaires, forums, espaces, profils, noms d’utilisateur, images et messages privés. Elles s’appliquent de la même façon à ce que tu as fait toi-même et à ce qui a été fait avec l’IA. Elles s’appliquent aussi aux comptes de notre équipe.

## 1. La fiction est libre, les personnes sont réelles

**En bref**

- Les histoires peuvent explorer la violence, la cruauté, le deuil, les abus et le crime.
- Une histoire ne peut pas sexualiser des enfants, enseigner comment faire réellement du mal ni s’en prendre à de vraies personnes.

**Texte complet**

Un personnage peut haïr, et un narrateur peut faire des choses terribles. Un poème peut parler de désespoir sans offrir de consolation. Tout cela a sa place ici si tu le classes et l’indiques honnêtement.

Les idées politiques de toutes sortes ont aussi leur place. Tu peux en discuter, les critiquer ou les montrer dans une histoire, y compris à travers des personnages qui y croient. La même règle s’applique à tous les camps. Tu ne peux pas te servir d’une histoire, d’un poème ou d’un message pour répandre la haine ou y pousser des gens.

Devant un contenu sombre, nous posons une seule question. Est-il là pour raconter une histoire, ou pour faire du mal ? Un contenu est interdit, quelle que soit sa classification, quand il :

- sexualise une personne de moins de 18 ans, de quelque façon que ce soit (section 3) ;
- donne des instructions réelles et utilisables pour causer un mal grave. Par exemple : fabriquer des armes ou des explosifs, des méthodes de suicide ou d’automutilation, ou cacher des abus ;
- fait l’éloge de groupes terroristes ou extrémistes violents ou de vrais attentats, ou recrute pour eux ;
- fait la promotion de l’extrémisme pour lui-même, de quelque camp que ce soit ;
- encourage la haine, la discrimination ou la violence contre des personnes pour ce qu’elles sont, y compris les crimes de haine ;
- attaque, menace ou sexualise une personne réelle, ou partage ses informations privées ;
- existe seulement pour choquer ou humilier, sans histoire autour.

## 2. Traite les gens avec bienveillance

**En bref**

- Parle du texte, pas de la personne qui l’a écrit.
- Pas de harcèlement, de menaces ni de haine.

**Texte complet**

Un avis honnête aide à progresser en écriture. Dis ce qui a marché et ce qui n’a pas marché, et sois précis. N’attaque pas la personne.

Interdit :

- l’intimidation, le harcèlement, les insultes ou le fait de pousser d’autres à s’en prendre à quelqu’un ;
- les menaces de toute sorte, y compris les « blagues » qui ressemblent à des menaces ;
- la haine, c’est-à-dire attaquer ou rabaisser des personnes en raison de leur couleur de peau, origine ethnique, nationalité, religion, handicap, sexe, identité de genre, orientation sexuelle, âge ou toute caractéristique semblable ;
- suivre quelqu’un partout sur {{productName}} après un blocage de sa part, ou utiliser un autre compte pour l’atteindre ;
- les noms d’utilisateur, noms de plume ou avatars haineux, sexuels ou qui se font passer pour notre équipe ou pour {{productName}}.

## 3. Protège les gens

**En bref**

- Aucun contenu sexuel impliquant une personne de moins de 18 ans, réelle ou fictive.
- Personne n’approche un mineur à des fins sexuelles. Un adulte n’envoie jamais de message à une personne de moins de 16 ans.
- Pas d’informations privées de quelqu’un sans sa permission.

**Texte complet**

Sur {{productName}}, des jeunes lisent et écrivent, et des adultes aussi. La sécurité des jeunes passe en premier. Nous ne permettons jamais ce qui suit, et nous le signalons aux autorités là où la loi le demande :

- Un contenu sexuel impliquant une personne de moins de 18 ans, réelle ou fictive, en mots ou en images. Une histoire peut parler de violences, d’abus et de contrainte, et de ce que cela fait aux gens. Des personnages de 16 ou 17 ans peuvent vivre une histoire d’amour, avoir des sentiments et s’embrasser. L’histoire peut dire qu’il s’est passé quelque chose entre eux. Mais aucune histoire ne peut décrire un acte sexuel impliquant une personne de moins de 18 ans, même de façon légère. Aucune histoire ne peut montrer une personne de moins de 18 ans de façon érotique. Cela vaut aussi pour les histoires sur des abus : dis que c’est arrivé, mais ne décris pas l’acte. Classe une histoire Jeunes adultes ou Adultes si elle parle de violences, d’abus ou de contrainte, ou si elle dit qu’il s’est passé quelque chose de sexuel. Ajoute aussi un avertissement sur le contenu.
- La sollicitation d’enfants à des fins sexuelles (grooming) : un adulte qui essaie de créer une relation privée avec une personne de moins de 18 ans. Par exemple, l’adulte demande des images, des détails personnels ou le secret, ou lui demande de passer sur une autre appli.
- Partager ou menacer de partager des images intimes de quelqu’un.
- De vraies menaces de faire du mal à quelqu’un, ou des projets pour le faire.

Images. Tu peux téléverser toute image qui ne montre aucune personne réelle et qui ne contient jamais de nudité ni de contenu sexuel. Cela vaut aussi pour les histoires Adultes et pour les dessins.

Informations privées. Ne partage pas l’adresse, le numéro de téléphone, l’e-mail, l’école, le vrai nom ou des photos de quelqu’un sans sa permission. Si tu as moins de 18 ans, ne mets pas les tiens sur ton profil ni dans tes messages publics.

Messages. Un adulte ne peut jamais envoyer de message à une personne de moins de 16 ans. Si tu as 16 ou 17 ans, les messages d’adultes sont désactivés sauf si tu les actives. Personne sur {{productName}} ne peut voir quel âge tu as.

Espaces. Les espaces créés par des personnes de moins de 16 ans sont réservés aux moins de 16 ans. Les espaces créés par des personnes de 16 ans ou plus sont réservés aux 16 ans ou plus. Les espaces de classe sont sur invitation, avec la personne qui enseigne et les élèves ensemble.

Automutilation et suicide. Les histoires peuvent en parler avec soin et avec la bonne classification. Rien ne peut les encourager ni montrer comment faire. Si quelqu’un te dit être en danger, signale-le et nous aiderons. Si c’est urgent, appelle le numéro d’urgence de ton pays (112 dans toute l’UE).

Arnaques et biens illégaux. N’essaie pas d’obtenir de l’argent, des mots de passe ou des détails personnels. Ne vends rien d’illégal et n’en fais pas la promotion, par exemple des drogues ou des armes.

## 4. Ton propre travail, indiqué honnêtement

**En bref**

- Ne copie pas les textes des autres.
- La fan fiction, la parodie et la fiction sur des personnes réelles ont leurs propres règles.
- Classe selon le passage le plus fort. Une classification ne rend jamais permis un contenu interdit.

**Texte complet**

Publie ton propre travail. Ne copie pas les textes ou les images des autres en les présentant comme les tiens. Les courtes citations sont permises si tu nommes l’auteur et la source. Si une histoire copie une œuvre publiée, on peut la signaler comme « Copié d’une œuvre publiée ». Si nous le confirmons, nous ajoutons une note ou retirons l’histoire.

La fan fiction et la parodie ont leur place quand c’est toi qui les as écrites, qu’elles ne sont pas vendues et qu’elles ne copient pas de longs passages de l’original. Indique-les et ne fais pas croire qu’elles sont officielles.

La fiction sur de vraies personnalités publiques est permise quand il est clairement indiqué que c’est de la fiction. Elle ne peut jamais être sexuelle, partager des informations privées ni s’en prendre à des personnes privées.

IA. Dis si l’IA a aidé : « Sans IA », « IA pour chercher des idées ou faire un plan » ou « Écrite en partie par l’IA ».

Classification. Classe chaque histoire selon son passage le plus fort. En cas de doute, choisis la classification la plus haute. Si une classification est trop basse, nous pouvons la relever, et nous te disons pourquoi. Nous n’abaissons jamais la tienne.

- **Tout public.** Qui peut la lire : toute personne qui a l’âge de s’inscrire, et elle convient en classe. Peut contenir : une violence légère et du danger, quelques gros mots, de l’amour sans détail sexuel, des thèmes tristes ou effrayants.
- **Jeunes adultes.** Qui peut la lire et la publier : à partir de 16 ans. Peut contenir : un langage grossier, une violence plus forte, du sexe mentionné mais pas décrit, des drogues et de l’alcool. Elle peut aussi contenir de l’automutilation traitée avec soin, avec un avertissement sur le contenu si nécessaire.
- **Adultes.** Qui peut la lire et la publier : à partir de 18 ans. Peut contenir : du sexe explicite entre adultes, une violence crue, le genre Érotique (qui entraîne toujours la classification Adultes).
- **Jamais, quelle que soit la classification :** un contenu sexuel impliquant une personne de moins de 18 ans, des instructions réelles pour faire du mal, la haine ou le harcèlement de vraies personnes, des images de nudité ou à caractère sexuel.

## 5. Joue franc jeu

Ne simule pas la popularité et ne triche pas. Nous n’autorisons pas :

- les robots ou les comptes en plus ;
- les échanges de lectures, de J’aime ou d’abonnements ;
- l’achat ou la vente de lectures, d’abonnés ou de comptes ;
- le spam, les chaînes de messages ou les abonnements en masse ;
- la publication de la même histoire de nombreuses fois ;
- les tags qui ne correspondent pas à une histoire ;
- les histoires ou les messages faits seulement pour envoyer les gens vers un autre site.

## 6. Si tu vois quelque chose qui ne va pas

**En bref**

- Utilise Signaler. Une personne lit chaque signalement.
- Bloque qui tu veux, quand tu veux.

**Texte complet**

Chaque histoire, chapitre, commentaire, profil, espace, discussion, message et image a un bouton Signaler, dans les forums comme dans les messages privés. Pas de compte ? Utilise le formulaire de signalement public. Il accepte tous les types de signalement, y compris le droit d’auteur et la sécurité d’un enfant. Nous confirmons que nous avons reçu ton signalement et te disons ce que nous avons décidé.

Tu peux bloquer n’importe qui depuis son profil ou une conversation. Cette personne ne peut plus t’envoyer de message, te mentionner ni s’abonner à toi. Nous ne le lui disons pas.

Nous ne disons jamais à la personne que tu signales qui l’a signalée. Tu peux signaler un danger pour un enfant sans donner ton nom.

Si tu penses que quelqu’un n’a pas respecté les règles, signale-le. Ne donne pas son nom en public, ne l’humilie pas et ne pousse pas d’autres à s’en prendre à cette personne. Signale honnêtement. Signaler la même personne encore et encore sans raison est aussi contraire aux règles, et nous pouvons suspendre tes signalements pendant un certain temps.

## 7. Si tu ne respectes pas les règles

**En bref**

- Ne pas respecter les règles peut fermer un compte immédiatement, sans avertissement.
- Enfreindre la loi ou les règles de sécurité le ferme toujours.
- Pour tout le reste, nous avertissons d’habitude d’abord. Après trois sanctions, le manquement suivant ferme le compte.
- Nous te disons toujours pourquoi, et tu peux faire une réclamation.

**Texte complet**

Fermé immédiatement. Ceci ferme le compte immédiatement, sans avertissement :

- un contenu sexuel impliquant un enfant, ou approcher un enfant à des fins sexuelles ;
- le contenu terroriste ;
- les vraies menaces ;
- le partage d’images intimes ;
- une fausse date de naissance ;
- cacher où tu te trouves à l’inscription, par exemple avec un VPN ;
- contourner une vérification de l’âge, le consentement d’un parent ou responsable légal, ou une exclusion ;
- utiliser le compte ou l’identité de quelqu’un d’autre ;
- acheter ou vendre des comptes.

Si nous devons d’abord vérifier quelque chose, par exemple une traduction, nous suspendons le compte jusqu’à la fin de la vérification.

Nous pouvons prévenir la police.

Des avertissements d’abord. Pour le reste de ces règles, nous essayons d’abord de comprendre ce qui s’est passé. Nous regardons si c’est grave, si c’est déjà arrivé, le mal que cela a causé et si cela semble volontaire. Si le contenu ne pose pas de problème, nous ne faisons rien.

S’il ne respecte pas les règles, nous pouvons ajouter une mention ou une note, relever la classification ou limiter les personnes qui le voient. Nous pouvons aussi le retirer, ou retirer exactement la partie qui ne respecte pas les règles. Chaque manquement est aussi une sanction, et une sanction reste sur le compte pendant 12 mois :

1. Première sanction : un avertissement, et nous expliquons ce qu’il faut changer.
1. Deuxième sanction : un avertissement et une limitation de 7 jours, par exemple pas de commentaires ni de messages.
1. Troisième sanction : un avertissement et une suspension de 30 jours. Tu peux toujours te connecter, lire, faire une réclamation et télécharger tes données, mais tu ne peux pas publier, commenter ni envoyer de messages.
1. Après trois sanctions, le manquement suivant ferme le compte. Tu ne peux pas en ouvrir un autre tant que l’exclusion dure. La section 15 des Conditions d’utilisation dit combien de temps.

Un manquement grave peut faire sauter des étapes.

Nous te disons toujours ce que nous avons fait, pourquoi, et si un outil automatique est intervenu. Tu peux nous demander de réexaminer la décision pendant six mois. Si possible, une autre personne de la modération décide. Les sections 8 et 9 des Conditions d’utilisation donnent tous les détails.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'fr', $legal_text$Contact et mentions légales$legal_text$,
  $legal_text$## En bref

- Pour les membres et les visiteurs : {{contactEmail}} ou Nous contacter dans les Paramètres.
- Autorités : un seul point de contact, par e-mail ou par le formulaire de signalement.
- Injonctions de retrait de contenu terroriste : par le formulaire de signalement ; nous agissons dans l’heure.
- Tes données : {{privacyEmail}}.
- Tout le monde peut signaler un contenu illégal, avec ou sans compte.

## 1. Pour les membres et les visiteurs

**En bref**

- Écris à {{contactEmail}} pour une question, un problème ou une réclamation. Une personne répond dans un délai d’un mois.
- Ta session est ouverte ? Tu peux aussi utiliser Nous contacter dans les Paramètres, l’Aide ou le bas de page.
- Langues : roumain et anglais.

**Texte complet**

Toute personne qui utilise {{productName}} peut nous contacter ici.

Questions, problèmes ou réclamations : écris à {{contactEmail}}. Il ne te faut pas de compte.

Ta session est ouverte ? Utilise Nous contacter dans les Paramètres, l’Aide ou le bas de page. Nous te confirmons par e-mail que nous avons reçu le message, avec un numéro de référence. Garde ce numéro au cas où tu nous écrirais à nouveau sur le même sujet.

Une personne répond. C’est notre équipe qui lit les messages et y répond, pas seulement un système automatique. Nous répondons dans un délai d’un mois, et en général bien plus vite.

Tu veux signaler un contenu ? Utilise le bouton Signaler ou le formulaire de signalement public, car ils arrivent tout de suite à notre équipe de modération.

Langues : roumain et anglais.

## 2. Pour les autorités

**En bref**

- Point de contact pour les autorités nationales, la Commission européenne et le comité européen des services numériques : {{authoritiesEmail}}.
- Langues : roumain, anglais et suédois.

**Texte complet**

Voici notre point de contact unique pour les autorités au titre du règlement sur les services numériques (règlement (UE) 2022/2065, article 11). Il s’adresse aux autorités des pays de l’UE (États membres), à la Commission européenne et au comité européen des services numériques.

E-mail : {{authoritiesEmail}}. Vous pouvez aussi utiliser notre formulaire de signalement et choisir « Injonction de retrait d’une autorité » pour envoyer une injonction de retrait.

Vous pouvez envoyer deux types d’injonctions à la même adresse :

- les injonctions d’agir contre des contenus illicites (article 9) ;
- les injonctions de fournir des informations (article 10).

Nous accusons réception et vous disons ce que nous avons fait et quand.

Langues : roumain, anglais et suédois.

La personne qui exploite {{productName}} et notre adresse postale sont indiquées sous « Qui exploite {{productName}} » sur cette page.

## 3. Injonctions de retrait de contenu terroriste

**En bref**

- Envoyez les injonctions de retrait par notre formulaire de signalement. Choisissez « Injonction de retrait d’une autorité ».
- Nous exécutons une injonction de retrait dans l’heure qui suit sa réception.
- Langues : roumain, anglais et suédois.

**Texte complet**

Voici notre point de contact pour les injonctions de retrait au titre du règlement (UE) 2021/784, article 15. Ce règlement porte sur la lutte contre la diffusion des contenus à caractère terroriste en ligne.

Comment envoyer une injonction : utilisez notre formulaire de signalement et choisissez « Injonction de retrait d’une autorité ». Il ne faut pas de compte. Le formulaire accuse réception tout de suite, avec l’heure à laquelle nous l’avons reçue. Si le formulaire n’est pas disponible, écrivez à {{authoritiesEmail}}.

Dans l’heure. Nous retirons le contenu dans l’heure qui suit la réception d’une injonction de retrait, ou nous en bloquons l’accès dans tous les pays de l’UE. Une personne de notre équipe est d’astreinte en permanence pour le faire.

Après le retrait, nous conservons le contenu retiré et les données connexes pendant six mois, comme le règlement l’exige. Nous en informons la personne qui l’a publié, sauf si vous nous demandez de ne pas le faire.

Langues : roumain, anglais et suédois.

## 4. Tes données personnelles

**En bref**

- Tout ce qui concerne tes données : {{privacyEmail}}.

**Texte complet**

Écris à {{privacyEmail}} pour tout ce qui concerne tes données personnelles. Tu peux demander à les voir, à les télécharger, à les corriger ou à les supprimer.

Tu peux aussi faire l’essentiel toi-même dans les Paramètres, ou utiliser Nous contacter. Nous répondons dans un délai d’un mois.

Vu notre taille, nous n’avons pas à désigner de délégué à la protection des données. Les questions sur tes données vont à {{privacyEmail}}.

Tu en trouves plus dans notre Politique de confidentialité.

## 5. Signaler un contenu illégal

**En bref**

- Tout le monde peut signaler un contenu avec le formulaire de signalement public. Il ne te faut pas de compte.

**Texte complet**

Utilise le formulaire de signalement public si tu penses qu’un contenu est illégal ou contraire à nos règles. Il ne te faut pas de compte. Ta session est ouverte ? Utilise le bouton Signaler à côté du contenu.

Pour signaler un contenu illégal, le formulaire demande :

- le lien exact ;
- pourquoi tu penses qu’il est illégal ;
- ton nom et ton e-mail ;
- une déclaration selon laquelle tu signales de bonne foi, c’est-à-dire que tu crois honnêtement que le signalement est vrai.

Tu n’as pas à donner ton nom pour signaler des violences sexuelles sur un enfant.

Nous confirmons que nous avons reçu ton signalement. Une personne le lit et nous te disons ce que nous avons décidé.

Si quelqu’un est en danger en ce moment, appelle d’abord le numéro d’urgence de ton pays (112 en Roumanie et dans toute l’UE). Le formulaire de signalement montre les numéros d’urgence et d’écoute de ton pays.

Les sections 7, 8 et 9 des Conditions d’utilisation expliquent comment nous traitons les signalements.

## 6. Qui exploite {{productName}}

**En bref**

- {{operatorName}}, fondateur, en tant que personne privée.

**Texte complet**

- Exploité par : {{operatorName}}, fondateur, en tant que personne privée.
- Adresse : Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Suède.
- E-mail : {{contactEmail}}, ou Nous contacter.

Aucune société n’exploite {{productName}} aujourd’hui. Si une société le reprend plus tard, nous te le dirons avant. Son nom, son numéro d’immatriculation, son adresse et son numéro de TVA seront alors ici.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.2')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'fr', $legal_text$Déclaration d’accessibilité$legal_text$,
  $legal_text$## En bref

- Nous visons les WCAG 2.2 au niveau AA, les règles internationales pour des sites que tout le monde peut utiliser.
- Personne de l’extérieur ne nous a encore contrôlés. Des vérifications automatiques de l’accessibilité se font à chaque changement.
- Dis-nous si quelque chose est difficile à utiliser, et une personne te répondra.
- Pas de cookies de pistage ni de scripts de pistage extérieurs.

## 1. Notre objectif

**En bref**

- Nous visons les WCAG 2.2 au niveau AA sur le site et l’appli web dès maintenant. Les applis viseront le même niveau quand elles arriveront.

**Texte complet**

Nous voulons que tout le monde puisse lire et écrire sur {{productName}}. Cela comprend les personnes qui utilisent un lecteur d’écran, un clavier, le zoom, la commande vocale ou une autre technologie d’assistance.

Notre objectif, ce sont les Règles pour l’accessibilité des contenus web (WCAG) 2.2 au niveau AA. Cette déclaration couvre le site et l’appli web {{productName}} sur {{siteUrl}}. Les applis {{productName}} ne sont pas encore sorties. Elles viseront le même niveau, et cette déclaration les couvrira aussi.

Ce que nous faisons pour y arriver :

- chaque écran s’utilise au clavier seul, avec un focus visible ;
- chaque bouton et chaque champ a un nom que les lecteurs d’écran peuvent lire ;
- chaque image a un texte alternatif (une courte description en mots), qu’il faut ajouter quand on téléverse une image ;
- les textes et les boutons respectent le contraste des couleurs des WCAG, en mode clair et en mode nuit ;
- le texte est du vrai texte, jamais une image de texte, y compris les titres sur les couvertures des histoires ;
- chaque changement passe des tests automatiques d’accessibilité avant sa mise en ligne.

La loi. L’acte européen sur l’accessibilité est la directive (UE) 2019/882. En Roumanie, c’est la loi 232/2022. En Suède, c’est la lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Il s’applique depuis le 28 juin 2025 à certains services vendus aux consommateurs, comme les boutiques en ligne et les livres numériques.

Les microentreprises (de très petites entreprises) qui fournissent des services en sont exemptées. Une seule personne exploite {{productName}} aujourd’hui, donc les règles de cet acte pour les services ne s’appliquent pas encore à nous. Nous visons quand même les WCAG 2.2 AA. Beaucoup des personnes qui lisent et écrivent ici sont jeunes, et tout le monde devrait pouvoir participer.

Nous avons préparé cette déclaration le 31 octobre 2026 et l’avons revue pour la dernière fois le 22 décembre 2026.

## 2. Ce que nous avons testé

**En bref**

- Personne de l’extérieur ne nous a encore contrôlés. Des vérifications automatiques de l’accessibilité se font à chaque changement.

**Texte complet**

Nous n’avons pas encore eu d’audit d’accessibilité indépendant. Un audit est un contrôle complet par une personne extérieure à notre équipe. Nous publierons les résultats ici quand nous les aurons.

Des tests automatiques d’accessibilité (axe) vérifient chaque changement avant sa mise en ligne. Ils vérifient les pages principales aux largeurs d’un téléphone, d’une tablette et d’un ordinateur, en mode clair et en mode nuit, en roumain et en anglais.

## 3. Les manques que nous connaissons

**En bref**

- Nous n’avons pas encore de liste complète. Si quelque chose est difficile à utiliser, dis-le-nous et nous l’ajouterons ici.

**Texte complet**

Nous n’avons pas encore de liste complète. Si tu trouves un obstacle, dis-le-nous. Nous l’ajouterons ici avec une date de correction prévue.

Ce que nous ne contrôlons pas entièrement. Certaines parties de {{productName}} viennent d’autres sociétés, comme la connexion avec Google, Microsoft ou Discord. Nous choisissons des services qui prennent l’accessibilité au sérieux. Nous leur transmettons tout problème dont tu nous parles.

La page de vérification de l’âge de Didit, utilisée seulement là où cette vérification s’applique, vient aussi d’une autre société.

## 4. Nous parler d’un obstacle

**En bref**

- Écris à {{contactEmail}} ou utilise le formulaire de contact dans les Paramètres.
- Nous répondons dans les 10 jours ouvrables.

**Texte complet**

Si quelque chose sur {{productName}} est difficile ou impossible à utiliser pour toi, dis-le-nous.

Comment nous joindre :

- écris à {{contactEmail}} ;
- ou utilise Nous contacter dans les Paramètres, l’Aide ou le bas de page.

Dis-nous la page ou la tâche, et ce qui s’est passé. Si tu veux, dis-nous quel appareil et quelle technologie d’assistance tu utilises. Une personne lit chaque message. Nous répondons dans les 10 jours ouvrables et te disons ce que nous ferons et quand. Si nous ne pouvons pas corriger le problème rapidement, nous t’aiderons à accéder au contenu ou à faire la tâche autrement.

Si notre réponse ne te satisfait pas, tu peux introduire une réclamation auprès de l’autorité du pays où tu habites. En Suède, c’est la PTS (appelée Digitaliseringsmyndigheten à partir du 1er janvier 2027), qui contrôle l’accessibilité des services en ligne. En Roumanie, c’est l’ANPC, l’autorité de la consommation. Dans les autres pays, renseigne-toi auprès de ton autorité de la consommation.

## 5. Pas de pisteurs

**En bref**

- Nous n’utilisons pas de cookies de pistage ni de scripts de pistage extérieurs.
- Chaque nouveau script ou élément conservé est vérifié avant sa mise en ligne.

**Texte complet**

Nous n’utilisons ni cookies de pistage ni scripts de pistage extérieurs. Cela aide aussi l’accessibilité. Moins de scripts, ce sont des pages plus rapides et moins de fenêtres qui gênent les lecteurs d’écran et les claviers.

Il n’y a pas de bandeau de cookies, parce que nous conservons seulement ce dont {{productName}} a besoin pour marcher, par exemple pour que ta session reste ouverte.

Chaque nouveau script, cookie ou élément conservé est vérifié automatiquement avant sa mise en ligne. S’il n’est pas sur notre liste approuvée, il n’est pas mis en ligne. Les détails sont dans notre Politique de confidentialité, sous « Cookies et stockage ».
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
