/*
 * Migration: the five legal pages in Danish: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-07).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until Danish opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages da, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/670-danish-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'da', $legal_text$Vilkår$legal_text$,
  $legal_text$## Kort fortalt

- Dette er aftalen mellem dig og {{operatorName}}, grundlæggeren, der driver {{productName}}.
- Angiv din rigtige fødselsdato, når du bliver medlem. Hvis den viser sig at være falsk, lukker vi kontoen.
- Det, du skriver, er stadig dit. Du giver os en snæver, gratis tilladelse til at vise det, og den ophører, når du sletter det. Vi bruger det aldrig til at træne AI.
- Sæt ærlige aldersgrænser på dine fortællinger, og følg Retningslinjer for fællesskabet.
- Et menneske læser hver rapport. Vi kan skjule eller begrænse indhold eller fjerne en ulovlig del, men vi ændrer aldrig dine ord, og vi fortæller dig altid hvorfor.
- Du kan klage over enhver afgørelse, og du beholder alle de rettigheder, loven giver dig som forbruger.

## Det tror vi på

Skribenter ejer det, de skriver. På {{productName}} kan alle skrive, blive læst og snakke om fortællinger. Ingen skal give afkald på deres værk, blive sporet eller føle sig utryg for at gøre det. Disse vilkår siger, hvad vi gør, hvad vi aldrig gør, og hvad vi beder dig om.

## 1. Denne aftale

**Kort fortalt**

- Disse vilkår, privatlivspolitikken og Retningslinjer for fællesskabet er én aftale.
- Du accepterer dem, når du opretter en konto. Besøgende, der kun læser, accepterer de dele, der handler om at bruge webstedet.

**Hele teksten**

Disse vilkår er aftalen mellem dig og {{operatorName}} (»vi«, »os«), der driver {{productName}} som privatperson. Hvis et selskab senere overtager {{productName}}, fortæller vi dig det, før det sker. Aftalen går så over til selskabet på de samme vilkår. Vores kontaktoplysninger står på siden Kontakt.

Privatlivspolitikken og Retningslinjer for fællesskabet er en del af denne aftale. Nogle funktioner har deres egne regler, for eksempel en konkurrence eller et klasserum. Vi viser dig de regler, før du bruger funktionen. De kommer oven i disse vilkår. De tager aldrig en rettighed fra dig, som disse vilkår giver dig.

Hvis du læser på {{productName}} uden en konto, gælder afsnit 6, 7, 8 og 16 også for dig.

## 2. Hvem der kan blive medlem

**Kort fortalt**

- Minimumsalderen for at blive medlem afhænger af det land, du bor i. Listen »Aldersgrænser i hvert land« under disse vilkår viser den.
- Vi beder om din fulde fødselsdato. Den skal være sand. Ingen andre på {{productName}} kan se den.
- I Storbritannien, Australien og Brasilien kontrollerer Didit også din alder, når du bliver medlem. Vi gemmer kun resultatet.
- Hvis din fødselsdato viser sig at være falsk, lukker vi kontoen.
- Hvis du er for ung til selv at give samtykke i dit land (under 16 i Rumænien), skal en forælder eller værge også sige ja.

**Hele teksten**

Alder. Minimumsalderen for at blive medlem afhænger af det land, du bor i. »Aldersgrænser i hvert land«, under disse vilkår, viser alle de regler, vi bruger. Hvis du er under minimumsalderen, kan du ikke blive medlem, og vi gemmer intet af det, du har skrevet. Du kan prøve igen, når du er gammel nok.

Dit land. Vi spørger ikke, hvilket land du bor i. Vi aflæser det af din forbindelse, når du opretter din konto. Derefter bruger vi det lands regler på din konto. Hvis du flytter, eller vi har fået dit land forkert, så fortæl os det via Kontakt os.

Skjul ikke, hvor du er, når du opretter din konto, for eksempel med en VPN. Hvis du gør det, kan vi komme til at bruge det forkerte lands regler. Det er dit ansvar, ikke vores. Du skal stadig følge aldersreglerne i det land, du bor i. Vi kan lukke din konto, hvis vi finder ud af, at du skjulte, hvor du var, med en VPN eller på en anden måde.

Uden for Storbritannien, Australien og Brasilien er det din fødselsdato, der fortæller os din alder. Den beskyttelse, som personer under 18 har efter disse vilkår og Retningslinjer for fællesskabet, gælder ud fra den dato, du angiver.

Din fødselsdato. Når du bliver medlem, beder vi om din fulde fødselsdato. Vi bruger den til at anvende aldersreglerne på den rigtige dag. Reglerne afgør:

- hvilke fortællinger du kan se;
- hvornår beskyttelsen af personer under 18 gælder;
- om en forælder eller værge skal sige ja, hvor dit land kræver det.

Ingen andre på {{productName}} kan se din fødselsdato, din alder eller resultatet af en kontrol. Du kan ikke selv ændre din fødselsdato. Hvis du har lavet en fejl, så skriv til os. Vi retter den, når vi er overbevist om, at den nye dato er rigtig.

Din fødselsdato skal være sand. En falsk fødselsdato er et brud på disse vilkår. Nogle gange har vi god grund til at tro, at en dato er falsk, for eksempel på grund af:

- en rapport;
- noget, du har skrevet eller lagt op;
- noget, du har fortalt os.

Så kan vi bede dig om et aldersbevis, og et menneske på vores team kontrollerer det. Mens vi kontrollerer, kan du kun læse. Vi lukker kontoen, hvis datoen var falsk, eller hvis du ikke sender et aldersbevis inden for 14 dage. Så gælder reglerne om lukning i afsnit 15. Hvis du sender et bevis senere, og det viser, at datoen var sand, åbner vi kontoen igen.

Er du forælder eller værge? Hvis du tror, at dit barn er blevet medlem med en falsk fødselsdato, så skriv til os, og vi gør noget ved det.

Alderskontrollen i Storbritannien, Australien og Brasilien. Loven i disse lande kræver, at platforme kontrollerer alderen ordentligt. Så hvis du bliver medlem derfra, kontrollerer Didit din alder, når du opretter kontoen. Du tager en hurtig selfie på Didits side. Didit skønner din alder ud fra den.

Vi gemmer kun resultatet (for eksempel »18 år eller derover«), hvordan kontrollen blev lavet og hvornår. Vi får aldrig billedet. Indtil en kontrol er bestået, kan du kun læse.

Nogle gange passer skønnet ikke med den fødselsdato, du har angivet. Vi lukker aldrig en konto alene på grund af skønnet. Vi åbner en supportsag og beder dig om et aldersbevis. Send hele dokumentet, ikke en tildækket eller beskåret kopi. Et menneske på vores team kontrollerer det. Privatlivspolitikken forklarer det under »Aldersbevis«.

Vi sletter kontoen, hvis ingen kontrol er bestået inden for 14 dage, og du ikke har sendt et aldersbevis. Hvis du har skrevet noget på {{productName}}, sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail. Vi kan indføre kontrollen i flere lande, når deres lov kræver det. Vi fortæller det til medlemmerne der først.

De 14 dage til alderskontrollen begynder, når du bliver medlem. De begynder forfra, hvis du flytter til et land, hvor loven kræver kontrollen, eller når vi beder dig om et aldersbevis. Hvis en forælder eller værge sender beviset, venter vi, til deres link udløber.

Hvis du er for ung til selv at give samtykke i dit land. I hvert land findes der en alder, og er du yngre end den, skal en forælder eller værge også sige ja. Den er 16 i Rumænien, 13 i Storbritannien og 14 i Québec. Den er 16 i alle lande, der ikke står i vores tabel.

Du giver os din forælders eller værges e-mailadresse, og vi sender dem et link. Indtil de siger ja, kan du kun læse. Hvis de siger nej eller ikke svarer inden for 14 dage, sletter vi kontoen og dens data, og vi fortæller dig det. Hvis de ikke svarer, og du har skrevet noget på {{productName}}, sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail. Din forælder eller værge accepterer disse vilkår sammen med dig.

Medlemmer, der kom til før 12. december 2026. Næste gang du logger ind, beder vi om din fulde fødselsdato. Vi beder dig også bekræfte din e-mailadresse, hvis du ikke har gjort det. Indtil begge dele er gjort, kan du læse, men du kan ikke publicere, kommentere eller sende beskeder.

Log ind med Google, Microsoft eller Discord. Disse tjenester fortæller os ikke, hvor gammel du er, så fødselsdatoen og, hvor den gælder, alderskontrollen gælder stadig.

Lærere. Voksne kan bede om et Lærermærke ved at bekræfte en skole-e-mail eller sende et bevis på, at de underviser. Vores medarbejdere kontrollerer beviset og sletter det derefter. Mærket giver dig mulighed for at oprette klasserum. Det er ikke en baggrundskontrol.

## 3. Din konto

**Kort fortalt**

- Én person, én konto. Hold din adgangskode for dig selv.
- Fortæl os det med det samme, hvis en anden kommer ind.
- Medarbejderkonti er adskilt og kan ikke bruges som medlemskonti.

**Hele teksten**

Din konto er kun til dig. Du må ikke dele den, sælge den eller lade andre bruge den. Brug en e-mailadresse, du har adgang til, for vi bruger den til at holde din konto sikker. Hvis du mister adgangen til den adresse, kan vi måske ikke give dig kontoen tilbage.

Pas på din adgangskode, og brug en anden end på dine andre konti. Hvis du tror, at en anden er kommet ind, så skift adgangskode, log ud overalt under Indstillinger, og fortæl os det. Vi gør dig ikke ansvarlig for det, nogen gjorde, efter du fortalte os, at de var kommet ind.

Du vælger et brugernavn, og du kan tilføje et pseudonym. Begge skal følge Retningslinjer for fællesskabet og må ikke give indtryk af, at du er en anden, heller ikke en af vores medarbejdere. Brugernavne, der ender på _{{productName}}, tilhører vores medarbejdere. Du kan ændre dit pseudonym én gang hver 30. dag.

Du må have én konto. Hvis vi har lukket en af dine konti, fordi reglerne blev brudt, må du ikke åbne en ny, så længe udelukkelsen varer, medmindre vi siger ja skriftligt. Afsnit 15 siger, hvor længe en udelukkelse varer.

## 4. Det, du skriver, er stadig dit

**Kort fortalt**

- Du beholder alle rettigheder til det, du skriver.
- Du giver os en snæver, gratis tilladelse til at gemme det og vise det til de læsere, dine indstillinger tillader. Den ophører, når du sletter værket.
- Vi sælger eller bearbejder aldrig dit værk. Vi bruger det aldrig til at træne AI, og vi lader aldrig andre gøre det.

**Hele teksten**

Du ejer det, du skriver. Du beholder ophavsretten til dine fortællinger, digte, skuespil, essays, kommentarer, indlæg og billeder. Du beholder også dine rettigheder som ophavsmand. Du vælger det navn, dit værk bærer, og dit værk forbliver helt.

Den tilladelse, du giver os. Når du gemmer eller publicerer noget på {{productName}}, giver du os en licens på disse vilkår:

- Hvad den dækker. Vi må gemme dit værk og vise det til de læsere, dine indstillinger tillader. Vi må vise det på {{productName}}s websted og, når de findes, i {{productName}}s apps. Vi må kun kopiere det, i det omfang driften af {{productName}} kræver det. Det vil sige vores database, vores sikkerhedskopier og kortvarige cacher (midlertidige kopier, der får sider til at åbne hurtigere).
- De tekniske versioner, det kræver. Vi må ændre størrelsen på billeder og tilpasse tekst til forskellige skærme. Vi må vise din fortællings kort (omslag, titel, bagsidetekst og pseudonym) på hylder, i lister og i forhåndsvisninger af links. Vi må lade søgemaskiner se det, dine indstillinger og din alder tillader. Vi må lægge dit værk i de eksportfiler, du beder om.
- Hvad den aldrig dækker. Vi må ikke sælge dit værk, trykke det eller lave en e-bog af det. Vi må ikke oversætte, bearbejde eller redigere det. Der er én undtagelse. Hvis dit værk bliver rapporteret, og vores moderatorer ikke kan læse sproget, må vi lade en maskine oversætte det for dem, kun så de kan træffe afgørelse om rapporten. Vi må ikke bruge det i reklamer uden for {{productName}}. Vi må ikke give det til nogen, så de kan bruge det til deres egne formål. Vi må ikke bruge det, eller lade nogen bruge det, til at træne eller forbedre AI. Hvis vi nogensinde ønsker noget af dette, spørger vi dig først, særskilt og skriftligt.
- Ikke eksklusiv, verdensomspændende og gratis. Ikke eksklusiv betyder, at du kan udgive dit værk alle andre steder. Verdensomspændende betyder, at læsere kan se det overalt, hvor {{productName}} er åben. Gratis betyder, at ingen af os betaler den anden for licensen.
- Virksomheder, der hjælper os. Nogle virksomheder hoster og driver {{productName}} for os, og privatlivspolitikken viser en liste over dem. De må kun behandle dit værk for at udføre det arbejde for os.
- Hvor længe den varer. Den ophører, når du sletter værket, eller når værket bliver slettet sammen med din konto. Kopier kan blive i cacher i op til 7 dage og i sikkerhedskopier i op til 30 dage. Vi beholder kun en kopi længere i to tilfælde. Enten kræver loven det, eller også har vi brug for den til en åben rapport, en retssag eller et påbud fra en myndighed. Så beholder vi den kun, så længe det varer.
- Hvem der har den: den ansvarlige, der er nævnt på siden Kontakt. Hvis et selskab senere overtager {{productName}}, går licensen over til selskabet på de samme vilkår.

AI og scraping. Vi tager forbehold for rettighederne til medlemmernes tekster over for tekst- og datamining. Tekst- og datamining betyder at bruge software til at analysere store mængder tekst. Vi angiver det i den maskinlæsbare form, som EU-retten anerkender, så software også kan læse det.

Teksten i medlemmernes fortællinger (deres kapitler) er lukket for alle AI-crawlere, vi kender. Den bliver aldrig brugt til at træne AI. Alle virksomheder, der behandler dit værk for os, er ved kontrakt forpligtet til ikke at bruge det til at træne AI.

Søgemaskiner og AI-værktøjer kan åbne en fortællings forside og voksne medlemmers profiler, så folk kan finde dem. Forsiden viser titlen, skribentens pseudonym, bagsideteksten og emneordene. Søgemaskiner og AI-søgeværktøjer kan også læse teksten i de fleste klassikere, der er fri af ophavsret.

Forumindlæg. Når du sletter din konto, bliver dine forumindlæg stående, så samtalerne stadig giver mening, vist under »Slettet konto«. Licensen til de indlæg varer, så længe de bliver stående. Slet et indlæg, før du går, hvis du vil have det væk, eller bed os fjerne dine personoplysninger fra det.

Din kopi. Du kan når som helst downloade dine fortællinger som Word-filer under Indstillinger. Behold din egen kopi af alt, der betyder noget for dig.

Beskyttelse mod kopiering. Vi slår højreklik og kopiering fra på kapiteltekst. Det gør det sværere at kopiere, men det kan ikke forhindre det: Skærmbilleder virker stadig.

## 5. Det, du lægger op

**Kort fortalt**

- Læg kun det op, du selv har skrevet eller må dele.
- Sæt en ærlig aldersgrænse på hver fortælling: For alle, Unge voksne eller Voksne.
- Mærk fanfiktion, parodi og hjælp fra AI.
- En aldersgrænse gør aldrig forbudt indhold tilladt.

**Hele teksten**

Du er ansvarlig for alt, hvad du publicerer, skriver, kommenterer, uploader eller sender.

Dit eget værk. Læg kun værker op, som du selv har skrevet, eller som du har ret til at dele. Værker, der er fri af ophavsret, er i orden, hvis du siger det. Korte citater er i orden i anmeldelser, kritik, kommentarer eller parodi, hvis du nævner ophavsmanden og kilden. At kopiere en andens tekst og udgive den for din egen er plagiat, og det fjerner vi.

Fanfiktion. Du kan lægge fanfiktion, parodi og andre værker op, der bygger på en andens verden, hvis du følger disse regler:

- det er din egen tekst;
- den bliver ikke solgt;
- den kopierer ikke lange passager fra originalen;
- du mærker den, når du publicerer.

Hvis en rettighedshaver fortæller os, at et fanværk krænker deres rettigheder, følger vi afsnit 7.

Virkelige personer. Du må skrive fiktion om virkelige offentlige personer, hvis du tydeligt mærker det som fiktion. Du må ikke:

- skrive seksuelt indhold om nogen virkelig person;
- lægge virkelige menneskers private oplysninger i en fortælling;
- bruge fiktion til at chikanere, true eller håne en privatperson.

Aldersgrænser. Sæt aldersgrænsen For alle, Unge voksne eller Voksne på hver fortælling ud fra dens stærkeste del. Et »i« ved siden af hver aldersgrænse siger, hvem den er til, og det gør Retningslinjer for fællesskabet også. Læsere, der er yngre end en aldersgrænse, kan ikke finde eller åbne fortællingen, og skribenter, der er yngre end en aldersgrænse, kan ikke publicere med den. Så kun medlemmer på 18 år og derover kan læse eller publicere fortællinger med aldersgrænsen Voksne. Hvis vi mener, at en aldersgrænse er for lav, hæver vi den og fortæller dig hvorfor. Vi sænker aldrig en aldersgrænse, du har valgt. En aldersgrænse tillader aldrig noget, som Retningslinjer for fællesskabet forbyder.

At skrive med AI. Når du publicerer, vælger du »Ingen AI«, »AI til idéer eller disposition« eller »Delvist skrevet af AI«. Nogle gange rapporterer flere læsere, at AI har skrevet en fortælling, og at skribenten ikke har sagt det. Hvis vores moderatorer bekræfter det, får fortællingen mærket »Skrevet af AI, ikke oplyst«, og du får en advarsel. Vi bruger aldrig tal fra AI-detektorer til at afgøre det, for de tager ofte fejl.

Billeder. Du kan uploade ethvert billede, der ikke viser en virkelig person og aldrig viser nøgenhed eller noget seksuelt. Det gælder også fortællinger med aldersgrænsen Voksne. Vi kan kontrollere billeder, når de bliver uploadet, og et menneske ser på hvert billede, der bliver rapporteret. Hvis et billede viser nogen under 18 på en seksuel måde, fjerner vi det med det samme og lukker kontoen. Vi anmelder det også, hvor loven kræver det.

## 6. Det må ingen gøre på {{productName}}

**Kort fortalt**

- Bryd ikke loven, Retningslinjer for fællesskabet eller andres rettigheder.
- Ingen bots, scraping, falske konti, falske læsninger eller omgåelse af vores grænser.
- Ingen falske rapporter.

**Hele teksten**

Uanset om du har en konto eller ej, må du ikke:

- publicere eller sende noget ulovligt eller noget, som Retningslinjer for fællesskabet forbyder;
- give dig ud for at være en anden, heller ikke en af vores medarbejdere;
- sende spam, kædebeskeder eller følge folk i store mængder, eller reklamere uden for de steder, hvor vi tillader det;
- puste læsninger, likes, følgere eller niveauer op med bots, ekstra konti eller bytteaftaler;
- kopiere, scrape, crawle eller downloade indhold fra {{productName}} automatisk (søgemaskiner må crawle det, vores indstillinger tillader);
- bruge indhold fra {{productName}} til at bygge et datasæt eller træne AI;
- omgå vores aldersregler, sikkerhedsfunktioner, blokeringer, grænser for antal eller en midlertidig lukning;
- åbne en ny konto, så længe du er udelukket;
- ødelægge, overbelaste, afsøge eller angribe {{productName}};
- forsøge at få adgang til data, du ikke har lov til at se;
- sende rapporter, du ved er falske, eller rapportere det samme igen og igen for at chikanere nogen.

Hvis du sender falske eller gentagne rapporter, kan vi holde op med at behandle dine rapporter i en periode. Vi fortæller dig hvorfor. Hvis du finder et sikkerhedsproblem, så fortæl os det på kontaktadressen.

## 7. Henvendelser om ophavsret og plagiat

**Kort fortalt**

- Hvis nogen har lagt dit værk op uden tilladelse, så fortæl os det via rapportformularen.
- Skribenten kan svare. Vi afgør sagen ud fra fakta og fortæller det til jer begge.
- Tre bekræftede brud på ophavsretten lukker en konto.

**Hele teksten**

Hvis du mener, at noget på {{productName}} krænker din ophavsret eller en anden rettighed, så brug rapportformularen. Vælg »Kopieret fra et udgivet værk«, hvis teksten kommer fra en bog eller en artikel. Vælg »Ophavsret« ved enhver anden kopi af dit værk og »Andet« ved enhver anden rettighed. Fortæl os:

- hvem du er;
- hvilket værk der er dit;
- hvor kopien er på {{productName}};
- hvorfor du mener, at den krænker dine rettigheder.

Vi kan bede om bevis.

Vi fortæller skribenten, hvad der er rapporteret, og skribenten kan svare. Hvis henvendelsen er klar og velbegrundet, fjerner eller skjuler vi kopien. Vi sender skribenten en begrundelse, som er en besked, der siger, hvad vi gjorde og hvorfor (afsnit 8). Hvis skribenten viser, at henvendelsen var forkert, lægger vi værket tilbage og fortæller det til jer begge.

Hvert bekræftet brud på ophavsretten er en anmærkning. En anmærkning varer 12 måneder. En konto med tre gældende anmærkninger bliver lukket. Ét alvorligt tilfælde, for eksempel upload af en hel udgivet bog, kan lukke en konto med det samme. En anmærkning bliver fjernet, hvis en indsigelse eller en klage får medhold.

## 8. Sådan fungerer moderering

**Kort fortalt**

- Et menneske læser hver rapport. De mest alvorlige kommer først.
- Ethvert brud kan lukke en konto med det samme. Et brud på loven eller sikkerhedsreglerne gør det altid.
- Ved Retningslinjer for fællesskabet giver vi som regel en advarsel først. Efter tre anmærkninger lukker det næste brud kontoen.
- Vi redigerer aldrig dine ord, og du får altid at vide hvorfor.

**Hele teksten**

Vores eget team modererer {{productName}} på rumænsk og engelsk. Vi bruger ikke eksterne modereringsfirmaer. Vi scanner ikke dine tekster automatisk. Vi handler på rapporter. Hvis vores moderatorer ikke kan læse sproget i en rapport, må vi lade en maskine oversætte den for dem. Det er altid et menneske, der træffer afgørelsen. Alle kan rapportere en fortælling, et kapitel, en kommentar, en profil, et rum, en tråd, et indlæg, et billede eller en besked, med eller uden en konto. Vi behandler først alt, der kan bringe et barn i fare.

Det kan vi gøre. Hvis noget bryder loven, disse vilkår eller Retningslinjer for fællesskabet, kan vi:

- skjule en fortælling, et kapitel eller et indlæg eller begrænse, hvem der kan se det;
- ændre dets indstillinger: hvor det kan læses, om kommentarer er slået til, aldersgrænsen (kun hæve den) og mærkningen;
- rette dets detaljer: kategori, emneord eller sprog;
- fjerne en ulovlig del eller en persons personoplysninger. Vi skærer netop den passage ud og efterlader en synlig markering, »[Fjernet af moderatorerne]«;
- skjule et omslag (så vises et automatisk omslag i stedet) eller skjule en titel på offentlige sider, indtil du ændrer den;
- tilføje en bemærkning til en fortælling, vi har bekræftet er kopieret, eller fjerne den;
- give dig en advarsel, begrænse, hvad du kan gøre i en periode, lukke din konto midlertidigt eller helt.

Sådan vælger vi. Et brud på disse vilkår eller Retningslinjer for fællesskabet kan få din konto lukket med det samme, uden en advarsel først. Hvad vi som regel gør, afhænger af, hvilken slags regel du har brudt.

Lukket med det samme. Nogle regler holder {{productName}} lovligt og sikkert. Hvis du bryder loven eller en af de regler, lukker vi kontoen med det samme, uden advarsel. Det gælder:

- skade på et barn eller grooming;
- terrorindhold;
- reelle trusler om vold;
- deling af nogens intime billeder;
- at angive en falsk fødselsdato;
- at skjule, hvor du er, når du bliver medlem, for eksempel med en VPN;
- at omgå en alderskontrol, en forælders eller værges samtykke eller en udelukkelse;
- at bruge en andens konto eller identitet;
- at købe eller sælge konti.

Hvis vi først skal undersøge noget, for eksempel en oversættelse, lukker vi kontoen midlertidigt, indtil vi har undersøgt det.

Vi kan også fortælle det til politiet.

Advarsler først. Retningslinjer for fællesskabet handler om, hvordan vi behandler hinanden, aldersgrænser og mærkning, spam og fair spil. Hvis du bryder en af dem, prøver vi først at forstå, hvad der skete. Vi går som regel trin for trin. Hvert trin er en anmærkning, og en anmærkning bliver på kontoen i 12 måneder:

1. Første anmærkning: en advarsel, og vi forklarer, hvad du skal ændre.
1. Anden anmærkning: en advarsel og en begrænsning i 7 dage, for eksempel ingen kommentarer eller beskeder.
1. Tredje anmærkning: en advarsel og en midlertidig lukning i 30 dage.
1. Efter tre anmærkninger lukker det næste brud kontoen.

Et alvorligt brud kan springe trin over.

Det gør vi aldrig. Vores medarbejdere redigerer aldrig dine ord, heller ikke hvis du beder om det. Vi skriver aldrig en ny titel for dig.

Du hører altid fra os. Vi registrerer hvert trin. Vi kan omgøre alle trin undtagen ét: Når vi sletter et billede, der viser seksuelt misbrug af børn, er det væk for altid. Hvis vi fjerner eller begrænser noget eller begrænser din konto, får du en begrundelse. Den fortæller dig:

- hvad vi har gjort;
- fakta i sagen;
- om et automatisk værktøj var involveret;
- hvilken regel eller lov vi har bygget på;
- hvordan du kan anfægte afgørelsen.

Vi kan kun vente med at fortælle dig det, hvor loven kræver det, for eksempel under en politiefterforskning.

Private beskeder er ikke end-to-end-krypterede, og det betyder, at vi teknisk set kan læse dem. Det har vi brug for, så vi kan undersøge rapporterede beskeder. Medarbejdere læser kun en privat besked, når den er en del af en rapport, eller loven kræver det.

Rum. Ejere af rum og de moderatorer, de vælger, passer deres eget rum, og lærere modererer deres klasserum. Vores moderatorer kan gribe ind i alle rum, og deres afgørelse går forud.

Myndigheder. Vi efterkommer et påbud om at fjerne terrorindhold inden for én time. Hvis vi får at vide, at nogens liv eller sikkerhed er i fare, kan vi fortælle det til politiet eller alarmberedskabet.

## 9. Klager

**Kort fortalt**

- Du kan bede os se på sagen igen inden for seks måneder.
- Hvis du stadig er uenig, kan du gå til et certificeret udenretsligt organ eller til en domstol.

**Hele teksten**

Du kan klage over enhver afgørelse om dit indhold eller din konto. Alle, der har rapporteret noget, kan også klage over vores afgørelse om deres rapport. Du har seks måneder. Brug linket i vores besked eller Indstillinger. Hvor det er muligt, ser en moderator, der ikke traf den første afgørelse, på sagen. Vi fortæller dig resultatet og hvorfor. Hvis vi tog fejl, omgør vi trinnet.

Hvis du er i EU, kan du også indbringe tvisten for et udenretsligt tvistbilæggelsesorgan, der er certificeret efter forordningen om digitale tjenester. Vi deltager i god tro. Du kan når som helst gå til en domstol.

## 10. Sådan rangerer og anbefaler vi

**Kort fortalt**

- Hylderne bruger alles læsninger, likes, kommentarer, delinger og færdiglæste kapitler.
- Én hylde, »Fordi du har læst«, bruger de fortællinger, du har læst færdig. Du kan slå den fra.
- Sponsorer kan aldrig flytte en fortælling op på en liste.

**Hele teksten**

Siden Læs blander hylder som Populært, Nyt, Afsluttede og Nye og på vej frem, så læserne finder nye skribenter og ikke kun de populære. En fortællings plads på Populært kommer af læsninger, likes, kommentarer, delinger og hvor mange læsere der læser dens kapitler færdig. Det, der er sket for nylig, tæller mere. Vi bruger aldrig private nedstemmer. Vores team vælger Ugens udvalgte.

Kun én hylde bygger på det, du læser. »Fordi du har læst« foreslår fortællinger ud fra dem, du har læst færdig. Den er slået til fra starten for voksne og slået fra for alle under 18. Du kan slå den fra eller til under Indstillinger › Privatliv. »Fortællinger, der ligner« bruger kun samlede tal uden navne for, hvad mange læsere har læst færdig. De kategorier og emneord, du vælger, afgør, hvilke hylder du ser først, og du kan ændre dem under Indstillinger. Du ser kun fortællinger med en aldersgrænse, der passer til din alder. Siden »Sådan fungerer rækkefølgen« viser hvert signal i almindelige ord.

## 11. Annoncer og sponsorer

**Kort fortalt**

- Der er ingen annoncer på {{productName}} i dag.
- Hvis vi indfører dem, mærker vi dem og tilpasser dem aldrig til den enkelte. De bliver aldrig vist inde i en fortælling. Vi opdaterer disse vilkår først.

**Hele teksten**

Der er ingen annoncer eller sponsoreret indhold på {{productName}} i dag. Hvis vi indfører annoncer:

- mærker vi dem »Annonce«;
- vælger vi dem kun ud fra siden på skærmen, aldrig ud fra noget om dig;
- viser vi dem aldrig inde i en fortællings tekst eller i klasserum;
- viser vi dem aldrig på sider om tilmelding, sikkerhed, jura og hjælp;
- opdaterer vi disse vilkår og fortæller dig det, før de begynder.

Sponsorer får aldrig noget at sige om, hvad vi publicerer, rangerer eller fjerner.

## 12. Abonnementer og gratis Pro

**Kort fortalt**

- {{productName}} er gratis. Pro er gratis for tidlige medlemmer i en periode.
- Gratis Pro bliver aldrig til et betalt abonnement af sig selv.
- Vi tager ikke imod betaling endnu.

**Hele teksten**

Hvor længe du får Pro gratis, afhænger af, hvordan du blev medlem:

- hvis du blev medlem via et invitationslink, 24 måneder fra den dag, du blev medlem;
- hvis du bliver medlem senest 31. januar 2027 (rumænsk tid), 12 måneder;
- hvis begge dele gælder, den længste af dem.

Gratis Pro koster intet, og vi beder aldrig om dit kort. Det bliver aldrig til et betalt abonnement af sig selv. Når det slutter, går din konto tilbage til gratisabonnementet, medmindre du selv vælger et betalt abonnement. Vi viser på {{productName}}, hvad Pro indeholder. Vi fortæller dig det mindst 30 dage, før din gratis Pro slutter.

Vi tager ikke imod betaling i dag. Indtil vi gør det, får alle medlemmer alle Premium-funktioner gratis. Premium betyder det, som {{productName}} beskriver som Premium på det tidspunkt. Før vi tager imod betaling, tilføjer vi vilkårene for betalte abonnementer og fortæller dig det først. De vil omfatte din ret til at fortryde inden for 14 dage, hvor loven giver den.

## 13. Andre tjenester og links

Links i fortællinger og indlæg fører til websteder, vi ikke styrer.

## 14. Når disse vilkår ændres

**Kort fortalt**

- Vi giver mindst 30 dages varsel om en vigtig ændring, og du accepterer den, før du publicerer igen.
- En ændring gælder aldrig for fortiden.

**Hele teksten**

Vi ændrer kun disse vilkår, når der er en god grund:

- en ændring i loven eller et påbud fra en myndighed;
- en ny eller fjernet funktion;
- en ændring i, hvordan vi driver {{productName}}, for eksempel hvis et selskab overtager;
- misbrug eller en sikkerhedsrisiko, vi er nødt til at gøre noget ved;
- for at gøre vilkårene klarere.

Ved en vigtig ændring fortæller vi dig på {{productName}} og på e-mail, hvad der er ændret og hvorfor. Vi giver dig mindst 30 dages varsel, medmindre loven eller en sikkerhedsrisiko kræver, at det sker før. Du kan blive ved med at læse, men du accepterer den nye version, før du publicerer igen. Hvis du ikke vil acceptere den, kan du downloade dine data og slette din konto.

En ændring gælder aldrig for noget, der skete før den. En rettet stavefejl eller en klarere formulering, der ikke ændrer nogen betydning, gælder, når vi offentliggør den.

Du kan læse disse vilkår på alle de sprog, {{productName}} tilbyder. Alle versioner er lige gyldige. Hvis de nogensinde afviger fra hinanden, gælder den, der er mest fordelagtig for dig. Hvis en kort version og hele teksten ser ud til at være uenige, gælder hele teksten, og vi retter den korte version.

## 15. At forlade {{productName}}, midlertidig lukning og lukning af kontoen

**Kort fortalt**

- Du kan når som helst slette din konto, og du har 14 dage til at fortryde.
- Vi kan lukke en konto midlertidigt eller helt, hvis den bryder reglerne (afsnit 8), og vi fortæller dig hvorfor.
- Konti, der ikke bliver brugt, bliver nedlagt efter 5 år.

**Hele teksten**

At forlade {{productName}}. Du kan når som helst slette din konto under Indstillinger. Vi slår den fra med det samme og sletter den for altid efter 14 dage. Du kan fortryde inden da. Sikkerhedskopier, der stadig indeholder den, bliver overskrevet inden for 30 dage derefter. Vi sletter dine fortællinger, kapitler og kommentarer sammen med kontoen. Dine forumindlæg bliver stående under »Slettet konto«. Download dine data og fortællinger først, hvis du vil have dem.

Midlertidig lukning. Mens din konto er midlertidigt lukket, kan du stadig logge ind, læse, klage og downloade dine data. Du kan ikke publicere, kommentere eller sende beskeder. Vi fortæller dig, hvor længe det varer.

Lukning af kontoen. Hvis vi lukker din konto, fordi du har brudt reglerne, forbliver den lukket. Du må ikke åbne en ny, så længe udelukkelsen varer. Vi blokerer den e-mailadresse, du brugte. Vi kan lukke enhver ny konto, som vi med rimelighed mener er din. Før vi lukker en konto, fortæller vi dig det og giver dig mulighed for at svare. Det gør vi ikke, hvis skaden er alvorlig, eller loven forhindrer os i det.

Hvor længe en udelukkelse varer. En udelukkelse varer 3 år. De 3 år begynder den dag, vi lukker kontoen. Hvis du klager, begynder de den dag, vi afgør klagen. Hvis vi lukkede kontoen på grund af et seksuelt billede af et barn, må du aldrig åbne en ny. Hvis vi kun lukkede den, fordi du ikke sendte et aldersbevis, varer udelukkelsen 12 måneder. Hvis du var under 18, da vi udelukkede dig, kan du bede os afslutte udelukkelsen før tid. Et menneske afgør det og fortæller dig hvorfor.

En kopi af dine data. Når vi lukker din konto, sender vi dig en e-mail med et link til en kopi af dine data, med dine fortællinger i. Du behøver ikke at bede om det. Af det, du har lavet, udelader vi kun det, der er ulovligt at dele. Vi fortæller dig, hvad vi har udeladt og hvorfor. Kopien indeholder heller ikke oplysninger om andre personer, vores interne noter eller visse data om sikkerhed og tryghed. De mangler i alle downloads af data. Hvis loven eller en politisag tvinger os til at vente, sender vi kopien senere. Hvis du aldrig har bekræftet din e-mailadresse, så skriv til os fra den adresse, og vi sender dig linket. Linket virker i op til 7 dage. Hvis det ikke længere virker, så bed os om et nyt.

Det sletter vi. Vi sletter fortællingerne og alt andet på den lukkede konto 12 måneder efter at udelukkelsen begyndte. Vi sender dig en e-mail 30 dage før. I to tilfælde sletter vi det før, nemlig 30 dage efter at vi har lukket kontoen. Enten har vi god grund til at tro, at du er under minimumsalderen for at blive medlem i dit land, eller også skal en forælder eller værge sige ja og har ikke gjort det. Vi sender dig kopien først. Du kan bede os slette det før. Så sender vi dig kopien først og sletter det inden for en måned efter din anmodning. Så længe en klage, en sag eller et påbud fra en myndighed er åben, venter vi med det, som den handler om. Når vi har slettet noget, kan vi ikke hente det tilbage, heller ikke hvis du får medhold i en klage. Privatlivspolitikken siger, hvad vi beholder.

Konti, ingen bruger. Hvis ingen logger ind på en konto i 5 år, nedlægger og sletter vi den. Vi sender de e-mails, der er beskrevet i privatlivspolitikken, først. Derefter opbevarer vi dens fortællinger, kapitler og Story Atlas (ikke billeder) i et privat arkiv i 5 år mere. Ingen læser arkivet. Hvis du vil have fortællingerne tilbage, så åbn en ny konto med den samme e-mailadresse, og bevis, at den gamle var din. Hvis du selv sletter din konto, arkiverer vi intet.

Hvis vi lukker {{productName}}, fortæller vi dig det mindst 60 dage før, så du kan downloade dine data og fortællinger.

Hvis et medlem dør. Et familiemedlem eller den, der behandler dødsboet, kan skrive til os. Vi nedlægger kontoen og fortæller dem, hvor loven tillader det, hvordan fortællingerne kan bevares.

Det gælder stadig efter ophøret. Afsnit 4 (for forumindlæg, der bliver stående), 7, 9, 16 og 17 gælder stadig, efter at aftalen er ophørt.

## 16. Vores ansvar

**Kort fortalt**

- Vi arbejder for at holde {{productName}} sikkert og kørende, men nogle gange kan noget gå i stykker.
- Vi er ansvarlige for den skade, vi forvolder, sådan som loven siger. Dine rettigheder som forbruger består.
- Nogle klassikere er historiske dokumenter, som vi ikke står bag. Du åbner dem frivilligt og svarer for, hvad du gør med dem.

**Hele teksten**

Vi arbejder for at holde {{productName}} sikkert, privat og kørende og for at følge disse vilkår. Vi kan ikke love, at det altid er tilgængeligt eller uden fejl. Vi kan ændre eller fjerne funktioner. Hvis vi fjerner en, du er afhængig af, fortæller vi dig det i god tid.

Loven giver forbrugere rettigheder, når der er mangler ved en digital tjeneste, og dem beholder du. Hvis {{productName}} ikke fungerer, som disse vilkår beskriver, retter vi det. Du har også de beføjelser, loven giver.

Vi er ansvarlige for forudsigelig skade, som vi forvolder ved at bryde disse vilkår eller loven. Intet i disse vilkår begrænser:

- vores ansvar for død eller personskade;
- vores ansvar for skade, der er forvoldt med vilje eller ved grov uagtsomhed;
- nogen rettighed, du har som forbruger, og som loven ikke lader os begrænse.

Vi er ikke ansvarlige for, hvad andre lægger op. Vi handler på rapporter, sådan som disse vilkår forklarer.

Historiske dokumenter i biblioteket. Nogle klassikere i biblioteket er historiske dokumenter, der udtrykker holdninger, vi tager afstand fra. Et eksempel er ekstremistiske politiske tekster fra det yderste højre eller det yderste venstre. Vi har dem kun, for at folk kan studere og forstå historien. At vi har dem, betyder ikke, at vi er enige med dem eller anbefaler dem.

- Aldersgrænsen Voksne: Disse værker har aldersgrænsen Voksne.
- Bekræftelse kræves: Du skal bekræfte en meddelelse, før du læser dem.
- Lovens grænser: De er skjult i lande, hvor loven forbyder dem.
- Dit ansvar: Det er dit valg at læse dem, og du er ansvarlig for, hvad du gør med det, du læser. Så vidt loven tillader det, er vi ikke ansvarlige for nogen læsers holdninger, valg eller handlinger. Vi beholder ethvert ansvar, som loven ikke lader os begrænse (se ovenfor).

## 17. Problemer, loven og domstole

**Kort fortalt**

- Fortæl os det først. Vi svarer på rumænsk eller engelsk.
- Svensk ret gælder, men du beholder forbrugerbeskyttelsen i det land, du bor i, og kan gå til domstolene der.

**Hele teksten**

Hvis noget går galt, så fortæl os det først via Kontakt os eller på kontaktadressen. Ved afgørelser om indhold eller konti skal du bruge klagemulighederne i afsnit 9.

Hvis du ikke er tilfreds med, hvordan vi har behandlet en klage, kan du gå til:

- Allmänna reklamationsnämnden (ARN, det svenske nævn for forbrugertvister) eller forbrugerorganet, hvor du bor;
- Konsumentverket (den svenske forbrugermyndighed) eller forbrugermyndigheden, hvor du bor, for eksempel ANPC i Rumænien;
- PTS (hedder Digitaliseringsmyndigheten fra 1. januar 2027), den svenske myndighed, der fører tilsyn med onlineplatforme, eller koordinatoren for digitale tjenester i dit eget EU-land, for eksempel ANCOM i Rumænien.

Disse vilkår er underlagt svensk ret. Uanset hvor du bor, i EU eller andre steder, beholder du beskyttelsen i dit lands ufravigelige forbrugerlove. Du kan gå til domstolene der. Vi beder aldrig forbrugere om at give afkald på retten til at gå til domstolene eller til at være med i et gruppesøgsmål.

Hvis en domstol finder en del af disse vilkår ugyldig, gælder resten stadig. Hvis vi ikke håndhæver et vilkår med det samme, kan vi stadig håndhæve det senere.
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
  legal_documents.id, '1.4', 'da', $legal_text$Privatlivspolitik$legal_text$,
  $legal_text$## Kort fortalt

- Vi indsamler så lidt, vi kan: din e-mail, dit brugernavn, din fødselsdato og det, du vælger at lægge op.
- Vi bruger det til at drive din konto, holde folk sikre og følge loven. Vi bruger det aldrig til at vælge annoncer, og vi sporer dig ikke.
- Hvis du er for ung til selv at give samtykke i dit land (under 16 i Rumænien), skal en forælder eller værge også give samtykke.
- Nogle få virksomheder hjælper os, de fleste i EU. Hver af dem er nævnt her.
- Du kan se, downloade, rette og slette dine data. Du kan også klage til IMY, den svenske databeskyttelsesmyndighed, eller til myndigheden, hvor du bor.

## 1. Hvem der passer på dine data

**Kort fortalt**

- {{operatorName}}, grundlæggeren, der driver {{productName}}, er ansvarlig for dine data.
- Spørgsmål om dine data: {{privacyEmail}}.

**Hele teksten**

{{productName}} drives af sin grundlægger, {{operatorName}}, som privatperson. Hvis et selskab overtager senere, fortæller vi dig det, før det sker. Vores postadresse står på siden Kontakt. Vi er »dataansvarlig« for dine personoplysninger. Det betyder, at vi bestemmer, hvordan og hvorfor de bliver brugt, og at vi har ansvaret for at passe på dem.

Sådan kontakter du os om dine data: {{privacyEmail}} eller Kontakt os under Indstillinger. Du kan skrive på rumænsk eller engelsk.

Med vores størrelse behøver vi ikke at udpege en databeskyttelsesrådgiver. Spørgsmål om dine data sendes til {{privacyEmail}}.

Klasserum. I et klasserum er skolen ansvarlig for de oplysninger, læreren giver, for eksempel undervisningsmateriale, karakterer og feedback. Eleverne ejer deres arbejde, og vi er ansvarlige for alt andet på {{productName}}.

Denne politik kan ændre sig. Hvis vi laver en vigtig ændring, fortæller vi dig det på {{productName}}, før den gælder. Vi gemmer alle tidligere versioner med dato. Hvis du vil læse en af dem, så spørg os.

## 2. Hvad vi indsamler

**Kort fortalt**

- Din e-mail, din adgangskode, din fødselsdato, dit brugernavn og dit pseudonym, hvis du tilføjer et. Vi gemmer din adgangskode i en form, som ingen kan læse.
- Det, du skriver, kommenterer og sender i beskeder, og de billeder, du uploader.
- I Storbritannien, Australien og Brasilien resultatet af din alderskontrol hos Didit: bestået eller ikke. Aldrig billedet.
- Dit land, som vi aflæser af din forbindelse, når du opretter din konto. Hvis du blev medlem til og med 12. december 2026, kan du selv have valgt det sammen med din provins eller delstat. Afsnit 3 siger, hvad vi bruger det til.
- Kun i Canada og USA: din provins eller delstat, hvis den har sine egne aldersregler. Vi aflæser den af din forbindelse, når du opretter din konto.

**Hele teksten**

Vi indsamler så lidt, vi kan. Her er det hele.

Det, du giver os:

- Din konto: din e-mailadresse, din adgangskode og din fødselsdato. Vi gemmer adgangskoden i en omkodet form, som ingen kan læse, heller ikke vi. Vi beder aldrig om dit juridiske navn.
- Pro, hvis du har det gratis: hvorfor du fik det, og hvilken dato det slutter. Grunden er enten et invitationslink, eller at du blev medlem senest 31. januar 2027. Ingen andre på {{productName}} kan se det.
- Din profil: dit brugernavn og dit pseudonym og din bio, hvis du tilføjer dem. Vi gemmer den tegnede avatar, du bygger, som en liste over dine valg. Den er aldrig et foto, og intet bliver uploadet.
- Dine indstillinger: sproget på webstedet, og hvordan det ser ud for dig (tema, lyst eller nat, sæsontemaer slået til eller fra). Vi gemmer også de kategorier og emneord, du kan lide, og din region, hvis du vælger en.
- Din fødselsdagsmåned, hvis du tilføjer en: kun måneden, aldrig dagen eller året. Kun du kan se den, og vi bruger den kun til at ønske dig en god fødselsdagsmåned. Du kan fjerne den under Indstillinger når som helst.
- Det, du laver: fortællinger, kapitler, kladder, kommentarer, forumindlæg, private beskeder, billeder og tegninger. Også de aldersgrænser og den mærkning, du giver dine fortællinger.
- Det, du gør: likes, hvem du følger, dit bibliotek, og hvor du er i en fortælling, og private nedstemmer (kun vores medarbejdere kan se dem). Læsninger tælles pr. dag som samlede tal, ikke som en liste over, hvem der læste hvad. Der er én undtagelse. I en klasse, der bruger point, noterer vi, hvilke klassekammeraters kapitler du har åbnet, for du kan kun give point til et kapitel, du har åbnet. Din lærer og dine klassekammerater kan ikke se den note.
- Dine skrivedage: hvor mange ord du føjer til dine kapitler hver dag. Vi gemmer kun antallet, aldrig selve ordene. Ingen andre medlemmer kan se det.
- Når du kontakter os: supportbeskeder, rapporter, du laver, klager og anmodninger om data.
- Lærermærke, hvis du beder om et: din skole-e-mail eller det bevis, du sender. Vi sletter beviset, når vi har kontrolleret det.
- Aldersbevis, kun hvis vi beder dig om det: et dokument som et pas, et id-kort eller en fødselsattest. Et menneske på vores team bruger det til at kontrollere din alder og til intet andet. Vi sletter det, så snart vi har afgjort sagen, senest inden for 30 dage. Hvis du ikke har noget dokument, kan en forælder eller værge hjælpe. Så har vi deres e-mailadresse, deres legitimation og din fødselsattest.

Det, vi får fra andre:

- Didit: resultatet af din alderskontrol, som er »13 år eller derover«, »18 år eller derover« eller ikke bestået. Vi får også datoen, og hvordan kontrollen blev lavet (skøn ud fra en selfie eller kontrol ved et menneske). Didit sender os aldrig billedet. Vores server læser den skønnede alder én gang for at sammenligne den med din fødselsdato og gemmer den aldrig.
- Din forælder eller værge, hvis du er for ung til selv at give samtykke i dit land: deres e-mailadresse og deres svar. Vi gemmer også datoen og den version af denne politik, de så.
- Google, Microsoft eller Discord, hvis du logger ind med dem: din e-mailadresse. Hvis du tillader det, får vi også dit navn (fra Discord dit brugernavn). De fortæller os ikke din alder.
- Dit land: Når du opretter en konto, aflæser vi det af din internetforbindelse og gemmer kun landekoden. I Canada og USA aflæser vi også din provins eller delstat. Vi gemmer kun koden for den, hvis stedet har sine egne aldersregler.
- Din tidszone, for eksempel Europe/Stockholm: Vi læser den fra din enhed, når du bruger {{productName}}. Vi gemmer kun den seneste. Intet andet medlem kan se den, og vores medarbejdersider viser den ikke.
- Din IP-adresse (det nummer, der identificerer din internetforbindelse): Når du opretter en konto, gemmer vi adressen i en omkodet form i 30 dage af hensyn til sikkerheden. Supabase, der står for vores log-in, gemmer også den fulde adresse for hvert log-in, indtil du logger ud på den enhed. Vi bruger ikke den fulde adresse, og vi viser den ikke til nogen, med én undtagelse. Hvis vores medarbejdere bekræfter et formodet seksuelt billede af et barn, gemmer vi de IP-adresser, vi har for den konto, til politiet. Hvis en udelukket konto har brugt den samme omkodede adresse inden for de seneste 30 dage, ser en moderator på den nye konto. Vi blokerer ingen på grund af det, for skoler og familier deler forbindelser.
- Hvordan appen virker for dig: Vi gemmer en note, hver gang appen beder vores servere om noget. Den siger, hvilken slags anmodning det var, om den lykkedes, dens fejlkode, og hvor lang tid den tog. Den siger også, hvilken side du var på, appens version og, hvis du er logget ind, din kontos id. Den siger aldrig, hvad du sendte, eller hvad du så. Kun ejeren og administratorer kan se noterne, og vi logger hver gang, nogen ser på én persons anmodninger. Vi sletter noterne efter 30 dage.
- Andre mennesker: rapporter om dig eller dit indhold og, i et klasserum, det, din lærer tilføjer.
- Myndigheder: påbud og anmodninger, de sender os.
- Vores medarbejdere: korte noter, de skriver til hinanden på din konto. Det er for eksempel, hvad du spurgte supporten om, eller hvad en moderator har kontrolleret. Noterne indeholder fakta og er aldrig offentlige. Du kan bede om at se dem.

Dit bruger-id. Hver konto får et tilfældigt, permanent id, der forbinder alt, hvad du laver på {{productName}}. Intet andet medlem ser det nogensinde. Vores medarbejdere kan se det, så de kan finde den rigtige konto. Du finder det i dine egne datadownloads.

Det, vi aldrig indsamler:

- dit juridiske navn;
- din præcise placering;
- dine kontakter;
- nogen selfie.

Diplomer viser dit pseudonym eller brugernavn. En lærer kan udskrive klassens diplomer med rigtige navne. Læreren skriver navnene ind ved udskrivningen, og vi gemmer dem ikke.

De eneste identitetsdokumenter, vi nogensinde har, er aldersbeviser, der er sendt til os til kontrol ved et menneske. Vi sletter dem, så snart vi har afgjort sagen (se »Aldersbevis« nedenfor).

Det, du skal give os. For at oprette en konto har vi brug for din e-mailadresse, en adgangskode eller et link til at logge ind og din fødselsdato. Hvis du er for ung til selv at give samtykke i dit land, har vi også brug for din forælders eller værges samtykke. Uden det kan vi ikke åbne en konto til dig. Alt andet bestemmer du selv.

Alderskontrol i Storbritannien, Australien og Brasilien. Hvis du bliver medlem fra et af disse lande, skal du også igennem en alderskontrol hos Didit.

## 3. Hvorfor vi bruger det

**Kort fortalt**

- For at drive din konto og vise dit arbejde til læserne.
- For at holde folk sikre med alderskontrol, samtykke fra forældre og moderering, som kan omfatte kontrol af billeder.
- Vi bruger dine data for at give dig den tjeneste, du har tilmeldt dig, fordi loven kræver det, eller for at holde {{productName}} sikkert. Nogle få valgfrie ekstra funktioner kræver dit samtykke. Hver brug og grunden til den står nedenfor.

**Hele teksten**

Loven siger, at vi skal have en gyldig grund, et »retsgrundlag«, til hver måde, vi bruger dine data på. Det er disse grunde, vi bruger:

- Kontrakt: Vi har brug for dataene for at give dig det, du har tilmeldt dig.
- Retlig forpligtelse: En lov siger, at vi skal bruge dataene.
- Samtykke: Du, eller din forælder eller værge, har sagt ja.
- Legitim interesse: Vi har en god grund til at bruge dataene, og dine rettigheder vejer ikke tungere. Du kan gøre indsigelse.
- Vitale interesser: Vi skal beskytte nogens liv eller sikkerhed.

Her er hver brug og grunden til den.

Drive din konto og vise dit arbejde. Det omfatter:

- at oprette din konto og give dig gratis Pro, hvis du har det;
- at vise dine fortællinger, kommentarer og indlæg til de læsere, dine indstillinger tillader;
- beskeder, notifikationer, dit bibliotek og dine indstillinger.

Retsgrundlag: kontrakten mellem os. Det er de ting, du tilmeldte dig, da du accepterede vilkårene (GDPR art. 6, stk. 1, litra b). Hvis du er for ung til selv at give samtykke i dit land, skal din forælder eller værge også sige ja.

Din fødselsdato. Vi bruger den til at anvende aldersreglerne på den rigtige dag. Reglerne afgør, hvilke fortællinger du kan se, og hvornår beskyttelsen af personer under 18 gælder. Hvor dit land kræver det, afgør de også, om en forælder eller værge skal sige ja. Vi beder om hele datoen, fordi et årstal alene ikke kan fortælle os den præcise dag, du fylder 13, 16 eller 18.

Retsgrundlag: kontrakten med dig (GDPR art. 6, stk. 1, litra b) og vores retlige forpligtelser til at beskytte mindreårige (GDPR art. 6, stk. 1, litra c; DSA art. 28).

Kontrol af din alder. Loven kræver en egentlig alderskontrol i Storbritannien, Australien og Brasilien. Hvis du bliver medlem fra et af disse lande, kontrollerer Didit din alder. Vi gemmer resultatet, hvordan kontrollen blev lavet og hvornår. I andre lande er der ingen selfie. Vi bruger den fødselsdato, du angiver. Hvis vi har god grund til at tro, at den er falsk, beder vi dig om et aldersbevis (vilkårene, afsnit 2).

Retsgrundlag: vores retlige forpligtelse i de lande. For skønnet ud fra en selfie er det dit udtrykkelige samtykke på Didits skærm (GDPR art. 9, stk. 2, litra a).

Aldersbevis. Nogle gange er vi nødt til at kontrollere din alder manuelt. Det kan for eksempel være, at en alderskontrol ikke passer med den fødselsdato, du har angivet. Eller vi kan have god grund til at tro, at en fødselsdato er falsk. Så åbner vi en supportsag og beder dig om et aldersbevis. Indtil vi har afgjort sagen, kan du kun læse.

Vi beder også om et aldersbevis, hvis du fortæller os, at din fødselsdato er forkert, datoen på din konto siger, at du er under 18, og den rigtige dato gør dig ældre. Mens vi kontrollerer det, kan du bruge din konto som før.

Du kan sende et pas, et id-kort eller en fødselsattest. Ethvert officielt dokument, der viser din fødselsdato, er godt nok, for ikke alle på din alder har et id-kort. Send hele dokumentet, uden at noget er tildækket eller skåret af, så vi kan se, at det er ægte.

Hvis du ikke har noget dokument, kan en forælder eller værge hjælpe. Du giver os deres e-mailadresse, og vi sender dem et privat link. De sender deres egen legitimation og din fødselsattest. Vi bruger kun begge dele til at bekræfte din alder, og at de er din forælder eller værge. Reglerne om sletning nedenfor gælder også for deres filer.

Et menneske på vores team kontrollerer det. Vi ser kun på din fødselsdato, og om dokumentet er ægte. Vi kopierer intet andet fra det, og vi bruger det kun til at bekræfte din alder. Vi sletter filen, så snart vi har afgjort sagen, senest inden for 30 dage. Vi gemmer kun resultatet, datoen, og hvem der afgjorde det.

Hvis vi retter din fødselsdato, gemmer vi den nye dato på din konto. Vores medarbejderlog gemmer den gamle og den nye dato i 3 år.

Retsgrundlag: vores retlige forpligtelse til at beskytte mindreårige (GDPR art. 6, stk. 1, litra c; DSA art. 28) og kontrakten med dig (GDPR art. 6, stk. 1, litra b).

Medlemmer, der kom til før 12. december 2026. Næste gang du logger ind, beder vi om din fulde fødselsdato. Vi beder dig også bekræfte din e-mailadresse, hvis du ikke har gjort det. Vi gemmer året og måneden ved siden af den fulde dato, fordi nogle af vores aldersregler kun læser dem.

Samtykke fra en forælder eller værge, når du er for ung til selv at give samtykke i dit land. Vi beder om det, registrerer det og kontrollerer en forælders anmodning op mod det. Retsgrundlag: Loven kræver, at vi får det, og at vi kan vise, at vi har fået det.

Foreslå skribenter til andre læsere. Vi viser dit brugernavn eller pseudonym, din avatar og dine publicerede fortællinger i lister som Nye skribenter på vej frem og Skribenter at følge. Det gør vi kun, mens »Foreslå mig og mine fortællinger til andre« er slået til under Indstillinger › Privatliv. Det er slået til fra starten for voksne og slået fra for alle under 18.

Hvis du er for ung til selv at give samtykke i dit land, skal din forælder eller værge også sige ja. Det er adskilt fra samtykket til kontoen, og de kan trække det tilbage når som helst.

Retsgrundlag: for voksne vores legitime interesse i at hjælpe læsere med at finde skribenter. Du kan slå det fra når som helst. For medlemmer under 18 dit samtykke, fordi du selv slår det til. Hvis du er for ung til selv at give samtykke i dit land, også din forælders eller værges samtykke.

Holde folk sikre. Vi læser rapporter, modererer, giver advarsler, lukker konti midlertidigt, sender begrundelser og behandler klager. Vi kontrollerer også billeder, når de bliver uploadet, mens den kontrol er slået til. Retsgrundlag: vores retlige forpligtelser efter EU's regler for platforme. Det er også vores legitime interesse i at holde {{productName}} sikkert, især for unge.

Beskytte nogen, der er i fare. Hvis nogens liv eller sikkerhed er i fare, kan vi dele det, der er nødvendigt, med politiet eller alarmberedskabet. Retsgrundlag: vores retlige forpligtelse til at anmelde trusler mod liv eller sikkerhed og beskyttelse af nogens vitale interesser.

IP-adresser til politiet. Hvis vores medarbejdere bekræfter et formodet seksuelt billede af et barn, gemmer vi de IP-adresser, vi har for den konto, så politiet kan finde den, der brugte dem. Retsgrundlag: vores legitime interesse i at beskytte børn.

Konti, der er lukket ved en udelukkelse. Vi skjuler kontoen og alt i den for alle undtagen vores medarbejdere. Vi beholder den som bevis i 12 måneder, så vi kan besvare en klage. Vi beholder også en omkodet form af e-mailadressen, så den ikke kan bruges til at blive medlem igen, så længe udelukkelsen varer.

Når vi lukker din konto, sender vi dig en e-mail med et link til en kopi af dine data, med dine fortællinger i. Du behøver ikke at bede om det. Af det, du har lavet, udelader vi kun det, der er ulovligt at dele. Vi fortæller dig, hvad vi har udeladt og hvorfor. Kopien indeholder heller ikke oplysninger om andre personer, vores interne noter eller visse data om sikkerhed og tryghed. De mangler i alle downloads af data. Hvis loven eller en politisag tvinger os til at vente, sender vi kopien senere. Hvis du aldrig har bekræftet din e-mailadresse, så skriv til os fra den adresse, og vi sender dig linket. Linket virker i op til 7 dage. Hvis det ikke længere virker, så bed os om et nyt. Retsgrundlag for kopien: vores kontrakt med dig, vilkårene.

Vi sletter dine fortællinger, kommentarer, forumindlæg, beskeder og din profil 12 måneder efter at udelukkelsen begyndte. Vi sender dig en e-mail 30 dage før. Afsnit 5 nævner to tilfælde, hvor vi sletter det efter 30 dage. Hvis du beder os slette det før, sender vi dig kopien først og sletter det inden for en måned efter din anmodning. Når vi har slettet det, kan vi ikke hente det tilbage, heller ikke hvis du får medhold i en klage. Vi beholder udelukkelsen, sagen om den og den omkodede e-mailadresse i længere tid. Vi beholder også de optegnelser, som afsnit 5 nævner med deres egen frist. Hvis loven tvinger os til at beholde noget længere, beholder vi kun det.

Hvis vi ophæver udelukkelsen, sletter vi den omkodede adresse, og du kan slette kontoen. Du kan gøre indsigelse mod det, vi beholder. Så ser et menneske på dine grunde og svarer dig. Retsgrundlag for det, vi beholder: vores legitime interesse i at holde udelukkede personer ude og i at kunne vise, hvorfor vi lukkede kontoen.

Påbud fra myndigheder. Vi efterkommer påbud om fjernelse og andre påbud og beholder fjernet indhold, sådan som loven kræver. Retsgrundlag: retlig forpligtelse.

Sikkerhed og beskyttelse mod spam. Omkodede IP-adresser, IP-adressen for hvert log-in, grænser for log-in og grænser mod spam. Retsgrundlag: vores legitime interesse i at holde konti og {{productName}} sikre.

Holde appen kørende. Registreringen af appens anmodninger (ovenfor), så vi kan finde og rette fejl og spore et problem, du fortæller os om. Retsgrundlag: vores legitime interesse i en app, der virker.

Dit land. Vi spørger ikke om det. Vi aflæser det af din forbindelse, når du opretter din konto, og vi aflæser aldrig din præcise placering. Det bestemmer de aldersgrænser, der gælder for dig: alderen for at blive medlem og den alder, under hvilken en forælder eller værge skal sige ja. Vi bruger det også til at skjule fortællinger, der ikke er tilgængelige, hvor du er. Og vi tæller læsninger, likes, kommentarer og medlemmer pr. land som samlede tal.

Retsgrundlag: vores retlige forpligtelse til at anvende aldersreglerne, hvor du bor. For de andre formål er det vores legitime interesse i at respektere ophavsretten og vise, hvad der er populært i hvert land.

Din provins eller delstat, kun i Canada og USA. Nogle provinser og delstater har deres egne aldersregler (se »Aldersgrænser i hvert land«). Når du opretter din konto der, aflæser vi din provins eller delstat af din forbindelse, så de rigtige aldersgrænser gælder. Vi aflæser aldrig din præcise placering. Vi gemmer den kun, hvis stedet har sine egne aldersregler, og vi bruger den ikke til andet.

Nogle gange kan vi ikke se, hvilken provins eller delstat du er i. Så gælder de strengeste aldersgrænser i det land:

- i Canada skal en forælder eller værge sige ja, hvis du er under 14;
- i USA kan du ikke blive medlem, hvis du er under 14. En forælder eller værge skal sige ja, hvis du er under 18.

Hvis vi tog fejl, så skriv til os, og vi retter det. Retsgrundlag: vores legitime interesse i at følge alderslovene på det sted, hvor du bor, og i at beskytte mindreårige.

Svare dig. Vi svarer på supporthenvendelser og anmodninger om data. Retsgrundlag for support: kontrakten mellem os (GDPR art. 6, stk. 1, litra b). Retsgrundlag for anmodninger om data: vores retlige forpligtelse til at svare på anmodninger om dine data.

Lærermærker og diplomer. Vi kontrollerer, at du underviser, og udskriver diplomer med dit pseudonym eller brugernavn. Retsgrundlag: dit samtykke for Lærermærket; kontrakten med dig for diplomer (GDPR art. 6, stk. 1, litra b).

Beholde forumindlæg, efter at en konto er slettet. For at samtalerne stadig giver mening, bliver indlæg stående under »Slettet konto«. Retsgrundlag: vores legitime interesse i, at diskussioner kan læses. Du kan bede os fjerne personoplysninger i dem.

Beholde optegnelser i tilfælde af en tvist. Vi beholder rapporter og afgørelser i en begrænset periode, efter at de er afsluttet. Retsgrundlag: vores legitime interesse i at kunne vise, hvad der skete, hvis en afgørelse bliver anfægtet.

Tælle, hvad der virker. Vi tæller disse ting som samlede tal, uden cookies og uden at spore nogen:

- publicerede værker, kapitler og kommentarer;
- læsninger og færdiglæste kapitler;
- nye konti, aktive medlemmer og læsere, der kommer igen;
- skribenter, der føjer ord til deres kapitler, og hvor mange ord de tilføjer tilsammen;
- minutter i appen og minutter med læsning.

For at tælle aktive medlemmer gemmer vi én dato pr. medlem: den seneste dag, du brugte appen. Hver ny dag erstatter den gamle, så datoen bliver aldrig til en liste over dage eller sider. Vi sletter datoen 35 dage efter dit seneste besøg.

For at tælle skribenter og ord bruger vi alle medlemmers skrivedage. Vi gemmer kun de samlede tal, og de viser aldrig, hvem der skrev. Vi kan vise en måneds samlede tal på vores sider, men kun når mindst fem medlemmer skrev den måned.

Vi tæller også, hvor mange medlemmer hvert land har. Vi kan vise det samlede tal på vores sider, kun for lande med fem medlemmer eller flere. Tallet omfatter medlemmer i alle aldre og viser aldrig nogens navn eller alder.

Retsgrundlag: vores legitime interesse i at vide, hvordan det går {{productName}}, og i at vise det.

Slette konti, som ingen bruger. Til det gemmer vi en anden dato, adskilt fra den ovenfor: den seneste dag, du loggede ind eller brugte appen. Hver ny dag erstatter den gamle. Vi beholder denne dato, så længe du har en konto. Så længe ingen bruger en konto, sker dette:

- vi sender en påmindelse på e-mail én gang om året og hver 3. måned i det femte år;
- efter 5 år skriver vi til dig på e-mail, at kontoen bliver nedlagt om 30 dage;
- den dag, den bliver nedlagt, sender vi en e-mail med et link til at downloade en kopi af dine data. Linket virker i 14 dage fra den dag, og du skal logge ind for at bruge det;
- derefter sletter vi kontoen og alt i den på samme måde, som når du selv sletter den.

Hvis du vil beholde kontoen, så log ind og brug webstedet når som helst inden da. Det er ikke nok kun at downloade kopien. Retsgrundlag: Vi opbevarer kun personoplysninger, så længe der er brug for dem (GDPR art. 5, stk. 1, litra e).

Fortællingsarkivet. Når vi sletter en konto, der ikke bliver brugt, beholder vi dens fortællinger, kapitler og Story Atlas (ikke billeder) i et privat arkiv i 5 år mere. Det gør vi, så skribenten kan få dem tilbage. Ingen læser arkivet, heller ikke vores team. Intet bliver arkiveret, når du selv sletter din konto.

Sammen med de fortællinger, vi beholder, gemmer vi det, der lader os genkende skribenten: fødselsåret, pseudonymet og brugernavnet. Vi gemmer også en omkodet form af e-mailadressen (en hash), aldrig selve adressen.

For at få fortællingerne tilbage åbner du en ny konto med den samme e-mailadresse og bekræfter den. Derefter angiver du fødselsåret og enten pseudonymet, brugernavnet eller titlen på en fortælling. Tre forkerte forsøg låser formularen i et døgn.

Vi sletter arkivet efter 5 år. Vi sletter det før, hvis fortællingerne bliver hentet tilbage, hvis du beder os om det, eller hvis {{productName}} lukker. Retsgrundlag for arkivet: vores og skribentens legitime interesse i ikke at miste deres arbejde (GDPR art. 6, stk. 1, litra f). Du kan gøre indsigelse når som helst.

Forslag ud fra det, du læser. Når du læser en fortælling færdig, kan den tælle med i »Fortællinger, der ligner«. Den liste viser fortællinger, som mindst 5 af de samme læsere har læst færdig. Den bruger samlede tal uden navne. Siden Læs viser også »Fordi du har læst« ud fra de fortællinger, du har læst færdig. Det er slået til for voksne og slået fra for alle under 18. Du kan slå det fra eller til under Indstillinger › Privatliv. Retsgrundlag: vores legitime interesse. For medlemmer under 18 er det deres eget valg at slå det til.

Din tidszone og dine læsedage. Vi bruger din tidszone til stille timer, påmindelser, tidspunkterne i dine e-mails og dit læsediagram. Vi bruger den ikke til andet. Hvis vi ikke kender den, bruger vi dit lands vigtigste tidszone. Hvis du beder os tælle dine læsedage, med eller uden dage i træk, gemmer vi også de minutter, du læser hver dag, dit daglige mål og tidspunktet for din påmindelse. Intet andet medlem kan se dem. Retsgrundlag: kontrakten med dig. For de stille timer, der beskytter medlemmer under 18, er det vores legitime interesse i at lade dem hvile om natten.

Dine skrivedage. Vi viser dig, hvilke dage du skrev, og hvor langt du er nået i din skrivemåned. Retsgrundlag: aftalen med dig.

Skriver lige nu. Din avatar kan blive vist i rækken »skriver lige nu« på forsiden, hvis:

- du er 18 år eller derover;
- din profil er åben for alle;
- du har gemt eller publiceret et kapitel inden for de seneste 7 dage.

Hvert ansigt linker til en profil. Rækken viser aldrig, hvad nogen skriver, og tallet ved siden af er et samlet tal. Når ingen har skrevet, bliver rækken ikke vist. Personer, du har blokeret, ser dig aldrig der. Vi viser aldrig nogen under 18.

Det er slået til for voksne. Du kan slå det fra når som helst under Indstillinger › Privatliv (»Vis mig i Skriver lige nu«). Vi gemmer intet nyt til det ud over det valg. Retsgrundlag: vores legitime interesse i at vise, at virkelige mennesker skriver her. Du kan gøre indsigelse ved at slå det fra.

Adgangsnøgler. En adgangsnøgle lader dig logge ind med dit fingeraftryk, dit ansigt eller din skærmlås i stedet for en adgangskode. Hvis du tilføjer en, gemmer vi kun dens offentlige nøgle og et navn til den. Den offentlige nøgle er en kode, der lader os kontrollere, at det er dig, og den kan ikke bruges til at logge ind. Navnet gør, at du kan kende dine adgangsnøgler fra hinanden. Dit fingeraftryk, dit ansigt eller din skærmlås forlader aldrig din enhed.

Links og koder til at logge ind. Hvis du logger ind med et link eller en kode, sender vi det til din kontos e-mailadresse gennem Brevo. Det virker én gang og udløber efter en time.

Hvor vi bygger på en legitim interesse, kan du gøre indsigelse, som forklaret under »Dine rettigheder«.

Trække samtykket tilbage. Vi bygger kun på dit samtykke ved valgfrie ekstra funktioner. Du kan trække det tilbage når som helst ved at skrive til {{privacyEmail}} eller via Kontakt os. Det, vi gjorde, før du trak det tilbage, er stadig lovligt. Hvis du vil have os til at holde op med at bruge dine data til at drive din konto, så slet din konto.

Når du er for ung til selv at give samtykke i dit land. Det sted, hvor du bor, bestemmer, fra hvilken alder du selv kan give samtykke til brugen af dine data. Den er 16 i Rumænien. »Aldersgrænser i hvert land« viser de andre lande. Er du yngre end det, skal en forælder eller værge også sige ja. Vi sender dem et link på e-mail. Indtil de siger ja, kan du kun læse. En forælder eller værge kan trække sit samtykke tilbage når som helst. Så kan du kun læse, og vi fortæller jer begge, hvad der sker derefter.

Beskyttelse af personer under 18. Hvis du er under 18, begynder dine indstillinger med de mest private valg. Voksne kan aldrig skrive til nogen under 16. Hvis du er 16 eller 17, er beskeder fra voksne slået fra, medmindre du slår dem til, og det kan kun du gøre. Intet på {{productName}} fortæller en voksen, hvor gammel du er. Du får ingen e-mails med markedsføring, og der er stille timer for notifikationer.

Automatiske afgørelser. Vi lader aldrig en computer alene træffe en afgørelse om dig, der har retsvirkning eller på lignende måde påvirker dig alvorligt. Nogle ting er delvist automatiske, og der er altid et menneske at få fat i:

- Alderskontrollen. Didits skøn ud fra en selfie afgør, hvilken aldersgruppe du er i. Hvis resultatet er forkert, kan du bede en af vores medarbejdere kontrollere din alder. De kan bede dig om et aldersbevis.

Det, vi aldrig gør. Vi sælger ikke dine data. Vi bruger dem ikke til at vælge annoncer, for nogen. Kun »Fordi du har læst« laver forslag til dig ud fra de fortællinger, du har læst færdig. »Fortællinger, der ligner« bruger kun samlede tal uden navne. Én indstilling stopper begge fra at bruge de fortællinger, du læser færdig (se »Forslag ud fra det, du læser«).

## 4. Hvem ellers ser dem

**Kort fortalt**

- Didit, til alderskontrollen.
- De virksomheder, der hoster {{productName}} og sender vores e-mails, hver med en kontrakt med os. De fleste er i EU.
- Vi bruger ikke dine data til at vælge annoncer.

**Hele teksten**

Andre på {{productName}}. De læsere, som dine indstillinger og aldersgrænser tillader, ser det, du publicerer, under dit pseudonym eller brugernavn. De personer, du skriver til, ser dine beskeder. Medlemmer af et rum eller en klasse ser det, du skriver i det rum, og din lærer ser det, du deler med klassen. Hvis du er voksen og ikke har slået det fra, kan besøgende se, at du skriver lige nu (afsnit 3). De ser aldrig, hvad du skriver der.

Skribenter ser kun deres læsere som samlede tal. Under fem læsere ser de »færre end 5«. Ingen andre ser din e-mailadresse, din alder, din fødselsdato eller resultatet af din alderskontrol.

Søgemaskiner og AI-værktøjer. Søgemaskiner og AI-værktøjer, for eksempel AI-søgning, kan åbne to ting, så folk kan finde dem:

- forsiderne til publicerede fortællinger (titel, pseudonym, bagsidetekst og emneord);
- profiler for medlemmer på 18 år og derover.

De virksomheder gemmer og bruger det, de læser, efter deres egne regler. De kan ikke åbne teksten i dine kapitler, profiler for medlemmer under 18, dine beskeder eller dine læselister. Vi giver aldrig det, du skriver, til nogen, så de kan træne AI. Retsgrundlag: vores legitime interesse i at hjælpe læsere med at finde fortællinger og skribenter (GDPR art. 6, stk. 1, litra f).

Vores medarbejdere. Kun medarbejdere, der har brug for dine data i deres arbejde, kan se dem. Vi logger det, når de åbner noget følsomt, for eksempel din fulde e-mailadresse, en rapporteret besked, et tilbageholdt billede eller dit aldersbevis. De læser kun private beskeder, når beskederne er en del af en rapport, eller loven kræver det. Når et menneske kontrollerer din alder, ser den medarbejder din fødselsdato og det aldersbevis, du sender. Det gør ingen andre på vores team.

Virksomheder, der arbejder for os. Disse virksomheder behandler data efter vores instrukser under en kontrakt, der beskytter dem (en databehandleraftale). Kun Didit bruger også nogle data til sit eget formål, og linjen om Didit nedenfor siger hvilket:

- Didit (alderskontrol). Vores kontrakt er med Didit Identity, Inc., en virksomhed i USA. Selve kontrollen foregår i EU (Irland) og bliver gemt der. Didit behandler selfien for at kontrollere din alder og beholder kun det, vores kontrakt med dem tillader. Didit bruger også nogle data fra kontrollerne til at forebygge svindel, i en form, der skjuler, hvem du er. Den brug er Didit ansvarlig for, ikke vi.
- Supabase (vores database, log-in og lagring af filer), i EU (Irland).
- Cloudflare (hosting af webstedet gennem Cloudflare Pages), en amerikansk virksomhed, der er omfattet af EU–U.S. Data Privacy Framework.
- Brevo (sender vores e-mails), i EU.
- Google Workspace (vores e-mailindbakke). Google får de e-mails, du sender os. Google er omfattet af EU–U.S. Data Privacy Framework.

- Cloudflare Workers AI (smart søgning). Når du søger, laver Cloudflare dine søgeord om til tal. Det samme sker med fortællingernes offentlige titler, bagsidetekster og emneord. Så kan vi finde fortællinger, der betyder det samme, også når ordene er forskellige eller stavet forkert. Cloudflare gør det kun for os, gemmer intet og træner aldrig på det. Til søgningen sender vi aldrig kapiteltekst, private beskeder eller noget om dig. Cloudflare er omfattet af EU–U.S. Data Privacy Framework.
- Cloudflare Workers AI (oversættelse af rapporter). Når vores moderatorer ikke kan læse sproget i en rapport, kan de få teksten oversat af en maskine. Cloudflare får den rapporterede tekst, bemærkningerne fra dem, der rapporterede den, og en eventuel klage. Hvis en privat besked bliver rapporteret, får Cloudflare også op til fem beskeder før den. Vi tilføjer ikke brugernavne, men teksten kan indeholde navne, som folk har skrevet. Cloudflare gør det kun for os og træner aldrig på teksten. Cloudflare gemmer ikke teksten, medmindre loven eller virksomhedens egne vilkår kræver det. Det er altid et menneske, der træffer afgørelsen. Cloudflare er omfattet af EU–U.S. Data Privacy Framework.

Tjenester, du vælger at bruge. Når du logger ind med Google, Microsoft eller Discord, får den virksomhed data efter sine egne privatlivsregler. Intet bliver hentet fra dem, før du trykker på deres knap.

Skoler. Hvis du er i et klasserum, får skolen de oplysninger, læreren behandler for klassen, for eksempel karakterer og feedback.

Din forælder eller værge. Hvis du er for ung til selv at give samtykke i dit land, får de anmodningen om samtykke og kan bede om dine data på dine vegne.

Myndigheder. Vi deler kun data med myndigheder, når loven kræver det, eller når nogens liv eller sikkerhed er i fare. Det kan være politiet, anklagere, domstole, PTS (hedder Digitaliseringsmyndigheten fra 1. januar 2027), IMY eller andre.

Rådgivere. Vores advokater og revisorer, når de har brug for det for at rådgive os, med tavshedspligt.

Data uden for EU. De fleste af dine data bliver i EU. Cloudflare er omfattet af EU–U.S. Data Privacy Framework, et sæt regler for databeskyttelse, som amerikanske virksomheder tilslutter sig. Vi sender kun data ud af EU i to tilfælde:

- Europa-Kommissionen har besluttet, at landet beskytter data ordentligt;
- virksomheden har underskrevet Kommissionens standardkontraktbestemmelser, som er faste regler for beskyttelse af data.

Du kan bede os om en kopi af disse garantier på {{privacyEmail}}.

Alderskontrol uden for EU. Didit er en virksomhed i USA, men den kører alderskontrollen i EU (Irland). Nogle få af Didits egne leverandører, for eksempel til e-mail og fejlrapporter, er i USA. Hvor de behandler personoplysninger, bruger Didit EU–U.S. Data Privacy Framework eller Kommissionens standardkontraktbestemmelser.

Annoncer. Vi bruger ikke dine data til at vælge annoncer, for nogen.

## 5. Hvor længe vi gemmer dem

**Kort fortalt**

- Hver slags data har sin egen frist, som står nedenfor. Rapporter bliver gemt i 3 år, efter at de er afsluttet.
- Når du sletter din konto, sletter vi dine data og dine fortællinger, bortset fra det, loven siger, vi skal beholde. Dine forumindlæg bliver stående, vist som »Slettet konto«.
- Hvis ingen bruger en konto i 5 år, sender vi dig en e-mail og nedlægger den 30 dage senere. Vi sletter den på samme måde 14 dage efter det. Dens fortællinger bliver i et privat arkiv i 5 år mere.

**Hele teksten**

Vi gemmer kun data, så længe vi har brug for dem. Derefter sletter vores systemer dem automatisk.

Din konto

- Konto- og profildata: så længe du har en konto. Når du sletter din konto, slår vi den fra med det samme og sletter den for altid efter 14 dage, medmindre du fortryder.
- Indholdet og profilen på en konto, der er lukket ved en udelukkelse: 12 måneder efter at udelukkelsen begyndte (30 dage i de to tilfælde nedenfor) eller inden for en måned, hvis du beder os slette dem. Så længe en klage, en sag eller et påbud fra en myndighed er åben, venter vi med det, som den handler om. Hvis udelukkelsen er ældre end denne version af politikken, begynder de 12 måneder den dag, denne version bliver offentliggjort.
- Udelukkelsen, sagen om den og den omkodede e-mailadresse: 3 år efter at udelukkelsen begyndte, eller efter at vi har afgjort din klage, hvis det er senere. Hvis vi har bekræftet et seksuelt billede af et barn, 5 år. Hvis vi kun lukkede kontoen, fordi du ikke sendte et aldersbevis, 12 måneder. Derefter sletter vi dem.
- Registreringen af, at du accepterede vilkårene og denne politik, med version og dato: Vi beholder den som bevis, efter at din konto er slettet. Vi sletter den, når ingen længere kan rejse et retskrav om den.
- Dit bruger-id bliver aldrig givet til nogen anden, heller ikke efter at din konto er slettet.
- Tilmeldinger, der aldrig bliver færdige: Hvis du ikke bekræfter din e-mail, minder vi dig om det efter 7 dage. Efter 30 dage sletter vi kontoen og alt i den.
- I et land, hvor loven kræver alderskontrollen, sletter vi kontoen og alt i den, hvis ingen kontrol er bestået inden for 14 dage, og du ikke har sendt et aldersbevis. Hvis du har skrevet noget på {{productName}}, sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail. I andre lande: Hvis vi beder om et aldersbevis, fordi vi tror, at din fødselsdato er falsk, og du ikke sender det inden for 14 dage, lukker vi kontoen. Vi sletter den, udelukkelsen og den omkodede e-mailadresse efter 12 måneder. Vi sletter også kontoen og alt i den, hvis en forælder eller værge ikke giver samtykke inden for 14 dage. Også her sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail, hvis du har skrevet noget. Hvis en forælder eller værge siger nej, sletter vi den med det samme.
- For en konto, vi har lukket, sletter vi indholdet og profilen efter 30 dage i to tilfælde. Enten har vi god grund til at tro, at du er under minimumsalderen for at blive medlem i dit land, eller også skal en forælder eller værge sige ja og har ikke gjort det. Vi sender dig kopien først. Det handler ikke om nye konti, der venter på en forælders eller værges svar: For dem gælder de 14 dage ovenfor.
- De 14 dage til alderskontrollen begynder, når du bliver medlem. De begynder forfra, hvis du flytter til et land, hvor loven kræver kontrollen, eller når vi beder dig om et aldersbevis. Hvis en forælder eller værge sender beviset, venter vi, til deres link udløber.
- Hvis du er under minimumsalderen for at blive medlem i dit land, gemmer vi intet af det, du har skrevet.

Alderskontrol

- Dit resultat, metoden og datoen: så længe du har en konto.
- Det midlertidige link mellem din konto og din session hos Didit: slettes, så snart resultatet kommer.
- Hos Didit: Vi sletter kontrollen med dens billede, så snart vi har resultatet. Didit sletter det, der er tilbage, senest efter 30 dage.

Samtykke fra en forælder eller værge

- Registreringen af samtykket: så længe kontoen findes. Den siger, hvem der gav samtykke, hvornår, hvilken e-mail det gik til, og hvilken version af denne politik de så.

Det, du laver

- Fortællinger, kapitler, kommentarer og billeder: indtil du sletter dem, eller indtil din konto bliver slettet. Det, du sletter, bliver fjernet fra vores systemer inden for 30 dage.
- Forumindlæg: De bliver stående, efter at din konto er slettet, vist under »Slettet konto«, indtil en moderator eller rummet fjerner dem.
- Point i en klasse og noten om, hvilke kapitler du åbnede der: slettes 30 dage efter, at klassen er arkiveret, eller når du forlader klassen.
- Private beskeder: slettes, når begge personer har slettet samtalen.
- Kopier i sikkerhedskopier: overskrives inden for 30 dage.

Sikkerhed for mennesker

- Rapporter, også navn og e-mail på den, der rapporterede: 3 år efter at rapporten er afsluttet, derefter slettes de.
- Modereringsafgørelser, begrundelser og klager: 3 år efter at sagen er afsluttet, derefter slettes de.
- Rapporterede private beskeder med op til 20 beskeder før hver af dem: 3 år efter vores afgørelse, derefter slettes de.
- Indhold, der er fjernet efter et påbud om at fjerne terrorindhold: beholdes i 6 måneder, som loven kræver, medmindre en myndighed beder om længere tid.
- Indhold i en åben retssag: beholdes, indtil sagen slutter.
- Beviser, der er gemt til politiet i en sag om børns sikkerhed: så længe politiet eller en domstol har brug for dem til sagen. Derefter sletter vi dem.
- Noter, vores medarbejdere skriver på din konto: 3 år fra, at hver note blev skrevet. Vi beholder registreringen af, hvad vores medarbejdere gjorde, i lige så lang tid.
- Et formodet seksuelt billede af et barn: Vi sletter selve billedet med det samme og beholder det aldrig. Vi beholder beviserne i 5 år. Beviserne er sagen, kontoen, og hvornår billedet blev uploadet og fundet. De omfatter også filens fingeraftryk (en SHA-256-hash, en kode, der er regnet ud fra filen) og en moderators korte beskrivelse til politiet. Vi beholder dem kun længere, hvis politiet beder om dem inden for den tid. IP-adresser har deres egen frist, under »Teknisk sikkerhed« nedenfor. Hvis vi senere finder ud af, at billedet ikke viste dette, sletter vi beviserne med det samme sammen med IP-adresserne. Vi beholder dem kun, hvis politiet har bedt om dem. Hvis vi allerede har fortalt det til politiet, fortæller vi dem også, at vores afgørelse var forkert.

Teknisk sikkerhed

- Registreringen af appens anmodninger: 30 dage.
- Den fulde IP-adresse, som Supabase gemmer for et log-in: indtil du logger ud på den enhed. Et formodet seksuelt billede af et barn er undtagelsen (nedenfor).
- Omkodede IP-adresser: slettes efter 30 dage. Et formodet seksuelt billede af et barn er undtagelsen (nedenfor).
- IP-adresser, der er gemt til politiet, når vores medarbejdere bekræfter et formodet seksuelt billede af et barn: Vi beholder disse IP-adresser, fulde og omkodede, i 12 måneder. Vi beholder dem kun længere, hvis politiet beder om dem inden for den tid. Kun medarbejdere, der arbejder med børns sikkerhed, kan se dem.
- Listen over enheder, du er logget ind på: En enhed bliver på den, indtil du logger ud der eller logger ud overalt. Listen forsvinder, når du sletter din konto.

Anmodninger og support

- Dine filer med datadownload: slettes 7 dage efter, at de er klar.
- Registreringer af anmodninger om data: 3 år efter at anmodningen er afsluttet. De siger, hvad der blev bedt om, hvornår, hvordan vi kontrollerede, hvem der bad om det, og hvad vi sendte. De indeholder ikke filerne.
- Supporthenvendelser: 2 år efter at henvendelsen er afsluttet.

Valgfrie ekstra funktioner

- Bevis til Lærermærke: slettes, så snart vi har kontrolleret det. Vi gemmer kun, hvordan du bad om mærket, vores afgørelse, datoen, og hvem der afgjorde det.
- Aldersbevis: slettes, så snart vi har afgjort sagen, senest inden for 30 dage. Vi gemmer kun resultatet, datoen, og hvem der afgjorde det. Hvis en forælder eller værge hjalp, sletter vi deres e-mailadresse og linket inden for 30 dage, efter at linket er brugt eller udløbet.
- Din tidszone: kun den seneste, indtil din konto bliver slettet.
- Dine læsedage: Minutterne for hver dag bliver slettet efter 14 dage. Hvis du slår tællingen fra, sletter vi minutterne, målet og tidspunktet for påmindelsen med det samme.
- Dine skrivedage: 400 dage. Hvis din konto bliver slettet før det, sletter vi dem samtidig.
- Diplomer: slettes, når din konto bliver slettet. Diplomets kode viser så »ikke længere tilgængeligt«.

Optegnelser, loven kræver, at vi beholder

- Fakturaer og regnskabsmateriale, hvis sponsorer eller skoler betaler os: 7 år efter udgangen af det år, de hører til. Det kræver den svenske bogføringslov.

## 6. Dine rettigheder

**Kort fortalt**

- Se dine data, og download en fuld kopi under Indstillinger. Du kan åbne den i andre apps. Du får også dine fortællinger som Word-filer.
- Ret dem, slet dem, eller gør indsigelse mod, hvordan vi bruger dem.
- Klag til IMY, den svenske databeskyttelsesmyndighed, eller til myndigheden, hvor du bor.

**Hele teksten**

Du har disse rettigheder over dine data. Det er gratis at bruge dem.

- Se dine data, og få en kopi. Under Indstillinger kan du downloade alt, du har lagt på {{productName}}, plus dine kontodata og dit bruger-id. Andre apps kan læse filen. Du kan også downloade dine fortællinger som Word-filer, én pr. fortælling eller alle på én gang.
- Tag dine data med et andet sted hen. Den samme download giver dig dine data i en form, du kan flytte til en anden tjeneste.
- Ret dem. Du kan selv ændre det meste under Indstillinger. Spørg os om resten.
- Slet dem. Du kan slette din konto og dens data under Indstillinger, på enhver enhed eller på webstedet. Du kan også slette enkelte fortællinger, kommentarer og indlæg når som helst.
- Begræns, hvordan vi bruger dem, for eksempel mens vi undersøger en klage fra dig.
- Gør indsigelse mod, hvordan vi bruger dem, hvor vi bygger på vores legitime interesse. Så holder vi op, medmindre vi har stærke grunde, som loven anerkender.
- Træk dit samtykke tilbage når som helst. Se »Hvorfor vi bruger det«.
- Bed om, at et menneske ser igen på enhver afgørelse, der er truffet med et automatisk værktøj.

Sådan spørger du. Brug Indstillinger, Kontakt os eller {{privacyEmail}}. Vi svarer inden for en måned. Hvis en anmodning er kompliceret, kan vi have brug for op til to måneder mere. Det fortæller vi dig inden for den første måned.

Hvis du spørger uden for din konto, kontrollerer vi først, at du er den, du siger, du er. Vi sender et link til din kontos e-mailadresse eller beder dig logge ind. Vi sender aldrig dine data til nogen anden adresse.

Hvis du er for ung til selv at give samtykke i dit land. Du kan downloade dine egne data fra din egen konto. En forælder eller værge kan også spørge på dine vegne. Vi kontrollerer dem først op mod registreringen af samtykket.

Klager. Hvis du mener, at vi har gjort noget forkert, så fortæl os det først, hvis du kan. Du kan altid klage til Integritetsskyddsmyndigheten (IMY), den svenske databeskyttelsesmyndighed (imy.se). Du kan også klage til myndigheden, hvor du bor eller arbejder, for eksempel ANSPDCP i Rumænien (dataprotection.ro).

## 7. Cookies og lagring

**Kort fortalt**

- Ingen sporingscookies.
- Vi gemmer kun det, appen har brug for for at virke på din enhed, for eksempel for at holde dig logget ind. Derfor er der ikke noget cookiebanner.

**Hele teksten**

Vi bruger ikke sporingscookies, og vi lader ikke andre spore dig gennem {{productName}}.

Det, vi gemmer på din enhed. Kun det, {{productName}} har brug for for at virke, fordi du har bedt om at bruge det. Intet af det er en cookie. Dit log-in og de svar, du giver, før du åbner visse fortællinger, går til vores servere med hver anmodning, så vi ved, hvad vi skal vise dig. Resten bliver på din enhed, indtil du sender det, eller indtil vi gemmer det på din konto:

- auth-session: holder dig logget ind. Indtil du logger ud.
- interface-language: det sprog, du har valgt. Indtil du ændrer det.
- theme-preference, theme-look-choice og theme-shown-look: lys tilstand eller nattilstand og det udseende, du har valgt, så siden åbner med det. Indtil du ændrer dem.
- high-contrast og less-motion: dine valg om visning. Indtil du ændrer dem.
- tmc-reading-settings: dine læseindstillinger, for eksempel tekststørrelse og skrifttype. Indtil du ændrer dem.
- story-reading-language: den sprogudgave, du har valgt til en fortælling. Indtil du rydder din browsers lager.
- remembered-… (ét element for hver slags sted): hvor du var i en fortælling eller dens Story Atlas, så den åbner der igen. Vi gemmer højst 200 steder af hver slags. Indtil du rydder din browsers lager.
- recent-searches: dine seneste søgninger, som kun bliver vist til dig. Indtil du rydder dem.
- story-list-sort: hvordan du har sorteret en liste med fortællinger. Slettes, når du lukker fanen.
- path-after-sign-up: den side, du skal tilbage til, når du har oprettet en konto. Slettes, når du er tilbage.
- visitor-said-adult: at du har sagt, at du er 18 år eller derover, før du åbnede en 18+-fortælling uden at være logget ind. Indtil du rydder din browsers lager.
- forum-thread-draft:… og writing-drafts: en forumtråd eller et kapitel, du ikke er færdig med at sende. Intet går tabt, hvis forbindelsen ryger. Slettes, når det når frem til os.
- tmc-atlas-visits, atlas-storyline-view og atlas-tree-swipe-seen: hvilke tip til Story Atlas du har set, og den visning, du har valgt. Indtil du rydder din browsers lager.
- website-content:…: den seneste kopi af en side på webstedet, du har åbnet, som bliver vist, hvis siden ikke kan hentes. Indtil en nyere kopi erstatter den.
- reader-counted-chapters, forum-counted-threads og tmc-atlas-visit-counted: at dette besøg allerede har talt et kapitel, en tråd eller et besøg i Story Atlas. Så tæller vi intet to gange. Slettes, når du lukker fanen.
- closed-notices: de meddelelser, du har lukket øverst på siden. Slettes, når du lukker fanen.
- offer-banner-hidden: det tilbud, du har lukket øverst på siden. Indtil du rydder din browsers lager.
- joinPrompt.visit og joinPrompt.notNow: om vi allerede har spurgt, om du vil være medlem, og at du sagde »Ikke nu«. Så spørger vi dig ikke for ofte. Den første slettes, når du lukker fanen. Den anden bliver, indtil du rydder din browsers lager.
- kept-sketch: det, du skrev i den lille editor på forsiden, så det bliver til en kladde på din nye konto. Slettes, når du opretter en konto. Vi bruger det ikke efter 30 dage.
- reading-place-before-sign-in: hvor du var i en fortælling, før du loggede ind, så den kommer i dit bibliotek. Slettes, når du logger ind. Vi bruger det ikke efter en dag.
- social-sign-up-answers: dine svar ved tilmeldingen, også din fødselsdato, mens du er hos Google, Microsoft eller Discord. Slettes, når du kommer tilbage eller lukker fanen.
- visitor-said-mature og visitor-said-historical: at du har sagt ja til at åbne en fortælling med indhold for voksne eller et historisk dokument uden at være logget ind. Slettes, når du lukker fanen.
- finish-account-shown-…: at vi har vist dig siden Gør kontoen færdig under dette besøg. Slettes, når du lukker fanen.
- recipe-ticks:… og cook-view:…: de ingredienser, du har krydset af i en opskrift, og det trin, du er på. Afkrydsningerne bliver, indtil du rydder dem. Vi glemmer trinnet efter 12 timer.
- canva-trip: hvilken fortælling du designer et omslag til, mens du er hos Canva. Slettes, når du lukker fanen.
- staleBuildReloadAt: hvornår siden sidst blev genindlæst for at hente en nyere version af {{productName}}. Slettes, når du lukker fanen.
- staff-…: hvordan vores medarbejdere har indrettet deres egne sider. Kun medarbejdere har dem.

Det, vi ikke gemmer. Ingen reklamecookies, ingen analysecookies og intet, der følger dig på tværs af andre websteder. Vores besøgstal bliver talt uden cookies.

Fordi alt, hvad vi gemmer, er nødvendigt for, at {{productName}} virker, kræver loven ikke, at vi spørger først. Derfor er der ikke noget cookiebanner.

Hvert nyt script eller gemt element bliver kontrolleret, før det tages i brug, så denne liste altid passer.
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
  legal_documents.id, '1.1', 'da', $legal_text$Retningslinjer for fællesskabet$legal_text$,
  $legal_text$## Kort fortalt

- Skriv frit, og behandl mennesker med omtanke.
- En fortælling kan vise alt, hvad en god fortælling har brug for. Den må ikke bruges til at skade virkelige mennesker.
- Hold alle sikre, især alle under 18.
- Læg dit eget arbejde op, sæt en ærlig aldersgrænse på det, og mærk fanfiktion, parodi og hjælp fra AI.
- Rapportér det, der er forkert. Et menneske læser hver rapport.

## Derfor har vi regler

{{productName}} er et sted at skrive, og mørke, mærkelige og smertefulde fortællinger er også velkomne. Folk lægger kun noget op og siger, hvad de tænker, når de føler sig trygge. Derfor giver disse retningslinjer dine fortællinger stor frihed og beder dig om at behandle andre mennesker med omtanke.

De gælder overalt: fortællinger, kapitler, kommentarer, forummer, rum, profiler, brugernavne, billeder og private beskeder. De gælder på samme måde for det, du selv har lavet, og det, der er lavet med AI. De gælder også for medarbejderkonti.

## 1. Fiktion er fri, mennesker er virkelige

**Kort fortalt**

- Fortællinger må udforske vold, grusomhed, sorg, overgreb og forbrydelser.
- En fortælling må ikke seksualisere børn, lære folk at gøre virkelig skade eller rette sig mod virkelige mennesker.

**Hele teksten**

Karakterer kan hade, og fortællere kan gøre forfærdelige ting. Et digt kan handle om fortvivlelse og ikke give nogen trøst. Alt dette er velkomment her, når du giver det en ærlig aldersgrænse og mærkning.

Politiske idéer af enhver slags er også velkomne. Du må diskutere dem, kritisere dem eller vise dem i en fortælling, også gennem karakterer, der tror på dem. Den samme regel gælder for alle sider. Du må ikke bruge en fortælling, et digt eller et indlæg til at sprede had eller skubbe folk i retning af det.

Vi stiller ét spørgsmål til mørkt indhold. Er det der for at fortælle en historie eller for at skade? Indhold er ikke tilladt, uanset aldersgrænse, når det:

- seksualiserer nogen under 18 på nogen måde (afsnit 3);
- giver virkelige, brugbare anvisninger på alvorlig skade. Det er for eksempel at lave våben eller sprængstoffer, metoder til selvmord eller selvskade eller at skjule overgreb;
- hylder eller rekrutterer til terrorgrupper eller voldelige ekstremistiske grupper eller virkelige angreb;
- fremmer ekstremisme for dens egen skyld, uanset fra hvilken side;
- opfordrer til had, diskrimination eller vold mod mennesker for det, de er, også hadforbrydelser;
- angriber, truer eller seksualiserer en virkelig person eller deler personens private oplysninger;
- kun er der for at chokere eller nedværdige, uden en fortælling omkring det.

## 2. Vær god ved andre

**Kort fortalt**

- Tal om teksten, ikke om skribenten.
- Ingen chikane, trusler eller had.

**Hele teksten**

Ærlig feedback hjælper skribenter med at blive bedre. Sig, hvad der virkede, og hvad der ikke gjorde, og vær konkret. Angrib ikke personen.

Ikke tilladt:

- mobning, chikane, fornærmelser eller at få andre til at gå sammen mod nogen;
- trusler af enhver slags, også »vittigheder«, der lyder som trusler;
- had, det vil sige at angribe eller nedgøre mennesker på grund af hudfarve, etnisk oprindelse, nationalitet, religion, handicap, køn, kønsidentitet, seksuel orientering, alder eller et lignende træk;
- at følge efter nogen rundt på {{productName}}, efter at de har blokeret dig, eller at bruge en anden konto til at få fat i dem;
- brugernavne, pseudonymer eller avatarer, der er hadefulde eller seksuelle eller udgiver sig for at være vores medarbejdere eller {{productName}}.

## 3. Hold mennesker sikre

**Kort fortalt**

- Intet seksuelt indhold, der involverer nogen under 18, virkelig eller opdigtet.
- Ingen grooming. Voksne skriver aldrig til nogen under 16.
- Ingens private oplysninger uden deres tilladelse.

**Hele teksten**

{{productName}} har unge læsere og skribenter såvel som voksne. Unges sikkerhed kommer først. Vi tillader aldrig det, der står nedenfor, og vi anmelder det til myndighederne, hvor loven siger det:

- Seksuelt indhold, der involverer nogen under 18, virkelig eller opdigtet, i ord eller billeder. Fortællinger må fortælle om overgreb og tvang, og hvad det gør ved mennesker. Karakterer på 16 eller 17 år kan have forhold, følelser og kys. Fortællingen må sige, at der skete noget mellem dem. Men ingen fortælling må beskrive en seksuel handling, der involverer nogen under 18, heller ikke på en mild måde. Ingen fortælling må vise nogen under 18 på en erotisk måde. Det gælder også fortællinger om overgreb: Sig, at det skete, men beskriv ikke handlingen. Giv en fortælling aldersgrænsen Unge voksne eller Voksne, hvis den handler om overgreb eller tvang eller siger, at der skete noget seksuelt. Tilføj også en indholdsnote.
- Grooming: en voksen, der prøver at opbygge et privat forhold til nogen under 18. Den voksne beder for eksempel om billeder, personlige oplysninger eller hemmeligholdelse eller beder den anden om at gå over til en anden app.
- At dele eller true med at dele nogens intime billeder.
- Virkelige trusler om at skade nogen eller planer om det.

Billeder. Du kan uploade ethvert billede, der ikke viser en virkelig person og aldrig viser nøgenhed eller noget seksuelt. Det gælder også fortællinger med aldersgrænsen Voksne og tegninger.

Private oplysninger. Del ikke nogens adresse, telefonnummer, e-mail, skole, rigtige navn eller fotos uden deres tilladelse. Hvis du er under 18, så hold dine egne væk fra din profil og dine offentlige indlæg.

Beskeder. Voksne kan aldrig skrive til nogen under 16. Hvis du er 16 eller 17, er beskeder fra voksne slået fra, medmindre du slår dem til. Ingen på {{productName}} kan se, hvor gammel du er.

Rum. Rum, der er oprettet af nogen under 16, er kun for personer under 16. Rum, der er oprettet af nogen på 16 år eller derover, er kun for personer på 16 år eller derover. Man kommer kun ind i et klasserum med en invitation, og der er læreren og eleverne sammen.

Selvskade og selvmord. Fortællinger må udforske det med omtanke og den rigtige aldersgrænse. Intet må opfordre til det eller vise, hvordan man gør. Hvis nogen fortæller dig, at de er i fare, så rapportér det, og vi hjælper. Hvis det haster, så ring til det lokale nødnummer (112 i hele EU).

Svindel og ulovlige varer. Prøv ikke at få penge, adgangskoder eller personlige oplysninger ud af folk. Sælg eller reklamér ikke for noget ulovligt, for eksempel stoffer eller våben.

## 4. Dit eget arbejde, ærligt mærket

**Kort fortalt**

- Kopiér ikke andres tekster.
- Fanfiktion, parodi og fiktion om virkelige personer har deres egne regler.
- Sæt aldersgrænsen ud fra den stærkeste del. En aldersgrænse gør aldrig forbudt indhold tilladt.

**Hele teksten**

Læg dit eget arbejde op. Kopiér ikke andres tekster eller billeder, og udgiv dem ikke for dine egne. Korte citater er i orden, hvis du nævner ophavsmanden og kilden. Hvis en fortælling kopierer et udgivet værk, kan læserne rapportere den som »Kopieret fra et udgivet værk«. Hvis vi bekræfter det, tilføjer vi en bemærkning eller fjerner fortællingen.

Fanfiktion og parodi er velkomne, når de er din egen tekst, ikke bliver solgt og ikke kopierer lange passager fra originalen. Mærk dem, og lad ikke, som om de er officielle.

Fiktion om virkelige offentlige personer er tilladt, når den er tydeligt mærket som fiktion. Den må aldrig være seksuel, dele private oplysninger eller rette sig mod privatpersoner.

AI. Sig, om AI har hjulpet: »Ingen AI«, »AI til idéer eller disposition« eller »Delvist skrevet af AI«.

Aldersgrænser. Sæt aldersgrænsen på hver fortælling ud fra dens stærkeste del. Hvis du er i tvivl, så vælg den højeste. Hvis en aldersgrænse er for lav, kan vi hæve den, og vi fortæller dig hvorfor. Vi sænker aldrig din.

- **For alle.** Hvem kan læse den: alle, der er gamle nok til at blive medlem, og den kan bruges i en klasse. Kan indeholde: mild vold og fare, nogle bandeord, romantik uden seksuelle detaljer, triste eller uhyggelige temaer.
- **Unge voksne.** Hvem kan læse og publicere den: 16 år og derover. Kan indeholde: grove bandeord, mere intens vold, sex, der bliver nævnt, men ikke beskrevet, stoffer og alkohol. Den kan også indeholde selvskade, der er behandlet med omtanke, med en indholdsnote, hvor der er brug for det.
- **Voksne.** Hvem kan læse og publicere den: 18 år og derover. Kan indeholde: udførligt beskrevet sex mellem voksne, grafisk vold, genren Erotik (som altid giver Voksne).
- **Aldrig, ved nogen aldersgrænse:** seksuelt indhold, der involverer nogen under 18, virkelige anvisninger på skade, had mod eller chikane af virkelige mennesker, billeder med nøgenhed eller seksuelt indhold.

## 5. Spil fair

Lad ikke, som om du er populær, og snyd ikke. Vi tillader ikke:

- bots eller ekstra konti;
- at bytte læsninger, likes eller følgere;
- at købe eller sælge læsninger, følgere eller konti;
- spam, kædebeskeder eller at følge folk i store mængder;
- at lægge den samme fortælling op mange gange;
- emneord, der ikke passer til en fortælling;
- fortællinger eller indlæg, der kun er lavet for at sende folk til et andet websted.

## 6. Hvis du ser noget forkert

**Kort fortalt**

- Brug Rapportér. Et menneske læser hver rapport.
- Bloker hvem som helst, når som helst.

**Hele teksten**

Alle fortællinger, kapitler, kommentarer, profiler, rum, tråde, indlæg, billeder og beskeder har en Rapportér-knap. Har du ingen konto? Brug den åbne rapportformular. Den tager imod alle slags rapporter, også om ophavsret og et barns sikkerhed. Vi bekræfter, at vi har fået din rapport, og fortæller dig, hvad vi har besluttet.

Du kan blokere hvem som helst fra deres profil eller en samtale. Så kan de ikke skrive til dig, nævne dig eller følge dig. Vi fortæller dem det ikke.

Vi fortæller aldrig den person, du rapporterer, hvem der har rapporteret dem. Du kan rapportere om et barns sikkerhed uden at oplyse dit navn.

Hvis du mener, at nogen har brudt reglerne, så rapportér det. Hæng dem ikke ud med navn, udskam dem ikke, og få ikke andre til at gå sammen mod dem. Rapportér ærligt. Det er også et brud på reglerne at rapportere den samme person igen og igen uden grund, og så kan vi sætte dine rapporter på pause i en periode.

## 7. Hvis du bryder reglerne

**Kort fortalt**

- Et brud på reglerne kan lukke en konto med det samme, uden en advarsel.
- Et brud på loven eller sikkerhedsreglerne gør det altid.
- Ved alt andet giver vi som regel en advarsel først. Efter tre anmærkninger lukker det næste brud kontoen.
- Vi fortæller dig altid hvorfor, og du kan klage.

**Hele teksten**

Lukket med det samme. Dette lukker kontoen med det samme, uden advarsel:

- seksuelt indhold, der involverer et barn, eller grooming;
- terrorindhold;
- virkelige trusler;
- deling af intime billeder;
- en falsk fødselsdato;
- at skjule, hvor du er, når du bliver medlem, for eksempel med en VPN;
- at omgå en alderskontrol, en forælders eller værges samtykke eller en udelukkelse;
- at bruge en andens konto eller identitet;
- at købe eller sælge konti.

Hvis vi først skal undersøge noget, for eksempel en oversættelse, lukker vi kontoen midlertidigt, indtil vi har undersøgt det.

Vi kan fortælle det til politiet.

Advarsler først. Ved resten af disse retningslinjer prøver vi først at forstå, hvad der skete. Vi ser på, hvor alvorligt det er, om det er sket før, hvilken skade det har gjort, og om det ser bevidst ud. Hvis indholdet er i orden, gør vi ingenting.

Hvis det bryder reglerne, kan vi tilføje en mærkning eller en bemærkning, hæve aldersgrænsen eller begrænse, hvem der ser det. Vi kan også fjerne det eller netop den del, der bryder reglerne. Hvert brud er også en anmærkning, og en anmærkning bliver på kontoen i 12 måneder:

1. Første anmærkning: en advarsel, og vi forklarer, hvad du skal ændre.
1. Anden anmærkning: en advarsel og en begrænsning i 7 dage, for eksempel ingen kommentarer eller beskeder.
1. Tredje anmærkning: en advarsel og en midlertidig lukning i 30 dage. Du kan stadig logge ind, læse, klage og downloade dine data, men du kan ikke publicere, kommentere eller sende beskeder.
1. Efter tre anmærkninger lukker det næste brud kontoen. Du må ikke åbne en ny, så længe udelukkelsen varer. Afsnit 15 i vilkårene siger hvor længe.

Et alvorligt brud kan springe trin over.

Vi fortæller dig altid, hvad vi har gjort, hvorfor, og om et automatisk værktøj var involveret. Du kan bede os se på sagen igen inden for seks måneder. Hvor det er muligt, afgør en anden moderator det. Afsnit 8 og 9 i vilkårene har alle detaljer.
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
  legal_documents.id, '1.2', 'da', $legal_text$Kontakt og juridiske oplysninger$legal_text$,
  $legal_text$## Kort fortalt

- Brugere: {{contactEmail}} eller Kontakt os under Indstillinger.
- Myndigheder: ét kontaktpunkt på e-mail eller via rapportformularen.
- Påbud om at fjerne terrorindhold: via rapportformularen; vi efterkommer dem inden for én time.
- Dine data: {{privacyEmail}}.
- Alle kan rapportere ulovligt indhold, med eller uden en konto.

## 1. For brugere

**Kort fortalt**

- Skriv til {{contactEmail}} med et spørgsmål, et problem eller en klage. Et menneske svarer inden for en måned.
- Er du logget ind? Så kan du også bruge Kontakt os under Indstillinger, i Hjælp eller nederst på siden.
- Sprog: rumænsk og engelsk.

**Hele teksten**

Alle, der bruger {{productName}}, kan kontakte os her.

Spørgsmål, problemer eller klager: Skriv til {{contactEmail}}. Du behøver ikke en konto.

Er du logget ind? Brug Kontakt os under Indstillinger, i Hjælp eller nederst på siden. Vi sender dig en e-mail, der bekræfter, at vi har fået beskeden, og giver den et referencenummer. Gem nummeret, hvis du nu skriver igen om det samme.

Et menneske svarer. Vores team læser og besvarer beskeder, ikke kun et automatisk system. Vi svarer inden for en måned, som regel meget hurtigere.

Vil du rapportere indhold? Brug Rapportér-knappen eller den åbne rapportformular, for de når vores moderatorer med det samme.

Sprog: rumænsk og engelsk.

## 2. For myndigheder

**Kort fortalt**

- Kontaktpunkt for nationale myndigheder, Europa-Kommissionen og Det Europæiske Råd for Digitale Tjenester: {{authoritiesEmail}}.
- Sprog: rumænsk, engelsk og svensk.

**Hele teksten**

Dette er vores centrale kontaktpunkt for myndigheder efter forordningen om digitale tjenester (forordning (EU) 2022/2065, artikel 11). Det er for myndighederne i EU-landene (medlemsstaterne), Europa-Kommissionen og Det Europæiske Råd for Digitale Tjenester.

E-mail: {{authoritiesEmail}}. Du kan også bruge vores rapportformular og vælge »Påbud om fjernelse fra en myndighed« for at sende et påbud om fjernelse.

Du kan sende to slags påbud til den samme adresse:

- påbud om at gribe ind over for ulovligt indhold (artikel 9);
- påbud om at give oplysninger (artikel 10).

Vi bekræfter modtagelsen og fortæller dig, hvad vi gjorde og hvornår.

Sprog: rumænsk, engelsk og svensk.

Hvem der driver {{productName}}, og vores postadresse står under »Hvem der driver {{productName}}« på denne side.

## 3. Påbud om at fjerne terrorindhold

**Kort fortalt**

- Send påbud om fjernelse via vores rapportformular. Vælg »Påbud om fjernelse fra en myndighed«.
- Vi efterkommer et påbud om fjernelse inden for én time, efter at vi har modtaget det.
- Sprog: rumænsk, engelsk og svensk.

**Hele teksten**

Dette er vores kontaktpunkt for påbud om fjernelse efter forordning (EU) 2021/784, artikel 15. Den forordning handler om håndtering af udbredelsen af terrorrelateret indhold online.

Sådan sender du et påbud: Brug vores rapportformular, og vælg »Påbud om fjernelse fra en myndighed«. Det kræver ingen konto. Formularen bekræfter modtagelsen med det samme med det tidspunkt, vi modtog det. Hvis formularen ikke er tilgængelig, så skriv til {{authoritiesEmail}}.

Inden for én time. Vi fjerner indholdet inden for én time, efter at vi har modtaget et påbud om fjernelse, eller vi spærrer adgangen til det i alle EU-lande. Der er altid nogen fra vores team på vagt til at gøre det.

Efter fjernelsen beholder vi det fjernede indhold og tilhørende data i seks måneder, som forordningen kræver. Vi fortæller det til den person, der lagde det op, medmindre I beder os lade være.

Sprog: rumænsk, engelsk og svensk.

## 4. Dine personoplysninger

**Kort fortalt**

- Alt om dine data: {{privacyEmail}}.

**Hele teksten**

Skriv til {{privacyEmail}} om alt, der har med dine personoplysninger at gøre. Du kan bede om at se, downloade, rette eller slette dem.

Du kan også gøre det meste selv under Indstillinger eller bruge Kontakt os. Vi svarer inden for en måned.

Med vores størrelse behøver vi ikke at udpege en databeskyttelsesrådgiver. Spørgsmål om dine data sendes til {{privacyEmail}}.

Læs mere i vores privatlivspolitik.

## 5. Rapportér ulovligt indhold

**Kort fortalt**

- Alle kan rapportere indhold via den åbne rapportformular. Du behøver ikke en konto.

**Hele teksten**

Brug den åbne rapportformular, hvis du mener, at indhold er ulovligt eller bryder vores regler. Du behøver ikke en konto. Er du logget ind? Brug Rapportér-knappen ved siden af indholdet.

Ved en rapport om ulovligt indhold beder formularen om:

- det præcise link;
- hvorfor du mener, at det er ulovligt;
- dit navn og din e-mail;
- en erklæring om, at du rapporterer i god tro, det vil sige, at du ærligt mener, at rapporten er sand.

Du behøver ikke at oplyse dit navn ved rapporter om seksuelt misbrug af børn.

Vi bekræfter, at vi har fået din rapport. Et menneske læser den, og vi fortæller dig, hvad vi har besluttet.

Hvis nogen er i fare lige nu, så ring først til det lokale nødnummer (112 i Rumænien og i hele EU). Rapportformularen viser nødnumre og hjælpelinjer i dit land.

Afsnit 7, 8 og 9 i vilkårene forklarer, hvordan vi behandler rapporter.

## 6. Hvem der driver {{productName}}

**Kort fortalt**

- {{operatorName}}, grundlægger, som privatperson.

**Hele teksten**

- Drives af: {{operatorName}}, grundlægger, som privatperson.
- Adresse: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Sverige.
- E-mail: {{contactEmail}} eller Kontakt os.

Intet selskab driver {{productName}} i dag. Hvis et selskab overtager senere, fortæller vi dig det, før det sker. Så kommer dets navn, registreringsnummer, adresse og momsnummer til at stå her.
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
  legal_documents.id, '1.1', 'da', $legal_text$Tilgængelighedserklæring$legal_text$,
  $legal_text$## Kort fortalt

- Vi arbejder for at opfylde WCAG 2.2 på niveau AA, de internationale regler for websteder, som alle kan bruge.
- Ingen udefra har kontrolleret os endnu. Automatiske tilgængelighedstest kører ved hver ændring.
- Fortæl os, hvis noget er svært at bruge, og et menneske svarer.
- Ingen sporingscookies eller sporingsscripts udefra.

## 1. Vores mål

**Kort fortalt**

- Vi arbejder for at opfylde WCAG 2.2 på niveau AA på webstedet og i webappen nu. Appsene får det samme mål, når de kommer.

**Hele teksten**

Vi vil have, at alle kan læse og skrive på {{productName}}. Det gælder også personer, der bruger en skærmlæser, et tastatur, zoom, stemmestyring eller andre hjælpemidler.

Vores mål er Web Content Accessibility Guidelines (WCAG) 2.2 på niveau AA. Denne erklæring dækker {{productName}}s websted og webapp på {{siteUrl}}. {{productName}}s apps er ikke ude endnu. De får det samme mål, og denne erklæring kommer også til at dække dem.

Det gør vi for at nå dertil:

- hver skærm kan bruges med tastaturet alene, med synligt fokus;
- hver knap og hvert felt har et navn, som skærmlæsere kan læse;
- hvert billede har en alternativ tekst (en kort beskrivelse i ord), som skribenter skal tilføje, når de uploader et;
- tekst og knapper opfylder WCAG's krav til farvekontrast, i lys tilstand og nattilstand;
- tekst er rigtig tekst, aldrig et billede af tekst, også titlerne på fortællingernes omslag;
- hver ændring bliver kontrolleret med automatiske tilgængelighedstest, før den bliver offentliggjort.

Loven. EU's tilgængelighedsdirektiv er direktiv (EU) 2019/882. I Rumænien er det lov 232/2022. I Sverige er det lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Reglerne har siden 28. juni 2025 gældt for nogle tjenester, der sælges til forbrugere, for eksempel netbutikker og e-bøger.

Mikrovirksomheder (meget små virksomheder), der leverer tjenester, er undtaget. Én person driver {{productName}} i dag, så lovens regler for tjenester gælder ikke for os endnu. Vi arbejder alligevel for WCAG 2.2 AA. Mange af vores læsere og skribenter er unge, og alle skal kunne være med.

Vi lavede denne erklæring den 31. oktober 2026 og gennemgik den senest den 22. december 2026.

## 2. Hvad vi har testet

**Kort fortalt**

- Ingen udefra har kontrolleret os endnu. Automatiske tilgængelighedstest kører ved hver ændring.

**Hele teksten**

Vi har ikke fået lavet en uafhængig tilgængelighedsrevision endnu. En revision er en fuld kontrol, der bliver lavet af nogen uden for vores team. Vi offentliggør resultaterne her, når vi har dem.

Automatiske tilgængelighedstest (axe) kontrollerer hver ændring, før den bliver offentliggjort. De kontrollerer de vigtigste sider i bredder til telefon, tablet og computer, i lys tilstand og nattilstand, på rumænsk og engelsk.

## 3. Kendte mangler

**Kort fortalt**

- Vi har ikke en fuld liste endnu. Hvis noget er svært at bruge, så fortæl os det, og vi skriver det på listen her.

**Hele teksten**

Vi har ikke en fuld liste endnu. Hvis du støder på en hindring, så fortæl os det. Vi skriver den på listen her med en planlagt dato for, hvornår den er rettet.

Dele, vi ikke styrer helt. Nogle dele af {{productName}} kommer fra andre virksomheder, for eksempel at logge ind med Google, Microsoft eller Discord. Vi vælger tjenester, der tager tilgængelighed alvorligt. Vi sender ethvert problem, du fortæller os om, videre.

Didits side til alderskontrol, som kun bliver brugt, hvor alderskontrollen gælder, kommer også fra en anden virksomhed.

## 4. Fortæl os om en hindring

**Kort fortalt**

- Skriv til {{contactEmail}}, eller brug kontaktformularen under Indstillinger.
- Vi svarer inden for 10 arbejdsdage.

**Hele teksten**

Hvis noget på {{productName}} er svært eller umuligt for dig at bruge, så fortæl os det.

Sådan får du fat i os:

- skriv til {{contactEmail}};
- eller brug Kontakt os under Indstillinger, i Hjælp eller nederst på siden.

Fortæl os, hvilken side eller opgave det gælder, og hvad der skete. Hvis du vil, så fortæl os, hvilken enhed og hvilket hjælpemiddel du bruger. Et menneske læser hver besked. Vi svarer inden for 10 arbejdsdage og fortæller dig, hvad vi gør og hvornår. Hvis vi ikke kan rette det hurtigt, hjælper vi dig med at få indholdet eller løse opgaven på en anden måde.

Hvis du ikke er tilfreds med vores svar, kan du klage til myndigheden, hvor du bor. I Sverige er det PTS (hedder Digitaliseringsmyndigheten fra 1. januar 2027), som kontrollerer onlinetjenesters tilgængelighed. I Rumænien er det ANPC, forbrugermyndigheden. I andre lande kan du spørge din forbrugermyndighed.

## 5. Ingen sporing

**Kort fortalt**

- Vi bruger ingen sporingscookies eller sporingsscripts udefra.
- Hvert nyt script eller gemt element bliver kontrolleret, før det tages i brug.

**Hele teksten**

Vi bruger ingen sporingscookies og ingen sporingsscripts udefra. Det hjælper også tilgængeligheden. Færre scripts betyder hurtigere sider og færre pop op-vinduer i vejen for skærmlæsere og tastaturer.

Der er ikke noget cookiebanner, for vi gemmer kun det, {{productName}} har brug for for at virke, for eksempel for at holde dig logget ind.

Hvert nyt script, hver ny cookie og hvert nyt gemt element bliver kontrolleret automatisk, før det tages i brug. Hvis det ikke står på vores godkendte liste, bliver det ikke taget i brug. Detaljerne står i vores Privatlivspolitik under »Cookies og lagring«.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
