/*
 * Migration: the five legal pages in Norwegian: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-06).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until Norwegian opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages nb, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/669-norwegian-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'nb', $legal_text$Vilkår$legal_text$,
  $legal_text$## Kort sagt

- Dette er avtalen mellom deg og {{operatorName}}, grunnleggeren som driver {{productName}}.
- Oppgi den virkelige fødselsdatoen din når du blir med. Hvis den viser seg å være falsk, stenger vi kontoen.
- Det du skriver, er fortsatt ditt. Du gir oss en snever, gratis tillatelse til å vise det, og den opphører når du sletter det. Vi bruker det aldri til å trene KI.
- Sett ærlige aldersgrenser på fortellingene dine, og følg Retningslinjer for fellesskapet.
- Et menneske leser hver rapport. Vi kan skjule eller begrense innhold eller fjerne en ulovlig del, men vi endrer aldri ordene dine, og vi forteller deg alltid hvorfor.
- Du kan klage på alle avgjørelser, og du beholder alle rettighetene loven gir deg som forbruker.

## Det vi tror på

Skribenter eier det de skriver. På {{productName}} kan alle skrive, bli lest og snakke om fortellinger. Ingen skal måtte gi fra seg det de har laget, bli sporet eller føle seg utrygge for å gjøre det. Disse vilkårene sier hva vi gjør, hva vi aldri gjør, og hva vi ber deg om.

## 1. Denne avtalen

**Kort sagt**

- Disse vilkårene, personvernerklæringen og Retningslinjer for fellesskapet er én avtale.
- Du godtar dem når du oppretter en konto. Besøkende som bare leser, godtar delene om å bruke nettstedet.

**Hele teksten**

Disse vilkårene er avtalen mellom deg og {{operatorName}} («vi», «oss»), som driver {{productName}} som privatperson. Hvis et selskap overtar {{productName}} senere, sier vi fra til deg før det skjer. Da går avtalen over til selskapet på de samme vilkårene. Kontaktopplysningene våre står på kontaktsiden.

Personvernerklæringen og Retningslinjer for fellesskapet er en del av denne avtalen. Noen funksjoner har egne regler, for eksempel en konkurranse eller et klasserom. Vi viser deg de reglene før du bruker funksjonen. De kommer i tillegg til disse vilkårene. De tar aldri fra deg en rettighet som disse vilkårene gir deg.

Hvis du leser {{productName}} uten konto, gjelder punkt 6, 7, 8 og 16 også for deg.

## 2. Hvem som kan bli med

**Kort sagt**

- Hvor gammel du må være for å bli med, avhenger av hvilket land du bor i. Listen «Aldersgrenser i hvert land» under disse vilkårene viser det.
- Vi spør om hele fødselsdatoen din. Den må være riktig. Ingen andre på {{productName}} ser den.
- I Storbritannia, Australia og Brasil kontrollerer Didit også alderen din når du blir med. Vi lagrer bare resultatet.
- Hvis fødselsdatoen din viser seg å være falsk, stenger vi kontoen.
- Hvis du er for ung til å samtykke selv i landet ditt (under 16 år i Romania), må også en forelder eller foresatt si ja.

**Hele teksten**

Alder. Hvor gammel du må være for å bli med, avhenger av hvilket land du bor i. «Aldersgrenser i hvert land», under disse vilkårene, viser alle reglene vi følger. Hvis du ikke er gammel nok til å bli med, kan du ikke opprette en konto, og vi lagrer ingenting av det du skrev inn. Du kan prøve igjen når du er gammel nok.

Landet ditt. Vi spør ikke hvilket land du bor i. Vi leser det av tilkoblingen din når du oppretter kontoen. Deretter bruker vi reglene i det landet for kontoen din. Hvis du flytter, eller hvis vi fikk feil land, kan du si fra via Kontakt oss.

Ikke skjul hvor du er når du oppretter kontoen, for eksempel med en VPN. Hvis du gjør det, kan vi komme til å bruke reglene for feil land. Det er ditt ansvar, ikke vårt. Du må fortsatt følge aldersreglene i landet du bor i. Vi kan stenge kontoen din hvis vi finner ut at du skjulte hvor du var, med en VPN eller på en annen måte.

Utenfor Storbritannia, Australia og Brasil er det fødselsdatoen som forteller oss hvor gammel du er. Beskyttelsen for dem som er under 18 år, i disse vilkårene og i Retningslinjer for fellesskapet, gjelder ut fra datoen du oppgir.

Fødselsdatoen din. Når du blir med, spør vi om hele fødselsdatoen din. Vi bruker den for å følge aldersreglene på riktig dag. Reglene avgjør:

- hvilke fortellinger du kan se;
- når beskyttelsen for dem som er under 18 år, gjelder;
- om en forelder eller foresatt må samtykke, der landet ditt krever det.

Ingen andre på {{productName}} kan se fødselsdatoen din, alderen din eller resultatet av en kontroll. Du kan ikke endre fødselsdatoen selv. Skriv til oss hvis du har gjort en feil. Vi retter den når vi er overbevist om at den nye datoen er riktig.

Fødselsdatoen din må være riktig. En falsk fødselsdato er et brudd på disse vilkårene. Noen ganger har vi god grunn til å tro at en dato er falsk, for eksempel på grunn av:

- en rapport;
- noe du har lagt ut;
- noe du har fortalt oss.

Da kan vi be deg om et aldersbevis, og et menneske i teamet vårt kontrollerer det. Mens vi kontrollerer, kan du bare lese. Vi stenger kontoen hvis datoen var falsk, eller hvis du ikke sender et aldersbevis innen 14 dager. Da gjelder reglene om stenging i punkt 15. Hvis du sender et bevis senere og det viser at datoen var riktig, åpner vi kontoen igjen.

Er du forelder eller foresatt? Hvis du tror at barnet ditt ble med ved å oppgi en falsk fødselsdato, kan du skrive til oss, så gjør vi noe med det.

Alderskontrollen i Storbritannia, Australia og Brasil. Loven i disse landene krever at plattformer kontrollerer alder på en ordentlig måte. Derfor kontrollerer Didit alderen din når du oppretter en konto derfra. Du tar en rask selfie på siden til Didit. Didit anslår alderen din ut fra den.

Vi lagrer bare resultatet (for eksempel «18 år eller eldre»), hvordan kontrollen ble gjort, og når. Vi får aldri bildet. Du kan bare lese til en kontroll er godkjent.

Noen ganger stemmer ikke anslaget med fødselsdatoen du oppga. Vi stenger aldri en konto bare på grunn av anslaget. Vi oppretter en sak hos brukerstøtten og ber deg om et aldersbevis. Send hele dokumentet, ikke en tildekket eller beskåret kopi. Et menneske i teamet vårt kontrollerer det. Personvernerklæringen forklarer dette under «Aldersbevis».

Vi sletter kontoen hvis ingen kontroll er godkjent innen 14 dager og du ikke har sendt et aldersbevis. Hvis du har skrevet noe på {{productName}}, sender vi deg en e-post først og venter minst 7 dager etter den. Vi kan innføre kontrollen i flere land når loven der krever det. Da sier vi først fra til medlemmene der.

De 14 dagene for alderskontrollen begynner når du blir med. De begynner på nytt hvis du flytter til et land der loven krever kontrollen, eller når vi ber deg om et aldersbevis. Hvis det er en forelder eller foresatt som skal sende beviset, venter vi til lenken deres utløper.

Hvis du er for ung til å samtykke selv i landet ditt. I alle land finnes det en alder der en forelder eller foresatt også må si ja hvis du er yngre. Den er 16 år i Romania, 13 år i Storbritannia og 14 år i Québec. Den er 16 år i alle land som ikke står i tabellen vår.

Du gir oss e-postadressen til forelderen eller den foresatte, og vi sender dem en lenke. Du kan bare lese til de har samtykket. Hvis de sier nei, eller ikke svarer innen 14 dager, sletter vi kontoen og opplysningene i den, og vi sier fra til deg. Hvis de ikke svarer og du har skrevet noe på {{productName}}, sender vi deg en e-post først og venter minst 7 dager etter den. Forelderen eller den foresatte godtar disse vilkårene sammen med deg.

Medlemmer som ble med før 12. desember 2026. Neste gang du logger inn, spør vi om hele fødselsdatoen din. Vi ber deg også om å bekrefte e-postadressen hvis du ikke har gjort det. Før begge deler er gjort, kan du lese, men ikke skrive innlegg, kommentarer eller meldinger.

Logge inn med Google, Microsoft eller Discord. Disse tjenestene forteller oss ikke hvor gammel du er. Derfor gjelder fødselsdatoen og, der den brukes, alderskontrollen likevel.

Lærere. Voksne kan be om et lærermerke ved å bekrefte en e-postadresse på en skole eller sende bevis på at de underviser. Teamet vårt kontrollerer beviset og sletter det etterpå. Med merket kan du opprette klasserom. Merket er ikke en bakgrunnssjekk.

## 3. Kontoen din

**Kort sagt**

- Én person, én konto. Hold passordet for deg selv.
- Si fra til oss med en gang hvis noen andre kommer seg inn.
- Teamets kontoer er atskilt og kan ikke brukes som medlemskontoer.

**Hele teksten**

Kontoen din er bare for deg. Ikke del den, selg den eller la noen andre bruke den. Bruk en e-postadresse du har tilgang til, for vi bruker den til å holde kontoen trygg. Hvis du mister tilgangen til adressen, er det ikke sikkert at vi kan gi deg kontoen tilbake.

Pass godt på passordet, og bruk et annet enn på de andre kontoene dine. Hvis du tror at noen andre har kommet seg inn, må du bytte passord, logge ut overalt fra Innstillinger og si fra til oss. Vi holder deg ikke ansvarlig for det noen gjorde etter at du fortalte oss at de hadde kommet seg inn.

Du velger et brukernavn og kan legge til et pseudonym. Begge må følge Retningslinjer for fellesskapet og må ikke gi seg ut for å være noen andre, heller ikke noen i teamet vårt. Brukernavn som slutter på _{{productName}}, tilhører teamet vårt. Du kan bytte pseudonym én gang hver 30. dag.

Du kan ha én konto. Hvis vi har stengt en konto du hadde, fordi du brøt reglene, har du ikke lov til å åpne en ny så lenge utestengelsen varer, med mindre vi samtykker skriftlig. Punkt 15 sier hvor lenge en utestengelse varer.

## 4. Det du skriver, er fortsatt ditt

**Kort sagt**

- Du beholder alle rettigheter til det du skriver.
- Du gir oss en snever, gratis tillatelse til å lagre det og vise det til leserne som innstillingene dine tillater. Den opphører når du sletter verket.
- Vi selger eller bearbeider aldri verkene dine. Vi bruker dem aldri til å trene KI, og vi lar aldri noen andre gjøre det.

**Hele teksten**

Du eier det du skriver. Du beholder opphavsretten til fortellingene, diktene, skuespillene, essayene, kommentarene, innleggene og bildene dine. Du beholder også rettighetene dine som opphaver. Du velger navnet som står på verket ditt, og verket forblir helt.

Tillatelsen du gir oss. Når du lagrer eller publiserer noe på {{productName}}, gir du oss en lisens på disse vilkårene:

- Hva den omfatter. Vi har lov til å lagre verket ditt og vise det til leserne som innstillingene dine tillater. Vi har lov til å vise det på nettstedet til {{productName}} og, når de finnes, i appene til {{productName}}. Vi har bare lov til å kopiere det så langt det trengs for å drive {{productName}}. Det betyr databasen vår, sikkerhetskopiene våre og kortvarige mellomlagre (midlertidige kopier som gjør at sidene lastes raskere).
- De tekniske versjonene det krever. Vi har lov til å endre størrelsen på bilder og tilpasse tekst til ulike skjermer. Vi har lov til å vise kortet til fortellingen din (omslag, tittel, baksidetekst og pseudonym) på hyller, i lister og i forhåndsvisninger av lenker. Vi har lov til å la søkemotorer se det som innstillingene dine og alderen din tillater. Vi har lov til å legge verket ditt i eksportfilene du ber om.
- Hva den aldri omfatter. Vi har ikke lov til å selge verket ditt, trykke det eller lage en e-bok av det. Vi har ikke lov til å oversette, bearbeide eller redigere det. Det finnes ett unntak. Hvis verket ditt blir rapportert og moderatorene våre ikke kan lese språket, kan vi la en maskin oversette det for dem, bare for at de skal kunne ta en avgjørelse om rapporten. Vi har ikke lov til å bruke det i reklame utenfor {{productName}}. Vi har ikke lov til å gi det til noen som vil bruke det til egne formål. Vi har ikke lov til å bruke det, eller la noen bruke det, til å trene eller forbedre KI. Hvis vi noen gang ønsker noe av dette, spør vi deg først, særskilt og skriftlig.
- Ikke eksklusiv, verdensomspennende og gratis. Ikke eksklusiv betyr at du kan publisere verket ditt hvor som helst ellers. Verdensomspennende betyr at lesere kan se det overalt der {{productName}} er åpent. Gratis betyr at ingen av oss betaler den andre for lisensen.
- Selskaper som hjelper oss. Noen selskaper lagrer og drifter {{productName}} for oss, og personvernerklæringen lister dem opp. De har bare lov til å håndtere verket ditt for å gjøre den jobben for oss.
- Hvor lenge den varer. Den opphører når du sletter verket, eller når verket blir slettet sammen med kontoen din. Kopier kan bli liggende i mellomlagre i opptil 7 dager og i sikkerhetskopier i opptil 30 dager. Vi beholder en kopi lenger bare i to tilfeller. Enten krever loven det, eller så trenger vi den til en åpen rapport, en rettssak eller et pålegg fra en myndighet. Da beholder vi den bare så lenge det varer.
- Hvem som har den: den som driver {{productName}} og er oppgitt på kontaktsiden. Hvis et selskap overtar {{productName}} senere, går lisensen over til selskapet på de samme vilkårene.

KI og automatisk innhenting. Vi tar forbehold om rettighetene til medlemmenes tekster når det gjelder tekst- og datautvinning. Tekst- og datautvinning betyr å bruke programvare til å analysere store mengder tekst. Vi oppgir dette i den maskinlesbare formen som EU-retten anerkjenner, slik at også programvare kan lese det.

Teksten i medlemmenes fortellinger (kapitlene deres) er stengt for alle KI-roboter vi kjenner til. Den blir aldri brukt til å trene KI. Alle selskaper som håndterer verket ditt for oss, er bundet av en avtale om ikke å bruke det til å trene KI.

Søkemotorer og KI-verktøy kan åpne forsiden til en fortelling og profilene til voksne medlemmer, slik at folk kan finne dem. Forsiden viser tittelen, pseudonymet til skribenten, baksideteksten og emneordene. Søkemotorer og KI-søketjenester kan også lese teksten i de fleste klassikere som har falt i det fri.

Foruminnlegg. Når du sletter kontoen din, blir foruminnleggene dine igjen, slik at samtalene fortsatt gir mening. De vises under «Slettet konto». Lisensen for de innleggene varer så lenge de ligger ute. Slett et innlegg før du går hvis du vil ha det bort, eller be oss om å fjerne personopplysningene dine fra det.

Kopien din. Du kan når som helst laste ned fortellingene dine som Word-filer fra Innstillinger. Ta vare på din egen kopi av alt som er viktig for deg.

Kopibeskyttelse. Vi slår av høyreklikk og kopiering på kapitteltekst. Det gjør det vanskeligere å kopiere, men det kan ikke hindre det: Skjermbilder fungerer fortsatt.

## 5. Det du legger ut

**Kort sagt**

- Legg bare ut det du har skrevet selv, eller har lov til å dele.
- Sett en ærlig aldersgrense på hver fortelling: For alle, Unge voksne eller Voksne.
- Merk fanfiksjon, parodi og hjelp fra KI.
- En aldersgrense gjør aldri forbudt innhold tillatt.

**Hele teksten**

Du er ansvarlig for alt du publiserer, legger ut, kommenterer, laster opp eller sender.

Ditt eget verk. Legg bare ut verk du har skrevet selv, eller verk du har rett til å dele. Verk som har falt i det fri, er greit hvis du sier det. Korte sitater er greit i en anmeldelse, kritikk, kommentar eller parodi hvis du oppgir forfatteren og kilden. Å kopiere det noen andre har skrevet, og gi det ut for å være ditt eget, er plagiat, og vi fjerner det.

Fanfiksjon. Du kan legge ut fanfiksjon, parodi og andre verk som bygger på en verden noen andre har skapt, hvis du følger disse reglene:

- det er din egen tekst;
- det blir ikke solgt;
- det kopierer ikke lange utdrag av originalen;
- du merker det når du publiserer.

Hvis en rettighetshaver sier fra til oss om at et fanverk krenker rettighetene deres, følger vi punkt 7.

Virkelige personer. Du kan skrive fiksjon om virkelige offentlige personer hvis du tydelig merker det som fiksjon. Du har ikke lov til å:

- skrive seksuelt innhold om en virkelig person;
- legge private opplysninger om virkelige personer i en fortelling;
- bruke fiksjon til å trakassere, true eller håne en privatperson.

Aldersgrenser. Sett aldersgrensen For alle, Unge voksne eller Voksne på hver fortelling, ut fra den sterkeste delen. Symbolet «i» ved siden av hver aldersgrense sier hvem den er for, og det gjør også Retningslinjer for fellesskapet. Lesere som er yngre enn en aldersgrense, kan ikke finne eller åpne fortellingen, og skribenter som er yngre enn en aldersgrense, kan ikke publisere med den. Derfor kan bare medlemmer som er 18 år eller eldre, lese eller publisere fortellinger for Voksne. Hvis vi mener at en aldersgrense er for lav, hever vi den og forteller deg hvorfor. Vi senker aldri en aldersgrense du har valgt. En aldersgrense tillater aldri noe som Retningslinjer for fellesskapet forbyr.

Å skrive med KI. Når du publiserer, velger du «Ingen KI», «KI til idémyldring eller disposisjon» eller «Delvis skrevet av KI». Noen ganger rapporterer flere lesere at KI har skrevet en fortelling, og at skribenten ikke har sagt det. Hvis moderatorene våre bekrefter det, får fortellingen merkingen «Skrevet av KI uten at det er oppgitt», og du får en advarsel. Vi bruker aldri resultater fra KI-detektorer til å avgjøre det, fordi de ofte tar feil.

Bilder. Du kan laste opp alle bilder som ikke viser en virkelig person, og som aldri viser nakenhet eller noe seksuelt. Det gjelder også i fortellinger for Voksne. Vi kan kontrollere bilder når de lastes opp, og et menneske ser på alle bilder som blir rapportert. Hvis et bilde viser noen under 18 år på en seksuell måte, fjerner vi det med en gang og stenger kontoen. Vi melder det også til myndighetene der loven krever det.

## 6. Dette har ingen lov til på {{productName}}

**Kort sagt**

- Ikke bryt loven, Retningslinjer for fellesskapet eller andres rettigheter.
- Ingen roboter, automatisk innhenting, falske kontoer, falske lesninger eller omgåelse av grensene våre.
- Ingen falske rapporter.

**Hele teksten**

Enten du har en konto eller ikke, har du ikke lov til å:

- legge ut eller sende noe ulovlig, eller noe som Retningslinjer for fellesskapet forbyr;
- gi deg ut for å være noen andre, heller ikke noen i teamet vårt;
- sende spam eller kjedemeldinger, følge mange kontoer på én gang eller reklamere utenfor stedene der vi tillater det;
- blåse opp lesninger, likerklikk, følgere eller nivåer med roboter, ekstra kontoer eller bytteavtaler;
- kopiere, samle inn, gjennomsøke eller laste ned innhold fra {{productName}} automatisk (søkemotorer kan gjennomsøke det som innstillingene våre tillater);
- bruke innhold fra {{productName}} til å bygge et datasett eller trene KI;
- omgå aldersreglene, sikkerhetsfunksjonene, blokkeringene eller grensene for hvor mye du kan gjøre, eller en midlertidig stenging;
- åpne en ny konto mens en utestengelse gjelder for deg;
- ødelegge, overbelaste, undersøke svakheter i eller angripe {{productName}};
- prøve å få tak i data du ikke har lov til å se;
- sende rapporter som du vet er falske, eller rapportere det samme gang på gang for å trakassere noen.

Hvis du sender falske eller gjentatte rapporter, kan vi slutte å behandle rapportene dine en stund. Vi forteller deg hvorfor. Hvis du finner et sikkerhetsproblem, kan du si fra til oss på kontaktadressen.

## 7. Meldinger om opphavsrett og plagiat

**Kort sagt**

- Hvis noen har lagt ut verket ditt uten tillatelse, kan du si fra til oss i rapportskjemaet.
- Skribenten får svare. Vi avgjør saken ut fra fakta og sier fra til dere begge.
- Tre bekreftede brudd på opphavsretten gjør at en konto blir stengt.

**Hele teksten**

Hvis du mener at noe på {{productName}} krenker opphavsretten din eller en annen rettighet, kan du bruke rapportskjemaet. Velg «Kopiert fra et utgitt verk» hvis teksten kommer fra en bok eller en artikkel. Velg «Opphavsrett» for alle andre kopier av verket ditt, og «Annet» for alle andre rettigheter. Fortell oss:

- hvem du er;
- hvilket verk som er ditt;
- hvor på {{productName}} kopien er;
- hvorfor du mener at den krenker rettighetene dine.

Vi kan be om bevis.

Vi forteller skribenten hva som er rapportert, og de kan svare. Hvis meldingen er tydelig og godt begrunnet, fjerner eller skjuler vi kopien. Vi sender skribenten en begrunnelse, det vil si en melding om hva vi gjorde, og hvorfor (punkt 8). Hvis skribenten viser at meldingen var feil, legger vi verket ut igjen og sier fra til dere begge.

Hvert bekreftede brudd på opphavsretten er en anmerkning. En anmerkning varer i 12 måneder. En konto med tre gjeldende anmerkninger blir stengt. Ett alvorlig tilfelle, for eksempel å laste opp en hel utgitt bok, kan gjøre at en konto blir stengt med en gang. En anmerkning fjernes hvis skribenten får medhold i en innsigelse eller en klage.

## 8. Slik fungerer modereringen

**Kort sagt**

- Et menneske leser hver rapport. De mest alvorlige kommer først.
- Ethvert regelbrudd kan føre til at en konto blir stengt med en gang. Brudd på loven eller sikkerhetsreglene gjør det alltid.
- For Retningslinjer for fellesskapet gir vi vanligvis en advarsel først. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd.
- Vi redigerer aldri ordene dine, og du får alltid vite hvorfor.

**Hele teksten**

Vårt eget team modererer {{productName}}, på rumensk og engelsk. Vi bruker ingen eksterne modereringsselskaper. Vi skanner ikke tekstene dine automatisk. Vi handler ut fra rapporter. Hvis moderatorene våre ikke kan lese språket i en rapport, kan vi la en maskin oversette den for dem. Det er alltid et menneske som avgjør. Hvem som helst kan rapportere en fortelling, et kapittel, en kommentar, en profil, et rom, en tråd, et innlegg, et bilde eller en melding, med eller uten konto. Vi tar først det som kan sette et barn i fare.

Hva vi kan gjøre. Hvis noe bryter loven, disse vilkårene eller Retningslinjer for fellesskapet, kan vi:

- skjule en fortelling, et kapittel eller et innlegg, eller begrense hvem som kan se det;
- endre innstillingene: hvor det kan leses, om kommentarer er på, aldersgrensen (bare heve den) og merkingen;
- rette opplysningene: kategori, emneord eller språk;
- fjerne en ulovlig del, eller personopplysningene til noen. Vi klipper ut akkurat det avsnittet og setter inn en synlig markering, «[Fjernet av moderatorene]»;
- skjule et omslag (da vises et automatisk omslag i stedet) eller skjule en tittel på offentlige sider til du endrer den;
- legge en merknad på en fortelling som vi har bekreftet er kopiert, eller fjerne fortellingen;
- gi deg en advarsel, begrense hva du kan gjøre en stund, stenge kontoen din midlertidig eller helt.

Slik velger vi. Hvis du bryter disse vilkårene eller Retningslinjer for fellesskapet, kan kontoen din bli stengt med en gang, uten advarsel først. Hva vi vanligvis gjør, avhenger av hva slags regel du brøt.

Stengt med en gang. Noen regler holder {{productName}} lovlig og trygt. Hvis du bryter loven eller en av de reglene, stenger vi kontoen med en gang, uten advarsel. Det gjelder:

- å skade et barn, eller grooming;
- terrorinnhold;
- reelle trusler om vold;
- å dele intime bilder av noen;
- å oppgi en falsk fødselsdato;
- å skjule hvor du er når du blir med, for eksempel med en VPN;
- å omgå en alderskontroll, samtykket fra en forelder eller foresatt eller en utestengelse;
- å bruke kontoen eller identiteten til noen andre;
- å kjøpe eller selge kontoer.

Hvis vi må kontrollere noe først, for eksempel en oversettelse, stenger vi kontoen midlertidig til vi har kontrollert det.

Vi kan også si fra til politiet.

Advarsler først. Retningslinjer for fellesskapet handler om hvordan vi behandler hverandre, aldersgrenser og merking, spam og ærlig spill. Hvis du bryter en av dem, prøver vi først å forstå hva som har skjedd. Vi går vanligvis steg for steg. Hvert steg er en anmerkning, og en anmerkning blir stående på kontoen i 12 måneder:

1. Første anmerkning: en advarsel, og vi forklarer hva du må endre.
1. Andre anmerkning: en advarsel og en begrensning i 7 dager, for eksempel ingen kommentarer eller meldinger.
1. Tredje anmerkning: en advarsel, og kontoen er midlertidig stengt i 30 dager.
1. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd.

Ved et alvorlig brudd kan vi hoppe over steg.

Dette gjør vi aldri. Teamet vårt redigerer aldri ordene dine, ikke engang hvis du ber om det. Vi skriver aldri en ny tittel for deg.

Du hører alltid fra oss. Vi dokumenterer hvert steg. Vi kan omgjøre alle steg unntatt ett: Når vi sletter et bilde som viser overgrep mot barn, er det borte for godt. Hvis vi fjerner eller begrenser noe, eller begrenser kontoen din, får du en begrunnelse. Den forteller deg:

- hva vi gjorde;
- hva som har skjedd;
- om et automatisk verktøy var involvert;
- hvilken regel eller lov vi bygde på;
- hvordan du kan klage på avgjørelsen.

Vi kan vente med å fortelle deg det bare når loven krever det, for eksempel under en politietterforskning.

Private meldinger er ikke ende-til-ende-kryptert, og det betyr at vi teknisk sett kan lese dem. Vi trenger det for å kontrollere rapporterte meldinger. Teamet leser en privat melding bare når den er en del av en rapport, eller når loven krever det.

Rom. Den som eier et rom, og moderatorene som eieren velger, passer på sitt eget rom, og lærere modererer klasserommene sine. Moderatorene våre kan gripe inn i alle rom, og avgjørelsen deres går foran.

Myndigheter. Vi følger et pålegg om å fjerne terrorinnhold innen én time. Hvis vi får vite at livet eller sikkerheten til noen er i fare, kan vi si fra til politiet eller nødetatene.

## 9. Klager

**Kort sagt**

- Du kan be oss se på saken igjen innen seks måneder.
- Hvis du fortsatt er uenig, kan du gå til et sertifisert organ utenfor domstolene eller til en domstol.

**Hele teksten**

Du kan klage på alle avgjørelser om innholdet eller kontoen din. Den som har rapportert noe, kan også klage på avgjørelsen vår om rapporten. Du har seks måneder på deg. Bruk lenken i meldingen fra oss, eller Innstillinger. Når det er mulig, ser en moderator som ikke tok den første avgjørelsen, på saken. Vi forteller deg resultatet og hvorfor. Hvis vi tok feil, omgjør vi det vi gjorde.

Hvis du er i EU, kan du også ta tvisten til et organ for utenrettslig tvisteløsning som er sertifisert etter forordningen om digitale tjenester (DSA). Vi deltar i god tro. Du kan når som helst gå til domstolene.

## 10. Slik rangerer og anbefaler vi

**Kort sagt**

- Hyllene bygger på alles lesninger, likerklikk, kommentarer, delinger og ferdigleste kapitler.
- Én hylle, «Fordi du leste», bruker fortellingene du har lest ferdig. Du kan slå den av.
- Sponsorer kan aldri flytte en fortelling oppover på en liste.

**Hele teksten**

Siden Les blander hyller som Populært, Nytt, Fullført og Nye på vei opp, slik at lesere finner nye skribenter og ikke bare de populære. Plassen til en fortelling på Populært kommer av lesninger, likerklikk, kommentarer, delinger og hvor mange lesere som leser ferdig kapitlene. Det som har skjedd nylig, teller mer. Vi bruker aldri private nedstemmer. Teamet vårt velger Fremhevet denne uka.

Bare én hylle bygger på det du leser. «Fordi du leste» foreslår fortellinger ut fra dem du har lest ferdig. Den er på fra starten for voksne og av for alle under 18 år. Du kan slå den av eller på i Innstillinger › Personvern. «Lignende fortellinger» bruker bare summer av hva mange lesere har lest ferdig, uten navn. Kategoriene og emneordene du velger, avgjør hvilke hyller du ser først, og du kan endre dem i Innstillinger. Du ser bare fortellinger med en aldersgrense som passer for alderen din. Siden «Slik virker rangeringen» lister opp alle signalene i klart språk.

## 11. Annonser og sponsorer

**Kort sagt**

- Det er ingen annonser på {{productName}} i dag.
- Hvis vi innfører dem, merker vi dem og tilpasser dem aldri til deg. De vises aldri inne i en fortelling. Vi oppdaterer disse vilkårene først.

**Hele teksten**

Det er ingen annonser og ikke noe sponset innhold på {{productName}} i dag. Hvis vi innfører annonser:

- merker vi dem med «Annonse»;
- velger vi dem bare ut fra siden på skjermen, aldri ut fra noe om deg;
- viser vi dem aldri inne i teksten til en fortelling eller i klasserom;
- viser vi dem aldri på sider om å bli med, sikkerhet, juridiske spørsmål og hjelp;
- oppdaterer vi disse vilkårene og sier fra til deg før de starter.

Sponsorer får aldri noe å si for hva vi publiserer, rangerer eller fjerner.

## 12. Abonnementer og gratis Pro

**Kort sagt**

- {{productName}} er gratis. Pro er gratis for tidlige medlemmer en stund.
- Gratis Pro blir aldri til et betalt abonnement av seg selv.
- Vi tar ikke imot betaling ennå.

**Hele teksten**

Hvor lenge du får Pro gratis, avhenger av hvordan du ble med:

- hvis du ble med gjennom en invitasjonslenke, 24 måneder fra dagen du ble med;
- hvis du blir med senest 31. januar 2027 (rumensk tid), 12 måneder;
- hvis begge deler gjelder, den lengste perioden.

Gratis Pro koster ingenting, og vi spør aldri om kortet ditt. Det blir aldri til et betalt abonnement av seg selv. Når det er slutt, går kontoen din tilbake til gratisabonnementet, med mindre du selv velger et betalt abonnement. Vi viser på {{productName}} hva Pro inneholder. Vi sier fra minst 30 dager før gratis Pro er slutt.

Vi tar ikke imot betaling i dag. Til vi gjør det, får alle medlemmer alle Premium-funksjoner gratis. Premium betyr det som {{productName}} til enhver tid beskriver som Premium. Før vi tar imot betaling, legger vi til vilkårene for betalte abonnementer og sier fra til deg først. De vil omfatte retten din til å angre innen 14 dager der loven gir deg den.

## 13. Andre tjenester og lenker

Lenker i fortellinger og innlegg fører til nettsteder vi ikke har kontroll over.

## 14. Når disse vilkårene endres

**Kort sagt**

- Vi sier fra minst 30 dager før en viktig endring, og du godtar den før du legger ut noe igjen.
- En endring gjelder aldri bakover i tid.

**Hele teksten**

Vi endrer disse vilkårene bare når vi har en god grunn:

- en endring i loven, eller et pålegg fra en myndighet;
- en ny eller fjernet funksjon;
- en endring i hvordan vi driver {{productName}}, for eksempel hvis et selskap overtar;
- misbruk eller en sikkerhetsrisiko vi må gjøre noe med;
- for å gjøre vilkårene tydeligere.

Ved en viktig endring forteller vi deg på {{productName}} og på e-post hva som er endret, og hvorfor. Vi sier fra minst 30 dager i forveien, med mindre loven eller en sikkerhetsrisiko krever at det skjer raskere. Du kan fortsette å lese, men du må godta den nye versjonen før du legger ut noe igjen. Hvis du ikke vil godta den, kan du laste ned opplysningene dine og slette kontoen.

En endring gjelder aldri det som skjedde før den. En rettet skrivefeil eller en tydeligere formulering som ikke endrer betydningen, gjelder fra vi publiserer den.

Du kan lese disse vilkårene på alle språk som {{productName}} tilbyr. Alle versjonene er like gyldige. Hvis de noen gang er ulike, gjelder den som er best for deg. Hvis en kortversjon og den hele teksten ser ut til å si imot hverandre, gjelder den hele teksten, og vi retter kortversjonen.

## 15. Forlate {{productName}}, midlertidig stenging og stenging av kontoen

**Kort sagt**

- Du kan slette kontoen din når som helst, og du har 14 dager på deg til å ombestemme deg.
- Vi kan stenge en konto som bryter reglene, midlertidig eller helt (punkt 8), og vi forteller deg hvorfor.
- Kontoer som ikke brukes, blir avsluttet etter 5 år.

**Hele teksten**

Å forlate {{productName}}. Du kan når som helst slette kontoen din fra Innstillinger. Vi slår den av med en gang og sletter den for godt etter 14 dager. Du kan ombestemme deg før det. Sikkerhetskopier der den fortsatt finnes, blir overskrevet innen 30 dager etter det. Vi sletter fortellingene, kapitlene og kommentarene dine sammen med kontoen. Foruminnleggene dine blir igjen under «Slettet konto». Last ned opplysningene og fortellingene dine først hvis du vil ha dem.

Midlertidig stenging. Mens kontoen din er midlertidig stengt, kan du fortsatt logge inn, lese, klage og laste ned opplysningene dine. Du kan ikke skrive innlegg, kommentarer eller meldinger. Vi forteller deg hvor lenge det varer.

Stenging av kontoen. Hvis vi stenger kontoen din fordi du har brutt reglene, forblir den stengt. Du har ikke lov til å åpne en ny så lenge utestengelsen varer. Vi sperrer e-postadressen du brukte. Vi kan stenge alle nye kontoer som vi har rimelig grunn til å tro er dine. Før vi stenger en konto, sier vi fra til deg og gir deg mulighet til å svare. Det gjør vi ikke når skaden er alvorlig, eller når loven hindrer oss.

Hvor lenge en utestengelse varer. En utestengelse varer i 3 år. De 3 årene begynner den dagen vi stenger kontoen. Hvis du klager, begynner de den dagen vi avgjør klagen. Hvis vi stengte kontoen på grunn av et seksuelt bilde av et barn, har du aldri lov til å åpne en ny. Hvis vi stengte den bare fordi du ikke sendte et aldersbevis, varer utestengelsen i 12 måneder. Hvis du var under 18 år da vi utestengte deg, kan du be oss om å avslutte utestengelsen før tiden. Et menneske avgjør det og forteller deg hvorfor.

En kopi av opplysningene dine. Når vi stenger kontoen din, sender vi deg en e-post med en lenke til en kopi av opplysningene dine, med fortellingene dine i. Du trenger ikke å be om den. Av det du har laget, utelater vi bare det som er ulovlig å dele. Vi forteller deg hva vi har utelatt, og hvorfor. Kopien inneholder heller ikke opplysninger om andre personer, våre interne notater eller enkelte opplysninger om sikkerhet og trygghet. De mangler i alle nedlastinger av opplysninger. Hvis loven eller en politisak gjør at vi må vente, sender vi kopien senere. Hvis du aldri bekreftet e-postadressen din, kan du skrive til oss fra den adressen, så sender vi deg lenken. Lenken virker i opptil 7 dager. Hvis den ikke virker lenger, kan du be oss om en ny.

Hva vi sletter. Vi sletter fortellingene og alt annet i den stengte kontoen 12 måneder etter at utestengelsen begynte. Vi sender deg en e-post 30 dager før. Vi sletter dem tidligere, 30 dager etter at vi stengte kontoen, i to tilfeller. Enten har vi god grunn til å tro at du ikke er gammel nok til å bli med i landet ditt, eller så må en forelder eller foresatt samtykke og har ikke gjort det. Vi sender deg kopien først. Du kan be oss om å slette dem tidligere. Da sender vi deg kopien først og sletter dem innen én måned etter at du ba om det. Så lenge en klage, en sak eller et pålegg fra en myndighet er åpent, venter vi med det som saken gjelder. Når vi har slettet noe, kan vi ikke få det tilbake, selv om du vinner en klage. Personvernerklæringen sier hva vi beholder.

Kontoer som ingen bruker. Hvis ingen logger inn på en konto på 5 år, avslutter vi den og sletter den. Vi sender først e-postene som er beskrevet i personvernerklæringen. Deretter beholder vi fortellingene, kapitlene og Story Atlas fra kontoen (ikke bilder) i et privat arkiv i 5 år til. Ingen leser arkivet. For å få fortellingene tilbake åpner du en ny konto med den samme e-postadressen og viser at den gamle var din. Hvis du sletter kontoen din selv, arkiverer vi ingenting.

Hvis vi legger ned {{productName}}, sier vi fra minst 60 dager før, slik at du kan laste ned opplysningene og fortellingene dine.

Hvis et medlem dør. Et familiemedlem eller den som tar seg av dødsboet, kan skrive til oss. Vi avslutter kontoen og forteller dem, der loven tillater det, hvordan fortellingene kan bevares.

Hva som gjelder etterpå. Punkt 4 (for foruminnlegg som blir liggende), 7, 9, 16 og 17 fortsetter å gjelde etter at avtalen er slutt.

## 16. Ansvaret vårt

**Kort sagt**

- Vi arbeider for at {{productName}} skal være trygt og fungere, men av og til kan noe svikte.
- Vi er ansvarlige for skade vi forårsaker, slik loven sier. Du beholder rettighetene dine som forbruker.
- Noen klassikere er historiske dokumenter som vi ikke støtter. Du åpner dem frivillig og svarer for det du gjør med dem.

**Hele teksten**

Vi arbeider for at {{productName}} skal være trygt, privat og i drift, og for å følge disse vilkårene. Vi kan ikke love at det alltid er tilgjengelig eller uten feil. Vi kan endre eller fjerne funksjoner. Hvis vi fjerner en du er avhengig av, sier vi fra i god tid.

Loven gir forbrukere rettigheter når det er feil ved en digital tjeneste, og de beholder du. Hvis {{productName}} ikke fungerer slik disse vilkårene beskriver, retter vi det. Du har også de andre rettighetene som loven gir deg.

Vi er ansvarlige for påregnelig skade som vi forårsaker ved å bryte disse vilkårene eller loven. Ingenting i disse vilkårene begrenser:

- ansvaret vårt for dødsfall eller personskade;
- ansvaret vårt for skade som er voldt med vilje eller ved grov uaktsomhet;
- rettigheter du har som forbruker, og som loven ikke lar oss begrense.

Vi er ikke ansvarlige for det andre legger ut. Men vi handler ut fra rapporter, slik disse vilkårene forklarer.

Historiske dokumenter i biblioteket. Noen klassikere i biblioteket er historiske dokumenter som gir uttrykk for synspunkter vi tar avstand fra. Ett eksempel er ekstremistiske politiske tekster fra ytterste høyre eller ytterste venstre. Vi har dem bare for at folk skal kunne studere og forstå historien. At vi har dem, betyr ikke at vi er enige i dem eller anbefaler dem.

- Aldersgrensen Voksne: Disse verkene har aldersgrensen Voksne.
- Bekreftelse kreves: Du må bekrefte en melding før du leser dem.
- Grenser i loven: De er skjult i land der loven forbyr dem.
- Ansvaret ditt: Det er ditt valg å lese dem, og du er ansvarlig for det du gjør med det du leser. Så langt loven tillater det, er vi ikke ansvarlige for synspunktene, valgene eller handlingene til noen leser. Vi beholder alt ansvar som loven ikke lar oss begrense (se over).

## 17. Klager, loven og domstolene

**Kort sagt**

- Si fra til oss først. Vi svarer på rumensk eller engelsk.
- Svensk lov gjelder, men du beholder forbrukervernet i landet du bor i, og kan gå til domstolene der.

**Hele teksten**

Hvis noe går galt, kan du først si fra til oss via Kontakt oss eller på kontaktadressen. For avgjørelser om innhold eller kontoer bruker du klagemulighetene i punkt 9.

Hvis du ikke er fornøyd med hvordan vi behandlet en klage, kan du gå til:

- Allmänna reklamationsnämnden (ARN, den svenske nemnda for forbrukertvister), eller forbrukerorganet der du bor;
- Konsumentverket (den svenske forbrukermyndigheten), eller forbrukermyndigheten der du bor, for eksempel ANPC i Romania;
- PTS (heter Digitaliseringsmyndigheten fra 1. januar 2027), den svenske myndigheten som fører tilsyn med nettplattformer, eller koordinatoren for digitale tjenester i ditt eget EU-land, for eksempel ANCOM i Romania.

Svensk lov gjelder for disse vilkårene. Uansett hvor du bor, i EU eller andre steder, beholder du vernet i de ufravikelige forbrukerlovene i landet ditt. Du kan gå til domstolene der. Vi ber aldri forbrukere om å gi fra seg retten til å gå til domstolene eller å være med i et gruppesøksmål.

Hvis en domstol mener at en del av disse vilkårene er ugyldig, gjelder resten likevel. Hvis vi ikke håndhever et vilkår med en gang, kan vi fortsatt håndheve det senere.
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
  legal_documents.id, '1.4', 'nb', $legal_text$Personvernerklæring$legal_text$,
  $legal_text$## Kort sagt

- Vi samler inn så lite vi kan: e-postadressen din, brukernavnet, fødselsdatoen og det du velger å legge ut.
- Vi bruker det til å drive kontoen din, holde folk trygge og følge loven. Vi bruker det aldri til å velge annonser, og vi sporer deg ikke.
- Hvis du er for ung til å samtykke selv i landet ditt (under 16 år i Romania), må også en forelder eller foresatt samtykke.
- Noen få selskaper hjelper oss, de fleste i EU. Alle er nevnt her.
- Du kan se, laste ned, rette og slette opplysningene dine. Du kan også klage til IMY, den svenske datatilsynsmyndigheten, eller til den der du bor.

## 1. Hvem som passer på opplysningene dine

**Kort sagt**

- {{operatorName}}, grunnleggeren som driver {{productName}}, er ansvarlig for opplysningene dine.
- Spørsmål om opplysningene dine: {{privacyEmail}}.

**Hele teksten**

{{productName}} drives av grunnleggeren, {{operatorName}}, som privatperson. Hvis et selskap overtar senere, sier vi fra til deg før det skjer. Postadressen vår står på kontaktsiden. Vi er «behandlingsansvarlig» for personopplysningene dine. Det betyr at vi bestemmer hvordan og hvorfor de brukes, og at vi er ansvarlige for å passe på dem.

Slik når du oss om opplysningene dine: {{privacyEmail}}, eller Kontakt oss i Innstillinger. Du kan skrive på rumensk eller engelsk.

Med størrelsen vår trenger vi ikke å utnevne et personvernombud. Spørsmål om opplysningene dine går til {{privacyEmail}}.

Klasserom. I et klasserom er skolen ansvarlig for opplysningene læreren legger inn, for eksempel undervisningsmateriell, karakterer og tilbakemeldinger. Elevene eier arbeidet sitt, og vi er ansvarlige for alt annet på {{productName}}.

Denne erklæringen kan endres. Hvis vi gjør en viktig endring, forteller vi deg det på {{productName}} før den gjelder. Vi beholder alle tidligere versjoner med dato. Spør oss hvis du vil lese en av dem.

## 2. Hva vi samler inn

**Kort sagt**

- E-postadressen, passordet, fødselsdatoen, brukernavnet og pseudonymet ditt, hvis du legger til et. Vi lagrer passordet i en form som ingen kan lese.
- Det du skriver, kommenterer og sender i meldinger, og bildene du laster opp.
- I Storbritannia, Australia og Brasil: resultatet av alderskontrollen hos Didit, godkjent eller ikke. Aldri bildet.
- Landet ditt, som vi leser av tilkoblingen din når du oppretter kontoen. Hvis du ble med senest 12. desember 2026, kan du ha valgt det selv, sammen med provinsen eller delstaten din. Punkt 3 sier hva vi bruker det til.
- Bare i Canada og USA: provinsen eller delstaten din, hvis den har egne aldersregler. Vi leser den av tilkoblingen din når du oppretter kontoen.

**Hele teksten**

Vi samler inn så lite vi kan. Her er alt.

Det du gir oss:

- Kontoen din: e-postadressen, passordet og fødselsdatoen. Vi lagrer passordet i en omkodet form som ingen kan lese, ikke engang vi. Vi spør aldri om det juridiske navnet ditt.
- Pro, hvis du har det gratis: hvorfor du fikk det, og datoen det er slutt. Grunnen er enten en invitasjonslenke eller at du ble med senest 31. januar 2027. Ingen andre på {{productName}} ser det.
- Profilen din: brukernavnet, og pseudonymet og biografien hvis du legger dem til. Vi lagrer det tegnede profilbildet du lager, som en liste over valgene du gjorde. Det er aldri et foto, og ingenting lastes opp.
- Innstillingene dine: språket på nettstedet og hvordan det ser ut for deg (tema, lyst eller natt, sesongtemaer på eller av). Vi lagrer også kategoriene og emneordene du liker, og fylket eller regionen din hvis du velger en.
- Bursdagsmåneden din, hvis du legger den til: bare måneden, aldri dagen eller året. Bare du ser den, og vi bruker den bare til å gratulere deg i bursdagsmåneden. Du kan fjerne den i Innstillinger når som helst.
- Det du lager: fortellinger, kapitler, utkast, kommentarer, foruminnlegg, private meldinger, bilder og tegninger. Også aldersgrensene og merkingen du setter på fortellingene dine.
- Det du gjør: likerklikk, hvem du følger, biblioteket ditt og hvor du er i en fortelling, og private nedstemmer (bare teamet vårt kan se dem). Lesninger telles per dag som summer, ikke som en liste over hvem som har lest hva. Det finnes ett unntak. I en klasse som bruker poeng, noterer vi hvilke av klassekameratenes kapitler du har åpnet, fordi du bare kan gi poeng til et kapittel du har åpnet. Læreren og klassekameratene kan ikke se den noteringen.
- Skrivedagene dine: hvor mange ord du legger til i kapitlene dine hver dag. Vi lagrer bare antallet, aldri selve ordene. Ingen andre medlemmer kan se det.
- Når du kontakter oss: meldinger til brukerstøtten, rapporter du sender, klager og forespørsler om personopplysninger.
- Lærermerke, hvis du ber om et: e-postadressen din på skolen eller beviset du sender. Vi sletter beviset når vi har kontrollert det.
- Aldersbevis, bare hvis vi ber deg om det: et dokument som et pass, et ID-kort eller en fødselsattest. Et menneske i teamet vårt bruker det til å kontrollere alderen din, og ikke til noe annet. Vi sletter det så snart vi har tatt en avgjørelse, senest innen 30 dager. Hvis du ikke har noe dokument, kan en forelder eller foresatt hjelpe deg. Da har vi e-postadressen deres, legitimasjonen deres og fødselsattesten din.

Det vi får fra andre:

- Didit: resultatet av alderskontrollen din, som er «13 år eller eldre», «18 år eller eldre» eller ikke godkjent. Vi får også datoen og hvordan kontrollen ble gjort (anslag fra en selfie eller kontroll av et menneske). Didit sender oss aldri bildet. Serveren vår leser den anslåtte alderen én gang, for å sammenligne den med fødselsdatoen din, og lagrer den aldri.
- Forelderen eller den foresatte, hvis du er for ung til å samtykke selv i landet ditt: e-postadressen deres og svaret deres. Vi lagrer også datoen og hvilken versjon av denne erklæringen de så.
- Google, Microsoft eller Discord, hvis du logger inn med dem: e-postadressen din. Hvis du tillater det, får vi også navnet ditt (fra Discord: brukernavnet ditt). De forteller oss ikke alderen din.
- Landet ditt: Når du oppretter en konto, leser vi det av internettilkoblingen din og lagrer bare landkoden. I Canada og USA leser vi også provinsen eller delstaten din. Vi lagrer koden bare hvis stedet har egne aldersregler.
- Tidssonen din, for eksempel Europe/Stockholm: Vi leser den av enheten din når du bruker {{productName}}. Vi lagrer bare den siste. Ingen andre medlemmer kan se den, og sidene til teamet vårt viser den ikke.
- IP-adressen din (nummeret som identifiserer internettilkoblingen din): Når du oppretter en konto, lagrer vi adressen i omkodet form i 30 dager, for sikkerhetens skyld. Supabase, som drifter innloggingen vår, lagrer også hele adressen fra hver innlogging til du logger ut på den enheten. Vi bruker ikke hele adressen, og vi viser den ikke til noen, med ett unntak. Hvis teamet vårt bekrefter et mistenkt seksuelt bilde av et barn, beholder vi IP-adressene vi har for den kontoen, til politiet. Hvis en utestengt konto har brukt den samme omkodede adressen de siste 30 dagene, ser en moderator på den nye kontoen. Vi blokkerer ingen på grunn av dette, fordi skoler og familier deler tilkoblinger.
- Hvordan appen fungerer for deg: Vi lagrer en notis hver gang appen ber serverne våre om noe. Den sier hva slags forespørsel det var, om den lyktes, feilkoden og hvor lang tid den tok. Den sier også hvilken side du var på, versjonen av appen og, hvis du er logget inn, ID-en til kontoen din. Den sier aldri hva du sendte, eller hva du så. Bare eieren og administratorene kan se notisene, og vi loggfører hver gang noen ser på forespørslene til én person. Vi sletter notisene etter 30 dager.
- Andre folk: rapporter om deg eller innholdet ditt og, i et klasserom, det læreren din legger til.
- Myndigheter: pålegg og forespørsler de sender oss.
- Teamet vårt: korte notater de legger på kontoen din til hverandre. Eksempler er hva du spurte brukerstøtten om, eller hva en moderator kontrollerte. Notatene inneholder fakta og er aldri offentlige. Du kan be om å få se dem.

Bruker-ID-en din. Hver konto får en tilfeldig, permanent ID som knytter sammen alt du lager på {{productName}}. Ingen andre medlemmer ser den noen gang. Teamet vårt kan se den, slik at de finner riktig konto. Du finner den når du laster ned opplysningene dine.

Dette samler vi aldri inn:

- det juridiske navnet ditt;
- den nøyaktige posisjonen din;
- kontaktene dine;
- noen selfie.

Diplomer viser pseudonymet eller brukernavnet ditt. En lærer kan skrive ut klassens diplomer med ekte navn. Læreren skriver inn navnene ved utskriften, og vi lagrer dem ikke.

De eneste identitetsdokumentene vi noen gang har, er aldersbevis som er sendt til oss for at et menneske skal kontrollere dem. Vi sletter dem så snart vi har tatt en avgjørelse (se «Aldersbevis» nedenfor).

Hva du må gi oss. For å opprette en konto trenger vi e-postadressen din, et passord eller en innloggingslenke og fødselsdatoen din. Hvis du er for ung til å samtykke selv i landet ditt, trenger vi også samtykke fra en forelder eller foresatt. Uten dette kan vi ikke åpne en konto for deg. Alt annet bestemmer du selv.

Alderskontroll i Storbritannia, Australia og Brasil. Hvis du blir med fra et av disse landene, trenger du også en alderskontroll hos Didit.

## 3. Hvorfor vi bruker det

**Kort sagt**

- For å drive kontoen din og vise lesere det du skriver.
- For å holde folk trygge, gjennom alderskontroller, samtykke fra foreldre og moderering, som kan omfatte kontroll av bilder.
- Vi bruker opplysningene dine for å gi deg tjenesten du har meldt deg på, fordi loven krever det, eller for å holde {{productName}} trygt. Noen få valgfrie tillegg krever samtykket ditt. Hver bruk og grunnen til den står nedenfor.

**Hele teksten**

Loven sier at vi trenger en gyldig grunn, kalt et «rettslig grunnlag», for hver måte vi bruker opplysningene dine på. Dette er grunnlagene vi bruker:

- Avtale: Vi trenger opplysningene for å gi deg det du har meldt deg på.
- Rettslig forpliktelse: En lov pålegger oss å bruke opplysningene.
- Samtykke: Du, eller en forelder eller foresatt, har sagt ja.
- Berettiget interesse: Vi har en god grunn til å bruke opplysningene, og rettighetene dine veier ikke tyngre. Du kan protestere.
- Vitale interesser: Vi må beskytte livet eller sikkerheten til noen.

Her er hver bruk og grunnen til den.

Å drive kontoen din og vise det du skriver. Det omfatter:

- å opprette kontoen din og gi deg gratis Pro hvis du har det;
- å vise fortellingene, kommentarene og innleggene dine til leserne som innstillingene dine tillater;
- meldinger, varsler, biblioteket ditt og innstillingene dine.

Rettslig grunnlag: avtalen mellom oss. Dette er det du meldte deg på da du godtok vilkårene (GDPR artikkel 6 nr. 1 bokstav b). Hvis du er for ung til å samtykke selv i landet ditt, må også en forelder eller foresatt samtykke.

Fødselsdatoen din. Vi bruker den for å følge aldersreglene på riktig dag. Reglene avgjør hvilke fortellinger du kan se, og når beskyttelsen for dem som er under 18 år, gjelder. Der landet ditt krever det, avgjør de også om en forelder eller foresatt må samtykke. Vi spør om hele datoen fordi et år alene ikke kan fortelle oss nøyaktig hvilken dag du fyller 13, 16 eller 18 år.

Rettslig grunnlag: avtalen med deg (GDPR artikkel 6 nr. 1 bokstav b) og de rettslige forpliktelsene våre til å beskytte mindreårige (GDPR artikkel 6 nr. 1 bokstav c; DSA artikkel 28).

Å kontrollere alderen din. Loven krever en ordentlig alderskontroll i Storbritannia, Australia og Brasil. Hvis du blir med fra et av disse landene, kontrollerer Didit alderen din. Vi lagrer resultatet, hvordan kontrollen ble gjort, og når. I andre land er det ingen selfie. Vi bruker fødselsdatoen du oppgir. Hvis vi har god grunn til å tro at den er falsk, ber vi deg om et aldersbevis (vilkårene, punkt 2).

Rettslig grunnlag: den rettslige forpliktelsen vår i de landene. For anslaget fra selfien er det det uttrykkelige samtykket ditt på skjermen til Didit (GDPR artikkel 9 nr. 2 bokstav a).

Aldersbevis. Noen ganger må vi kontrollere alderen din manuelt. For eksempel kan en alderskontroll ikke stemme med fødselsdatoen du oppga. Eller vi kan ha god grunn til å tro at en fødselsdato er falsk. Da oppretter vi en sak hos brukerstøtten og ber deg om et aldersbevis. Du kan bare lese til vi har tatt en avgjørelse.

Vi ber også om et aldersbevis hvis du forteller oss at fødselsdatoen din er feil, datoen på kontoen sier at du er under 18 år, og den riktige datoen gjør deg eldre. Mens vi kontrollerer det, kan du bruke kontoen som før.

Du kan sende et pass, et ID-kort eller en fødselsattest. Alle offisielle dokumenter som viser fødselsdatoen din, er gode nok, for ikke alle på din alder har et ID-kort. Send hele dokumentet, uten tildekkede eller avkuttede deler, slik at vi kan se at det er ekte.

Hvis du ikke har noe dokument, kan en forelder eller foresatt hjelpe deg. Du gir oss e-postadressen deres, og vi sender dem en privat lenke. De sender sin egen legitimasjon og fødselsattesten din. Vi bruker begge deler bare til å bekrefte alderen din og at de er forelderen eller den foresatte. Slettereglene nedenfor gjelder også for filene deres.

Et menneske i teamet vårt kontrollerer det. Vi ser bare på fødselsdatoen din og om dokumentet er ekte. Vi kopierer ingenting annet fra det, og vi bruker det bare til å bekrefte alderen din. Vi sletter filen så snart vi har tatt en avgjørelse, senest innen 30 dager. Vi lagrer bare resultatet, datoen og hvem som tok avgjørelsen.

Hvis vi retter fødselsdatoen din, lagrer vi den nye datoen på kontoen din. Loggen til teamet vårt beholder den gamle og den nye datoen i 3 år.

Rettslig grunnlag: den rettslige forpliktelsen vår til å beskytte mindreårige (GDPR artikkel 6 nr. 1 bokstav c; DSA artikkel 28) og avtalen med deg (GDPR artikkel 6 nr. 1 bokstav b).

Medlemmer som ble med før 12. desember 2026. Neste gang du logger inn, spør vi om hele fødselsdatoen din. Vi ber deg også om å bekrefte e-postadressen hvis du ikke har gjort det. Vi lagrer året og måneden ved siden av hele datoen, fordi noen av aldersreglene våre bare leser dem.

Samtykke fra en forelder eller foresatt når du er for ung til å samtykke selv i landet ditt. Å be om det, registrere det og kontrollere en forespørsel fra en forelder mot det. Rettslig grunnlag: Loven krever at vi innhenter det, og at vi kan vise at vi har fått det.

Å foreslå skribenter for andre lesere. Vi viser brukernavnet eller pseudonymet ditt, profilbildet og de publiserte fortellingene dine i lister som Nye skribenter på vei opp og Skribenter å følge. Vi gjør det bare når «Foreslå meg og fortellingene mine for andre» er på i Innstillinger › Personvern. Det er på fra starten for voksne og av for alle under 18 år.

Hvis du er for ung til å samtykke selv i landet ditt, må også en forelder eller foresatt si ja. Dette er atskilt fra samtykket til kontoen, og de kan trekke det tilbake når som helst.

Rettslig grunnlag: For voksne er det den berettigede interessen vår i å hjelpe lesere med å finne skribenter. Du kan slå det av når som helst. For medlemmer under 18 år er det samtykket ditt, fordi du slår det på selv. Hvis du er for ung til å samtykke selv i landet ditt, trengs også samtykke fra en forelder eller foresatt.

Å holde folk trygge. Vi leser rapporter, modererer, gir advarsler, stenger kontoer midlertidig, sender begrunnelser og behandler klager. Vi kontrollerer også bilder når de lastes opp, så lenge den kontrollen er på. Rettslig grunnlag: de rettslige forpliktelsene våre etter EU-reglene for plattformer. Det er også den berettigede interessen vår i å holde {{productName}} trygt, særlig for unge.

Å beskytte noen som er i fare. Hvis livet eller sikkerheten til noen er i fare, kan vi dele det som trengs, med politiet eller nødetatene. Rettslig grunnlag: den rettslige forpliktelsen vår til å melde fra om trusler mot liv eller sikkerhet, og å beskytte de vitale interessene til noen.

IP-adresser til politiet. Hvis teamet vårt bekrefter et mistenkt seksuelt bilde av et barn, beholder vi IP-adressene vi har for den kontoen, slik at politiet kan finne hvem som brukte dem. Rettslig grunnlag: den berettigede interessen vår i å beskytte barn.

Kontoer som er stengt med en utestengelse. Vi skjuler kontoen og alt i den for alle unntatt teamet vårt. Vi beholder den som bevis i 12 måneder, slik at vi kan svare på en klage. Vi beholder også e-postadressen i omkodet form, slik at den ikke kan brukes til å bli med igjen så lenge utestengelsen varer.

Når vi stenger kontoen din, sender vi deg en e-post med en lenke til en kopi av opplysningene dine, med fortellingene dine i. Du trenger ikke å be om den. Av det du har laget, utelater vi bare det som er ulovlig å dele. Vi forteller deg hva vi har utelatt, og hvorfor. Kopien inneholder heller ikke opplysninger om andre personer, våre interne notater eller enkelte opplysninger om sikkerhet og trygghet. De mangler i alle nedlastinger av opplysninger. Hvis loven eller en politisak gjør at vi må vente, sender vi kopien senere. Hvis du aldri bekreftet e-postadressen din, kan du skrive til oss fra den adressen, så sender vi deg lenken. Lenken virker i opptil 7 dager. Hvis den ikke virker lenger, kan du be oss om en ny. Rettslig grunnlag for kopien: avtalen vår med deg, vilkårene.

Vi sletter fortellingene, kommentarene, foruminnleggene, meldingene og profilen din 12 måneder etter at utestengelsen begynte. Vi sender deg en e-post 30 dager før. Punkt 5 nevner to tilfeller der vi sletter dem etter 30 dager. Hvis du ber oss om å slette dem tidligere, sender vi deg kopien først og sletter dem innen én måned etter at du ba om det. Når vi har slettet dem, kan vi ikke få dem tilbake, selv om du vinner en klage. Vi beholder utestengelsen, saken om den og den omkodede e-postadressen lenger. Vi beholder også opplysningene som punkt 5 gir en egen tidsgrense. Hvis loven pålegger oss å beholde noe lenger, beholder vi bare det.

Hvis vi opphever utestengelsen, sletter vi den omkodede adressen, og du kan slette kontoen. Du kan protestere mot det vi beholder. Da ser et menneske på grunnene dine og svarer deg. Rettslig grunnlag for det vi beholder: den berettigede interessen vår i å holde utestengte ute og i å kunne vise hvorfor vi stengte kontoen.

Pålegg fra myndigheter. Å følge pålegg om å fjerne innhold og andre pålegg, og å beholde fjernet innhold slik loven krever. Rettslig grunnlag: rettslig forpliktelse.

Sikkerhet og å stoppe spam. Omkodede IP-adresser, IP-adressen fra hver innlogging, grenser for innlogging og grenser mot spam. Rettslig grunnlag: den berettigede interessen vår i å holde kontoer og {{productName}} sikre.

Å holde appen i drift. Oversikten over forespørslene fra appen (over), for å finne og rette feil og for å spore et problem du forteller oss om. Rettslig grunnlag: den berettigede interessen vår i en app som fungerer.

Landet ditt. Vi spør ikke om det. Vi leser det av tilkoblingen din når du oppretter kontoen, og vi leser aldri den nøyaktige posisjonen din. Det bestemmer hvilke aldersgrenser som gjelder for deg: alderen for å bli med, og alderen der en forelder eller foresatt må samtykke hvis du er yngre. Vi bruker det også til å skjule fortellinger som ikke er tilgjengelige der du er. Og vi teller lesninger, likerklikk, kommentarer og medlemmer per land, som summer.

Rettslig grunnlag: den rettslige forpliktelsen vår til å følge aldersreglene der du bor. For den andre bruken er det den berettigede interessen vår i å respektere opphavsretten og vise hva som er populært i hvert land.

Provinsen eller delstaten din, bare i Canada og USA. Noen provinser og delstater har egne aldersregler (se «Aldersgrenser i hvert land»). Når du oppretter kontoen der, leser vi provinsen eller delstaten av tilkoblingen din, slik at de riktige aldersgrensene gjelder. Vi leser aldri den nøyaktige posisjonen din. Vi lagrer den bare hvis stedet har egne aldersregler, og vi bruker den ikke til noe annet.

Noen ganger kan vi ikke se hvilken provins eller delstat du er i. Da gjelder de strengeste aldersgrensene i det landet:

- i Canada må en forelder eller foresatt samtykke hvis du er under 14 år;
- i USA kan du ikke bli med hvis du er under 14 år. En forelder eller foresatt må samtykke hvis du er under 18 år.

Hvis vi tok feil, kan du skrive til oss, så retter vi det. Rettslig grunnlag: den berettigede interessen vår i å følge alderslovene på stedet der du bor, og i å beskytte mindreårige.

Å svare deg. Vi svarer på henvendelser til brukerstøtten og forespørsler om personopplysninger. Rettslig grunnlag for brukerstøtte: avtalen mellom oss (GDPR artikkel 6 nr. 1 bokstav b). Rettslig grunnlag for forespørsler om personopplysninger: den rettslige forpliktelsen vår til å svare på forespørsler om opplysningene dine.

Lærermerker og diplomer. Å kontrollere at du underviser, og å skrive ut diplomer med pseudonymet eller brukernavnet ditt. Rettslig grunnlag: samtykket ditt for lærermerket; avtalen med deg for diplomer (GDPR artikkel 6 nr. 1 bokstav b).

Å beholde foruminnlegg etter at en konto er slettet. For at samtalene fortsatt skal gi mening, blir innleggene igjen under «Slettet konto». Rettslig grunnlag: den berettigede interessen vår i å holde diskusjoner leselige. Du kan be oss om å fjerne personopplysninger i dem.

Å beholde dokumentasjon i tilfelle en tvist. Å beholde rapporter og avgjørelser en begrenset tid etter at de er lukket. Rettslig grunnlag: den berettigede interessen vår i å kunne vise hva som skjedde hvis noen bestrider en avgjørelse.

Å telle hva som fungerer. Vi teller dette som summer, uten informasjonskapsler og uten å spore noen:

- publiserte verk, kapitler og kommentarer;
- lesninger og ferdigleste kapitler;
- nye kontoer, aktive medlemmer og lesere som kommer tilbake;
- skribenter som legger til ord i kapitlene sine, og hvor mange ord de legger til til sammen;
- minutter brukt i appen og på lesing.

For å telle aktive medlemmer lagrer vi én dato per medlem: den siste dagen du brukte appen. Hver ny dag erstatter den gamle, så datoen blir aldri en liste over dager eller sider. Vi sletter datoen 35 dager etter det siste besøket ditt.

For å telle skribenter og ord bruker vi skrivedagene til alle medlemmer. Vi lagrer bare summene, og summene viser aldri hvem som skrev. Vi kan vise summene for en måned på sidene våre, men bare når minst fem medlemmer skrev den måneden.

Vi teller også hvor mange medlemmer hvert land har. Vi kan vise den summen på sidene våre, bare for land med fem medlemmer eller flere. Summen omfatter medlemmer i alle aldre og viser aldri navnet eller alderen til noen.

Rettslig grunnlag: den berettigede interessen vår i å vite hvordan det går med {{productName}}, og i å vise det.

Å slette kontoer som ingen bruker. Til dette lagrer vi en dato til, atskilt fra den over: den siste dagen du logget inn eller brukte appen. Hver ny dag erstatter den gamle. Vi beholder denne datoen så lenge du har en konto. Så lenge ingen bruker en konto, skjer dette:

- vi sender en påminnelse på e-post en gang i året, og hver 3. måned i det femte året;
- etter 5 år sender vi deg en e-post om at kontoen blir avsluttet om 30 dager;
- den dagen den blir avsluttet, sender vi en lenke på e-post for å laste ned en kopi av opplysningene dine. Lenken virker i 14 dager fra den dagen, og du må logge inn for å bruke den;
- deretter sletter vi kontoen og alt i den, på samme måte som når du sletter den selv.

For å beholde kontoen må du logge inn og bruke nettstedet når som helst før det. Det er ikke nok bare å laste ned kopien. Rettslig grunnlag: Vi beholder personopplysninger bare så lenge de trengs (GDPR artikkel 5 nr. 1 bokstav e).

Fortellingsarkivet. Når vi sletter en konto som ikke er i bruk, beholder vi fortellingene, kapitlene og Story Atlas fra den (ikke bilder) i et privat arkiv i 5 år til. Vi gjør det for at skribenten skal kunne få dem tilbake. Ingen leser arkivet, heller ikke teamet vårt. Ingenting arkiveres når du sletter kontoen din selv.

Sammen med fortellingene beholder vi det som gjør at vi kan kjenne igjen skribenten: fødselsåret, pseudonymet og brukernavnet. Vi beholder også e-postadressen i omkodet form (en hashverdi), aldri selve adressen.

For å få fortellingene tilbake åpner du en ny konto med den samme e-postadressen og bekrefter den. Deretter oppgir du fødselsåret og i tillegg pseudonymet, brukernavnet eller tittelen på en fortelling. Tre feil forsøk låser skjemaet i en dag.

Vi sletter arkivet etter 5 år. Vi sletter det tidligere hvis fortellingene blir hentet tilbake, hvis du ber oss om det, eller hvis {{productName}} legges ned. Rettslig grunnlag for arkivet: den berettigede interessen vi og skribenten har i at verkene ikke går tapt (GDPR artikkel 6 nr. 1 bokstav f). Du kan protestere når som helst.

Forslag ut fra det du leser. Når du leser ferdig en fortelling, kan den telle med i «Lignende fortellinger». Listen viser fortellinger som minst 5 av de samme leserne har lest ferdig. Den bruker summer uten navn. Siden Les viser også «Fordi du leste», ut fra fortellingene du har lest ferdig. Dette er på for voksne og av for alle under 18 år. Du kan slå det av eller på i Innstillinger › Personvern. Rettslig grunnlag: den berettigede interessen vår. Medlemmer under 18 år velger selv om de vil slå det på.

Tidssonen og lesedagene dine. Vi bruker tidssonen din til stilletiden, påminnelser, klokkeslettene i e-postene og lesediagrammet ditt. Vi bruker den ikke til noe annet. Hvis vi ikke kjenner den, bruker vi hovedtidssonen i landet ditt. Hvis du ber oss om å telle lesedagene dine, med eller uten dager på rad, lagrer vi også minuttene du leser hver dag, dagsmålet ditt og klokkeslettet for påminnelsen. Ingen andre medlemmer kan se det. Rettslig grunnlag: avtalen med deg. For stilletiden som beskytter medlemmer under 18 år, er det den berettigede interessen vår i å la dem hvile om natten.

Skrivedagene dine. Vi viser deg hvilke dager du skrev, og hvor langt du har kommet i skrivemåneden din. Rettslig grunnlag: avtalen med deg.

Skriver akkurat nå. Profilbildet ditt kan vises i raden «Skriver akkurat nå» på forsiden hvis:

- du er 18 år eller eldre;
- profilen din er åpen for alle;
- du har lagret eller publisert et kapittel de siste 7 dagene.

Hvert ansikt lenker til en profil. Raden viser aldri hva noen skriver, og tallet ved siden av er en sum. Når ingen har skrevet, vises ikke raden. Folk du har blokkert, ser deg aldri der. Vi viser aldri noen under 18 år.

Det er på for voksne. Du kan slå det av når som helst i Innstillinger › Personvern («Vis meg i ‘Skriver akkurat nå’»). Vi lagrer ingenting nytt til dette utenom det valget. Rettslig grunnlag: den berettigede interessen vår i å vise at virkelige mennesker skriver her. Du kan protestere ved å slå det av.

Passnøkler. Med en passnøkkel logger du inn med fingeravtrykk, ansikt eller skjermlås i stedet for et passord. Hvis du legger til en, lagrer vi bare den offentlige nøkkelen og et navn på den. Den offentlige nøkkelen er en kode som lar oss kontrollere at det er deg, og den kan ikke brukes til å logge inn. Navnet gjør at du kan skille passnøklene dine fra hverandre. Fingeravtrykket, ansiktet eller skjermlåsen din forlater aldri enheten din.

Innloggingslenker og koder. Hvis du logger inn med en lenke eller en kode, sender vi den til e-postadressen på kontoen din via Brevo. Den virker én gang og utløper etter en time.

Der vi bygger på en berettiget interesse, kan du protestere, slik vi forklarer i «Rettighetene dine».

Å trekke samtykket tilbake. Vi bygger på samtykket ditt bare for valgfrie tillegg. Du kan trekke det tilbake når som helst ved å skrive til {{privacyEmail}} eller via Kontakt oss. Det vi gjorde før du trakk det tilbake, er fortsatt lovlig. Hvis du vil at vi skal slutte å bruke opplysningene dine til å drive kontoen din, kan du slette kontoen.

Når du er for ung til å samtykke selv i landet ditt. Stedet der du bor, bestemmer hvor gammel du må være for selv å samtykke til at opplysningene dine brukes. Det er 16 år i Romania. «Aldersgrenser i hvert land» viser de andre landene. Hvis du er yngre, må også en forelder eller foresatt samtykke. Vi sender dem en lenke på e-post. Du kan bare lese til de har samtykket. En forelder eller foresatt kan trekke samtykket sitt tilbake når som helst. Da kan du bare lese, og vi forteller dere begge hva som skjer videre.

Beskyttelse for alle under 18 år. Hvis du er under 18 år, starter innstillingene dine på de mest private valgene. Voksne kan aldri sende meldinger til noen under 16 år. Hvis du er 16 eller 17 år, er meldinger fra voksne av hvis du ikke slår dem på, og bare du kan gjøre det. Ingenting på {{productName}} forteller en voksen hvor gammel du er. Du får ingen reklame på e-post, og stilletiden gjelder for varsler.

Automatiske avgjørelser. Vi lar aldri en datamaskin alene ta en avgjørelse om deg som har rettslige eller tilsvarende alvorlige virkninger. Noe er delvis automatisk, og et menneske er alltid tilgjengelig:

- Alderskontrollen. Anslaget til Didit fra en selfie avgjør hvilken aldersgruppe du er i. Hvis resultatet er feil, kan du be noen i teamet vårt om å kontrollere alderen din. De kan be deg om et aldersbevis.

Dette gjør vi aldri. Vi selger ikke opplysningene dine. Vi bruker dem ikke til å velge annonser, ikke for noen. Bare «Fordi du leste» gir deg forslag ut fra fortellingene du har lest ferdig. «Lignende fortellinger» bruker bare summer uten navn. Én bryter stopper begge fra å bruke fortellingene du leser ferdig (se «Forslag ut fra det du leser»).

## 4. Hvem andre som ser det

**Kort sagt**

- Didit, for alderskontrollen.
- Selskapene som drifter {{productName}} og sender e-postene våre, alle med en avtale med oss. De fleste er i EU.
- Vi bruker ikke opplysningene dine til å velge annonser.

**Hele teksten**

Andre folk på {{productName}}. Leserne som innstillingene og aldersgrensene dine tillater, ser det du publiserer, under pseudonymet eller brukernavnet ditt. Folk du sender meldinger til, ser meldingene dine. Medlemmer i rom og klasser ser det du legger ut i det rommet, og læreren din ser det du deler med klassen. Hvis du er voksen og ikke har slått det av, kan besøkende se at du skriver akkurat nå (punkt 3). De ser aldri hva du skriver der.

Skribenter ser leserne sine bare som summer. Når det er færre enn fem lesere, ser de «færre enn 5». Ingen andre ser e-postadressen din, alderen din, fødselsdatoen din eller resultatet av alderskontrollen din.

Søkemotorer og KI-verktøy. Søkemotorer og KI-verktøy, for eksempel KI-søk, kan åpne to ting, slik at folk kan finne dem:

- forsidene til publiserte fortellinger (tittel, pseudonym, baksidetekst og emneord);
- profilene til medlemmer som er 18 år eller eldre.

De selskapene lagrer og bruker det de leser, etter sine egne regler. De kan ikke åpne teksten i kapitlene dine, profilene til medlemmer under 18 år, meldingene dine eller leselistene dine. Vi gir aldri det du skriver, til noen for at de skal trene KI. Rettslig grunnlag: den berettigede interessen vår i å hjelpe lesere med å finne fortellinger og skribenter (GDPR artikkel 6 nr. 1 bokstav f).

Teamet vårt. Bare de i teamet som trenger opplysningene dine i arbeidet sitt, kan se dem. Vi loggfører det når de åpner noe sensitivt, for eksempel hele e-postadressen din, en rapportert melding, et bilde som er holdt tilbake, eller aldersbeviset ditt. De leser private meldinger bare når meldingene er en del av en rapport, eller når loven krever det. Når et menneske kontrollerer alderen din, ser den personen fødselsdatoen din og aldersbeviset du sender. Ingen andre i teamet vårt gjør det.

Selskaper som arbeider for oss. Disse selskapene håndterer opplysninger etter instruksjonene våre, med en avtale som beskytter dem (en databehandleravtale). Bare Didit bruker også noen opplysninger til et eget formål, og linjen deres nedenfor sier hvilke:

- Didit (alderskontroll). Avtalen vår er med Didit Identity, Inc., et selskap i USA. Selve kontrollen skjer i EU (Irland) og lagres der. Didit behandler selfien for å kontrollere alderen din og lagrer bare det som avtalen vår med dem tillater. Didit bruker også noen opplysninger fra kontrollene til å forhindre svindel, i en form som skjuler hvem du er. For den bruken er det Didit som er ansvarlig, ikke vi.
- Supabase (databasen, innloggingen og fillagringen vår), i EU (Irland).
- Cloudflare (drift av nettstedet, gjennom Cloudflare Pages), et amerikansk selskap som er omfattet av EU–US Data Privacy Framework.
- Brevo (sender e-postene våre), i EU.
- Google Workspace (e-postinnboksen vår). Google får e-postene du sender oss. Google er omfattet av EU–US Data Privacy Framework.

- Cloudflare Workers AI (smart søk). Når du søker, gjør Cloudflare søkeordene dine om til tall. Det gjør det samme med de offentlige titlene, baksidetekstene og emneordene til fortellinger. Slik kan vi finne fortellinger som betyr det samme, også når ordene er forskjellige eller feilstavet. Cloudflare gjør dette bare for oss, lagrer ingenting og trener aldri på det. Til søket sender vi aldri kapitteltekst, private meldinger eller noe om deg. Cloudflare er omfattet av EU–US Data Privacy Framework.
- Cloudflare Workers AI (oversettelse av rapporter). Når moderatorene våre ikke kan lese språket i en rapport, kan de få teksten oversatt av en maskin. Cloudflare får den rapporterte teksten, merknadene fra dem som rapporterte den, og en eventuell klage. Hvis en privat melding blir rapportert, får Cloudflare også opptil fem meldinger før den. Vi legger ikke til brukernavn, men teksten kan inneholde navn som folk har skrevet. Cloudflare gjør dette bare for oss og trener aldri på teksten. Cloudflare lagrer ikke teksten, med mindre loven eller selskapets egne vilkår krever det. Det er alltid et menneske som tar avgjørelsen. Cloudflare er omfattet av EU–US Data Privacy Framework.

Tjenester du velger å bruke. Når du logger inn med Google, Microsoft eller Discord, får det selskapet opplysninger etter sine egne personvernregler. Ingenting lastes fra dem før du trykker på knappen deres.

Skoler. Hvis du er med i et klasserom, får skolen opplysningene som læreren håndterer for klassen, for eksempel karakterer og tilbakemeldinger.

Forelderen eller den foresatte. Hvis du er for ung til å samtykke selv i landet ditt, får de forespørselen om samtykke og kan be om opplysningene dine på vegne av deg.

Myndigheter. Vi deler opplysninger med myndigheter bare når loven krever det, eller når livet eller sikkerheten til noen er i fare. Det kan være politiet, påtalemyndigheten, domstoler, PTS (heter Digitaliseringsmyndigheten fra 1. januar 2027), IMY eller andre.

Rådgivere. Advokatene og regnskapsførerne våre, når de trenger det for å gi oss råd, med taushetsplikt.

Opplysninger utenfor EU. De fleste av opplysningene dine blir i EU. Cloudflare er omfattet av EU–US Data Privacy Framework, et sett med personvernregler som amerikanske selskaper slutter seg til. Vi sender opplysninger ut av EU bare i to tilfeller:

- EU-kommisjonen har besluttet at landet beskytter personopplysninger på en ordentlig måte;
- selskapet har signert EU-kommisjonens standardkontrakt, som er faste regler for å beskytte personopplysninger.

Du kan be oss om en kopi av disse garantiene på {{privacyEmail}}.

Alderskontroller utenfor EU. Didit er et selskap i USA, men gjør alderskontrollen i EU (Irland). Noen få av Didits egne leverandører, for eksempel for e-post og feilrapporter, er i USA. Når de håndterer personopplysninger, bruker Didit EU–US Data Privacy Framework eller EU-kommisjonens standardkontrakt.

Annonser. Vi bruker ikke opplysningene dine til å velge annonser, ikke for noen.

## 5. Hvor lenge vi beholder det

**Kort sagt**

- Hver type opplysninger har sin egen tidsgrense, og de står nedenfor. Rapporter beholdes i 3 år etter at de er lukket.
- Når du sletter kontoen din, sletter vi opplysningene og fortellingene dine, bortsett fra det loven sier at vi må beholde. Foruminnleggene dine blir igjen, vist som «Slettet konto».
- Hvis ingen bruker en konto på 5 år, sender vi deg en e-post og avslutter den 30 dager senere. Vi sletter den på samme måte 14 dager etter det. Fortellingene fra den blir liggende i et privat arkiv i 5 år til.

**Hele teksten**

Vi beholder opplysninger bare så lenge vi trenger dem. Deretter sletter systemene våre dem automatisk.

Kontoen din

- Konto- og profilopplysninger: så lenge du har en konto. Når du sletter kontoen din, slår vi den av med en gang og sletter den for godt etter 14 dager, med mindre du ombestemmer deg.
- Innholdet i og profilen til en konto som er stengt med en utestengelse: 12 måneder etter at utestengelsen begynte (30 dager i de to tilfellene nedenfor), eller innen én måned hvis du ber oss om å slette dem. Så lenge en klage, en sak eller et pålegg fra en myndighet er åpent, venter vi med det som saken gjelder. Hvis utestengelsen er eldre enn denne versjonen av erklæringen, begynner de 12 månedene den dagen denne versjonen publiseres.
- Utestengelsen, saken om den og den omkodede e-postadressen: 3 år etter at utestengelsen begynte, eller etter at vi avgjorde klagen din hvis det er senere. Hvis vi bekreftet et seksuelt bilde av et barn: 5 år. Hvis vi stengte kontoen bare fordi du ikke sendte et aldersbevis: 12 måneder. Deretter sletter vi dem.
- Registreringen av at du godtok vilkårene og denne erklæringen, med versjonen og datoen: Vi beholder den etter at kontoen din er slettet, som bevis. Vi sletter den når ingen lenger kan fremme et rettslig krav om den.
- Bruker-ID-en din blir aldri gitt til noen andre, heller ikke etter at kontoen din er slettet.
- Registreringer som aldri blir fullført: Hvis du ikke bekrefter e-postadressen din, minner vi deg på det etter 7 dager. Etter 30 dager sletter vi kontoen og alt i den.
- I et land der loven krever alderskontroll, sletter vi kontoen og alt i den hvis ingen kontroll er godkjent innen 14 dager og du ikke har sendt et aldersbevis. Hvis du har skrevet noe på {{productName}}, sender vi deg en e-post først og venter minst 7 dager etter den. I andre land stenger vi kontoen hvis vi ber om et aldersbevis fordi vi tror at fødselsdatoen din er falsk, og du ikke sender det innen 14 dager. Vi sletter kontoen, utestengelsen og den omkodede e-postadressen etter 12 måneder. Vi sletter også kontoen og alt i den hvis en forelder eller foresatt ikke samtykker innen 14 dager. Også her sender vi deg en e-post først og venter minst 7 dager etter den hvis du har skrevet noe. Hvis en forelder eller foresatt sier nei, sletter vi den med en gang.
- For en konto som vi har stengt, sletter vi innholdet og profilen etter 30 dager i to tilfeller. Enten har vi god grunn til å tro at du ikke er gammel nok til å bli med i landet ditt, eller så må en forelder eller foresatt samtykke og har ikke gjort det. Vi sender deg kopien først. Dette gjelder ikke nye kontoer som venter på svar fra en forelder eller foresatt: For dem gjelder de 14 dagene over.
- De 14 dagene for alderskontrollen begynner når du blir med. De begynner på nytt hvis du flytter til et land der loven krever kontrollen, eller når vi ber deg om et aldersbevis. Hvis det er en forelder eller foresatt som skal sende beviset, venter vi til lenken deres utløper.
- Hvis du ikke er gammel nok til å bli med i landet ditt, lagrer vi ingenting av det du skrev inn.

Alderskontroll

- Resultatet ditt, metoden og datoen: så lenge du har en konto.
- Den midlertidige koblingen mellom kontoen din og økten din hos Didit: slettes så snart resultatet kommer.
- Hos Didit: Vi sletter kontrollen, med bildet, så snart vi har resultatet. Didit sletter alt som er igjen, senest etter 30 dager.

Samtykke fra en forelder eller foresatt

- Registreringen av samtykket: så lenge kontoen finnes. Den sier hvem som samtykket, når, hvilken e-postadresse forespørselen gikk til, og hvilken versjon av denne erklæringen de så.

Det du lager

- Fortellinger, kapitler, kommentarer og bilder: til du sletter dem, eller til kontoen din blir slettet. Det du sletter, blir fjernet fra systemene våre innen 30 dager.
- Foruminnlegg: De blir igjen etter at kontoen din er slettet, vist under «Slettet konto», til en moderator eller rommet fjerner dem.
- Poeng i en klasse, og noteringen av hvilke kapitler du har åpnet der: slettes 30 dager etter at klassen er arkivert, eller når du forlater klassen.
- Private meldinger: slettes når begge har slettet samtalen.
- Kopier i sikkerhetskopier: overskrives innen 30 dager.

Trygghet

- Rapporter, også navnet og e-postadressen til den som rapporterte: 3 år etter at rapporten er lukket, og så slettes de.
- Avgjørelser fra moderatorene, begrunnelser og klager: 3 år etter at saken er lukket, og så slettes de.
- Rapporterte private meldinger, med opptil 20 meldinger før hver av dem: 3 år etter at vi har tatt en avgjørelse, og så slettes de.
- Innhold som er fjernet etter et pålegg om å fjerne terrorinnhold: beholdes i 6 måneder, slik loven krever, med mindre en myndighet ber om lengre tid.
- Innhold i en åpen rettssak: beholdes til saken er slutt.
- Bevis som beholdes til politiet i en sak om sikkerheten til barn: så lenge politiet eller en domstol trenger dem i saken. Deretter sletter vi dem.
- Notater som teamet vårt legger på kontoen din: 3 år fra hvert notat ble skrevet. Vi beholder loggen over hva teamet vårt har gjort, like lenge.
- Et mistenkt seksuelt bilde av et barn: Vi sletter selve bildet med en gang og beholder det aldri. Vi beholder bevisene i 5 år. Bevisene er saken, kontoen og når bildet ble lastet opp og funnet. De omfatter også fingeravtrykket til filen (en SHA-256-hashverdi, en kode som regnes ut fra filen) og en kort beskrivelse fra en moderator til politiet. Vi beholder dem lenger bare hvis politiet ber om dem innen den tiden. IP-adresser har sin egen grense, under «Sikkerhet» nedenfor. Hvis vi senere finner ut at bildet ikke viste dette, sletter vi bevisene med en gang, sammen med IP-adressene. Vi beholder dem bare hvis politiet har bedt om dem. Hvis vi allerede har sagt fra til politiet, forteller vi dem også at avgjørelsen vår var feil.

Sikkerhet

- Oversikten over forespørslene fra appen: 30 dager.
- Hele IP-adressen som Supabase lagrer for en innlogging: til du logger ut på den enheten. Et mistenkt seksuelt bilde av et barn er unntaket (nedenfor).
- Omkodede IP-adresser: slettes etter 30 dager. Et mistenkt seksuelt bilde av et barn er unntaket (nedenfor).
- IP-adresser som beholdes til politiet, når teamet vårt bekrefter et mistenkt seksuelt bilde av et barn: Vi beholder disse IP-adressene, hele og omkodede, i 12 måneder. Vi beholder dem lenger bare hvis politiet ber om dem innen den tiden. Bare de i teamet som arbeider med sikkerheten til barn, kan se dem.
- Listen over enheter du er logget inn på: En enhet står på listen til du logger ut der eller logger ut overalt. Listen forsvinner når du sletter kontoen din.

Forespørsler og brukerstøtte

- Filene med nedlastede opplysninger: slettes 7 dager etter at de er klare.
- Dokumentasjon av forespørsler om personopplysninger: 3 år etter at forespørselen er lukket. Den sier hva det ble spurt om, når, hvordan vi kontrollerte hvem som spurte, og hva vi sendte. Den inneholder ikke filene.
- Henvendelser til brukerstøtten: 2 år etter at henvendelsen er lukket.

Valgfrie tillegg

- Bevis for lærermerket: slettes så snart vi har kontrollert det. Vi beholder bare hvordan du søkte, avgjørelsen vår, datoen og hvem som tok den.
- Aldersbevis: slettes så snart vi har tatt en avgjørelse, senest innen 30 dager. Vi beholder bare resultatet, datoen og hvem som tok avgjørelsen. Hvis en forelder eller foresatt hjalp til, sletter vi e-postadressen deres og lenken innen 30 dager etter at lenken er brukt eller utløpt.
- Tidssonen din: bare den siste, til kontoen din blir slettet.
- Lesedagene dine: Minuttene for hver dag slettes etter 14 dager. Hvis du slår av tellingen, sletter vi minuttene, målet og klokkeslettet for påminnelsen med en gang.
- Skrivedagene dine: 400 dager. Hvis kontoen din slettes før det, sletter vi dem samtidig.
- Diplomer: slettes når kontoen din blir slettet. Koden på diplomet viser da «ikke lenger tilgjengelig».

Dokumentasjon som loven pålegger oss å beholde

- Fakturaer og regnskapsmateriale, hvis sponsorer eller skoler betaler oss: 7 år etter slutten av året de hører til. Den svenske bokføringsloven krever dette.

## 6. Rettighetene dine

**Kort sagt**

- Se opplysningene dine, og last ned en fullstendig kopi fra Innstillinger. Du kan åpne den i andre apper. Du får også fortellingene dine som Word-filer.
- Rett dem, slett dem eller protester mot hvordan vi bruker dem.
- Klag til IMY, den svenske datatilsynsmyndigheten, eller til den der du bor.

**Hele teksten**

Du har disse rettighetene til opplysningene dine. Det er gratis å bruke dem.

- Se opplysningene dine og få en kopi. I Innstillinger kan du laste ned alt du har lagt inn på {{productName}}, i tillegg til kontoopplysningene og bruker-ID-en din. Andre apper kan lese filen. Du kan også laste ned fortellingene dine som Word-filer, én per fortelling eller alle på én gang.
- Ta opplysningene dine med til et annet sted. Den samme nedlastingen gir deg opplysningene i en form som du kan flytte til en annen tjeneste.
- Rett dem. Du kan endre det meste selv i Innstillinger. Spør oss om alt annet.
- Slett dem. Du kan slette kontoen din og opplysningene i den fra Innstillinger, på hvilken som helst enhet eller på nettstedet. Du kan også slette enkelte fortellinger, kommentarer og innlegg når som helst.
- Begrens hvordan vi bruker dem, for eksempel mens vi undersøker noe du har klaget på.
- Protester mot hvordan vi bruker dem, der vi bygger på den berettigede interessen vår. Da slutter vi, med mindre vi har sterke grunner som loven godtar.
- Trekk samtykket ditt tilbake når som helst. Se «Hvorfor vi bruker det».
- Be om at et menneske ser på nytt på en avgjørelse som er tatt med et automatisk verktøy.

Slik spør du. Bruk Innstillinger, Kontakt oss eller {{privacyEmail}}. Vi svarer innen én måned. Hvis en forespørsel er komplisert, kan vi trenge opptil to måneder til. Det forteller vi deg innen den første måneden.

Hvis du spør fra et annet sted enn kontoen din, kontrollerer vi først at du er den du sier du er. Vi sender en lenke til e-postadressen på kontoen din eller ber deg logge inn. Vi sender aldri opplysningene dine til noen annen adresse.

Hvis du er for ung til å samtykke selv i landet ditt. Du kan laste ned dine egne opplysninger fra din egen konto. En forelder eller foresatt kan også be om dem på vegne av deg; vi kontrollerer dem først mot registreringen av samtykket.

Klager. Hvis du mener at vi har gjort noe feil, kan du si fra til oss først hvis du kan. Du kan alltid klage til Integritetsskyddsmyndigheten (IMY), den svenske datatilsynsmyndigheten (imy.se). Du kan også klage til myndigheten der du bor eller arbeider, for eksempel ANSPDCP i Romania (dataprotection.ro).

## 7. Informasjonskapsler og lagring

**Kort sagt**

- Ingen informasjonskapsler som sporer deg.
- Vi lagrer bare det appen trenger for å fungere på enheten din, for eksempel for å holde deg innlogget. Derfor er det ikke noe banner om informasjonskapsler.

**Hele teksten**

Vi bruker ikke informasjonskapsler som sporer deg, og vi lar ikke noen andre spore deg gjennom {{productName}}.

Hva vi lagrer på enheten din. Bare det {{productName}} trenger for å fungere, fordi du ba om å bruke det. Ingenting av det er en informasjonskapsel. Innloggingen din og svarene du gir før du åpner enkelte fortellinger, går til serverne våre med hver forespørsel, slik at vi vet hva vi skal vise deg. Resten blir på enheten din til du sender det, eller til vi lagrer det på kontoen din:

- auth-session: holder deg innlogget. Til du logger ut.
- interface-language: språket du har valgt. Til du endrer det.
- theme-preference, theme-look-choice og theme-shown-look: lys modus eller nattmodus og utseendet du har valgt, slik at siden åpnes med det. Til du endrer dem.
- high-contrast og less-motion: visningsvalgene dine. Til du endrer dem.
- tmc-reading-settings: leseinnstillingene dine, for eksempel tekststørrelse og skrifttype. Til du endrer dem.
- story-reading-language: språkutgaven du har valgt for en fortelling. Til du tømmer lagringen i nettleseren.
- remembered-… (ett element for hver type sted): hvor du var i en fortelling eller i Story Atlas for den, slik at den åpnes der igjen. Vi beholder høyst 200 steder av hver type. Til du tømmer lagringen i nettleseren.
- recent-searches: de siste søkene dine, som bare du ser. Til du tømmer dem.
- story-list-sort: hvordan du sorterte en liste med fortellinger. Slettes når du lukker fanen.
- path-after-sign-up: siden du skal tilbake til etter at du har registrert deg. Slettes når du er tilbake.
- visitor-said-adult: at du sa at du er 18 år eller eldre før du åpnet en 18+-fortelling mens du var logget ut. Til du tømmer lagringen i nettleseren.
- forum-thread-draft:… og writing-drafts: en forumtråd eller et kapittel du ikke er ferdig med å sende. Ingenting går tapt hvis forbindelsen blir brutt. Slettes når det har nådd oss.
- tmc-atlas-visits, atlas-storyline-view og atlas-tree-swipe-seen: hvilke tips i Story Atlas du har sett, og visningen du har valgt. Til du tømmer lagringen i nettleseren.
- website-content:…: den siste kopien av en side på nettstedet som du åpnet, og som vises hvis siden ikke kan lastes. Til en nyere kopi erstatter den.
- reader-counted-chapters, forum-counted-threads og tmc-atlas-visit-counted: at dette besøket allerede har telt et kapittel, en tråd eller et besøk i Story Atlas. Slik teller vi ingenting to ganger. Slettes når du lukker fanen.
- closed-notices: meldingene du har lukket øverst på siden. Slettes når du lukker fanen.
- offer-banner-hidden: tilbudet du har lukket øverst på siden. Til du tømmer lagringen i nettleseren.
- joinPrompt.visit og joinPrompt.notNow: om vi allerede har spurt om du vil bli med, og at du svarte «Ikke nå». Slik spør vi deg ikke for ofte. Den første slettes når du lukker fanen. Den andre blir værende til du tømmer lagringen i nettleseren.
- kept-sketch: det du skrev i det lille skrivefeltet på forsiden, slik at det blir et utkast i den nye kontoen din. Slettes når du registrerer deg. Vi bruker det ikke etter 30 dager.
- reading-place-before-sign-in: hvor du var i en fortelling før du logget inn, slik at den havner i biblioteket ditt. Slettes når du logger inn. Vi bruker det ikke etter en dag.
- social-sign-up-answers: svarene dine fra registreringen, også fødselsdatoen din, mens du er hos Google, Microsoft eller Discord. Slettes når du kommer tilbake eller lukker fanen.
- visitor-said-mature og visitor-said-historical: at du godtok å åpne en fortelling med innhold for voksne eller et historisk dokument mens du var logget ut. Slettes når du lukker fanen.
- finish-account-shown-…: at vi har vist deg siden «Gjør ferdig kontoen» under dette besøket. Slettes når du lukker fanen.
- recipe-ticks:… og cook-view:…: ingrediensene du har krysset av i en oppskrift, og steget du er på. Avkryssingene blir værende til du fjerner dem. Vi glemmer steget etter 12 timer.
- canva-trip: hvilken fortelling du lager et omslag til, mens du er hos Canva. Slettes når du lukker fanen.
- staleBuildReloadAt: når siden sist ble lastet på nytt for å hente en nyere versjon av {{productName}}. Slettes når du lukker fanen.
- staff-…: hvordan teamet vårt har ordnet sine egne sider. Bare teamet har disse.

Hva vi ikke lagrer. Ingen informasjonskapsler for reklame, ingen for analyse og ingenting som følger deg på andre nettsteder. Vi teller besøk uten informasjonskapsler.

Fordi alt vi lagrer, trengs for at {{productName}} skal fungere, krever ikke loven at vi spør først. Derfor er det ikke noe banner om informasjonskapsler.

Hvert nytt skript eller element som lagres, blir kontrollert før det tas i bruk, slik at denne listen alltid stemmer.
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
  legal_documents.id, '1.1', 'nb', $legal_text$Retningslinjer for fellesskapet$legal_text$,
  $legal_text$## Kort sagt

- Skriv fritt, og behandle folk med omtanke.
- En fortelling kan vise alt en god fortelling trenger. Den kan ikke brukes til å skade virkelige mennesker.
- Hold alle trygge, særlig dem som er under 18 år.
- Legg ut dine egne verk, sett ærlige aldersgrenser, og merk fanfiksjon, parodi og hjelp fra KI.
- Rapporter det som er galt. Et menneske leser hver rapport.

## Hvorfor vi har regler

{{productName}} er et sted å skrive, og mørke, merkelige og vonde fortellinger er også velkomne. Folk legger bare ut tekster og sier det de mener, når de føler seg trygge. Derfor gir disse retningslinjene fortellingene dine stor frihet og ber deg behandle andre med omtanke.

De gjelder overalt: i fortellinger, kapitler, kommentarer, forum, rom, profiler, brukernavn, bilder og private meldinger. De gjelder på samme måte for det du har laget selv, og det som er laget med KI. De gjelder også for kontoene til teamet vårt.

## 1. Fiksjon er fri, mennesker er virkelige

**Kort sagt**

- Fortellinger kan utforske vold, grusomhet, sorg, overgrep og kriminalitet.
- En fortelling kan ikke seksualisere barn, lære bort hvordan man gjør virkelig skade, eller gå etter virkelige mennesker.

**Hele teksten**

Karakterer kan hate, og fortellere kan gjøre forferdelige ting. Et dikt kan handle om fortvilelse uten å gi noen trøst. Alt dette er velkomment her når du setter en ærlig aldersgrense og merker det ærlig.

Politiske ideer av alle slag er også velkomne. Du kan diskutere dem, kritisere dem eller vise dem i en fortelling, også gjennom karakterer som tror på dem. Den samme regelen gjelder for alle sider. Du kan ikke bruke en fortelling, et dikt eller et innlegg til å spre hat eller drive folk mot det.

Vi stiller ett spørsmål om mørkt innhold. Er det der for å fortelle noe, eller for å skade? Innhold er ikke tillatt, uansett aldersgrense, når det:

- seksualiserer noen under 18 år, på noen måte (punkt 3);
- gir virkelige, brukbare instruksjoner for å gjøre alvorlig skade. Eksempler er å lage våpen eller sprengstoff, metoder for selvmord eller selvskading eller å skjule overgrep;
- hyller eller rekrutterer til terrorgrupper, voldelige ekstremistiske grupper eller virkelige angrep;
- fremmer ekstremisme for dens egen skyld, fra hvilken som helst side;
- oppfordrer til hat, diskriminering eller vold mot folk på grunn av den de er, hatkriminalitet inkludert;
- angriper, truer eller seksualiserer en virkelig person, eller deler private opplysninger om dem;
- bare finnes for å sjokkere eller fornedre, uten noen fortelling rundt.

## 2. Vær snill mot folk

**Kort sagt**

- Snakk om teksten, ikke om skribenten.
- Ingen trakassering, trusler eller hat.

**Hele teksten**

Ærlige tilbakemeldinger hjelper skribenter med å utvikle seg. Si hva som fungerte, og hva som ikke gjorde det, og vær konkret. Ikke angrip personen.

Ikke tillatt:

- mobbing, trakassering, fornærmelser eller å få andre til å gå løs på noen;
- trusler av alle slag, også «vitser» som høres ut som trusler;
- hat, det vil si å angripe eller nedverdige folk på grunn av hudfarge eller etnisk opprinnelse, nasjonalitet, religion, funksjonsnedsettelse, kjønn, kjønnsidentitet, seksuell orientering, alder eller andre lignende egenskaper;
- å følge etter noen rundt på {{productName}} etter at de har blokkert deg, eller å bruke en annen konto for å nå dem;
- brukernavn, pseudonymer eller profilbilder som er hatefulle eller seksuelle, eller som gir seg ut for å være teamet vårt eller {{productName}}.

## 3. Hold folk trygge

**Kort sagt**

- Ikke noe seksuelt innhold som involverer noen under 18 år, virkelige eller oppdiktede.
- Ingen grooming. Voksne sender aldri meldinger til noen under 16 år.
- Ingen private opplysninger om noen uten at de har gitt lov.

**Hele teksten**

{{productName}} har både unge og voksne lesere og skribenter. Å holde unge trygge kommer først. Vi tillater aldri det som står nedenfor, og vi melder det til myndighetene der loven sier det:

- Seksuelt innhold som involverer noen under 18 år, virkelige eller oppdiktede, i ord eller bilder. Fortellinger kan handle om overgrep og tvang og hva det gjør med mennesker. Karakterer som er 16 eller 17 år, kan være kjærester, ha følelser og kysse. Fortellingen kan si at noe har skjedd mellom dem. Men ingen fortelling får skildre en seksuell handling som involverer noen under 18 år, ikke engang på en mild måte. Ingen fortelling får framstille noen under 18 år på en erotisk måte. Dette gjelder også fortellinger om overgrep: Si at det skjedde, men ikke skildre handlingen. Sett aldersgrensen Unge voksne eller Voksne på en fortelling hvis den handler om overgrep eller tvang, eller sier at noe seksuelt har skjedd. Legg også til en innholdsmerknad.
- Grooming: at en voksen prøver å bygge opp et privat forhold til noen under 18 år. For eksempel ber den voksne om bilder, personlige opplysninger eller hemmelighold, eller ber dem om å gå over til en annen app.
- Å dele eller true med å dele intime bilder av noen.
- Reelle trusler om å skade noen, eller planer om det.

Bilder. Du kan laste opp alle bilder som ikke viser en virkelig person, og som aldri viser nakenhet eller noe seksuelt. Dette gjelder også fortellinger for Voksne og tegninger.

Private opplysninger. Ikke del adressen, telefonnummeret, e-postadressen, skolen, det ekte navnet eller bilder av noen uten at de har gitt lov. Hvis du er under 18 år, bør du holde dine egne unna profilen din og offentlige innlegg.

Meldinger. Voksne kan aldri sende meldinger til noen under 16 år. Hvis du er 16 eller 17 år, er meldinger fra voksne av hvis du ikke slår dem på. Ingen på {{productName}} kan se hvor gammel du er.

Rom. Rom som er laget av noen under 16 år, er bare for dem som er under 16 år. Rom som er laget av noen som er 16 år eller eldre, er bare for dem som er 16 år eller eldre. Klasserom er bare for inviterte, med læreren og elevene sammen.

Selvskading og selvmord. Fortellinger kan utforske dette med omtanke og riktig aldersgrense. Ingenting får oppfordre til det eller vise hvordan man gjør det. Hvis noen forteller deg at de er i fare, kan du rapportere det, så hjelper vi til. Hvis det haster: Ring nødnummeret der du er. I Norge er det 113 for ambulanse, 112 for politi og 110 for brann.

Svindel og ulovlige varer. Ikke prøv å få penger, passord eller personlige opplysninger fra folk. Ikke selg eller reklamer for noe ulovlig, for eksempel narkotika eller våpen.

## 4. Dine egne verk, ærlig merket

**Kort sagt**

- Ikke kopier det andre har skrevet.
- Fanfiksjon, parodi og fiksjon om virkelige personer har egne regler.
- Sett aldersgrensen ut fra den sterkeste delen. En aldersgrense gjør aldri forbudt innhold tillatt.

**Hele teksten**

Legg ut dine egne verk. Ikke kopier tekster eller bilder som andre har laget, og gi dem ut for å være dine. Korte sitater er greit hvis du oppgir forfatteren og kilden. Hvis en fortelling kopierer et utgitt verk, kan leserne rapportere den som «Kopiert fra et utgitt verk». Hvis vi bekrefter det, legger vi til en merknad eller fjerner fortellingen.

Fanfiksjon og parodi er velkomne når de er din egen tekst, ikke blir solgt og ikke kopierer lange utdrag av originalen. Merk dem, og ikke lat som om de er offisielle.

Fiksjon om virkelige offentlige personer er tillatt når den er tydelig merket som fiksjon. Den får aldri være seksuell, dele private opplysninger eller gå etter privatpersoner.

KI. Si om KI har hjulpet til: «Ingen KI», «KI til idémyldring eller disposisjon» eller «Delvis skrevet av KI».

Aldersgrenser. Sett aldersgrensen på hver fortelling ut fra den sterkeste delen. Hvis du er usikker, velger du den høyeste. Hvis en aldersgrense er for lav, kan vi heve den, og vi forteller deg hvorfor. Vi senker aldri din.

- **For alle.** Hvem som kan lese: alle som er gamle nok til å bli med, og fin å bruke i klassen. Kan inneholde: mild vold og fare, noe banning, romantikk uten seksuelle detaljer, triste eller skumle temaer.
- **Unge voksne.** Hvem som kan lese og publisere: de som er 16 år eller eldre. Kan inneholde: grov banning, mer intens vold, sex som nevnes, men ikke skildres, narkotika og alkohol. Kan også inneholde selvskading som er behandlet med omtanke, med en innholdsmerknad der det trengs.
- **Voksne.** Hvem som kan lese og publisere: de som er 18 år eller eldre. Kan inneholde: detaljert sex mellom voksne, grafisk vold, sjangeren Erotikk (som alltid gir aldersgrensen Voksne).
- **Aldri, uansett aldersgrense:** seksuelt innhold som involverer noen under 18 år, virkelige instruksjoner for å gjøre skade, hat mot eller trakassering av virkelige mennesker, bilder som viser nakenhet eller noe seksuelt.

## 5. Spill ærlig

Ikke lat som om du er populær, og ikke juks. Vi tillater ikke:

- roboter eller ekstra kontoer;
- å bytte lesninger, likerklikk eller følgere;
- å kjøpe eller selge lesninger, følgere eller kontoer;
- spam, kjedemeldinger eller å følge mange kontoer på én gang;
- å legge ut den samme fortellingen mange ganger;
- emneord som ikke passer til en fortelling;
- fortellinger eller innlegg som bare er laget for å sende folk til et annet nettsted.

## 6. Hvis du ser noe som er galt

**Kort sagt**

- Bruk Rapporter. Et menneske leser hver rapport.
- Blokker hvem som helst, når som helst.

**Hele teksten**

Alle fortellinger, kapitler, kommentarer, profiler, rom, tråder, innlegg, bilder og meldinger har en Rapporter-knapp. Har du ikke konto? Bruk det åpne rapportskjemaet. Det tar imot alle slags rapporter, også om opphavsrett og om sikkerheten til et barn. Vi bekrefter at vi har fått rapporten din, og forteller deg hva vi har bestemt.

Du kan blokkere hvem som helst fra profilen deres eller en samtale. De kan ikke sende deg meldinger, nevne deg eller følge deg. Vi forteller dem det ikke.

Vi forteller aldri den du rapporterer, hvem som rapporterte. Du kan rapportere noe om sikkerheten til et barn uten å oppgi navnet ditt.

Hvis du tror at noen har brutt reglene, kan du rapportere det. Ikke heng dem ut med navn, gjør dem til skamme eller få andre til å gå løs på dem. Rapporter ærlig. Å rapportere den samme personen gang på gang uten grunn er også et brudd på reglene, og vi kan sette rapporteringen din på pause en stund.

## 7. Hvis du bryter reglene

**Kort sagt**

- Regelbrudd kan føre til at en konto blir stengt med en gang, uten advarsel.
- Brudd på loven eller sikkerhetsreglene gjør det alltid.
- For alt annet gir vi vanligvis en advarsel først. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd.
- Vi forteller deg alltid hvorfor, og du kan klage.

**Hele teksten**

Stengt med en gang. Dette gjør at kontoen blir stengt med en gang, uten advarsel:

- seksuelt innhold som involverer et barn, eller grooming;
- terrorinnhold;
- reelle trusler;
- å dele intime bilder;
- en falsk fødselsdato;
- å skjule hvor du er når du blir med, for eksempel med en VPN;
- å omgå en alderskontroll, samtykket fra en forelder eller foresatt eller en utestengelse;
- å bruke kontoen eller identiteten til noen andre;
- å kjøpe eller selge kontoer.

Hvis vi må kontrollere noe først, for eksempel en oversettelse, stenger vi kontoen midlertidig til vi har kontrollert det.

Vi kan si fra til politiet.

Advarsler først. For resten av disse retningslinjene prøver vi først å forstå hva som har skjedd. Vi ser på hvor alvorlig det er, om det har skjedd før, hvilken skade det gjorde, og om det ser ut til å være med vilje. Hvis innholdet er greit, gjør vi ingenting.

Hvis det bryter reglene, kan vi legge til merking eller en merknad, heve aldersgrensen eller begrense hvem som ser det. Vi kan også fjerne det, eller akkurat den delen som bryter reglene. Hvert brudd er også en anmerkning, og en anmerkning blir stående på kontoen i 12 måneder:

1. Første anmerkning: en advarsel, og vi forklarer hva du må endre.
1. Andre anmerkning: en advarsel og en begrensning i 7 dager, for eksempel ingen kommentarer eller meldinger.
1. Tredje anmerkning: en advarsel, og kontoen er midlertidig stengt i 30 dager. Du kan fortsatt logge inn, lese, klage og laste ned opplysningene dine, men ikke skrive innlegg, kommentarer eller meldinger.
1. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd. Du har ikke lov til å åpne en ny så lenge utestengelsen varer. Punkt 15 i vilkårene sier hvor lenge det er.

Ved et alvorlig brudd kan vi hoppe over steg.

Vi forteller deg alltid hva vi gjorde, hvorfor, og om et automatisk verktøy var involvert. Du kan be oss se på saken igjen innen seks måneder. Når det er mulig, er det en annen moderator som avgjør. Punkt 8 og 9 i vilkårene har alle detaljene.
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
  legal_documents.id, '1.2', 'nb', $legal_text$Kontakt og juridiske opplysninger$legal_text$,
  $legal_text$## Kort sagt

- Brukere: {{contactEmail}} eller Kontakt oss i Innstillinger.
- Myndigheter: ett kontaktpunkt på e-post eller gjennom rapportskjemaet.
- Pålegg om å fjerne terrorinnhold: gjennom rapportskjemaet; vi følger dem innen én time.
- Opplysningene dine: {{privacyEmail}}.
- Hvem som helst kan rapportere ulovlig innhold, med eller uten konto.

## 1. For brukere

**Kort sagt**

- Skriv til {{contactEmail}} med et spørsmål, et problem eller en klage. Et menneske svarer innen én måned.
- Er du logget inn? Da kan du også bruke Kontakt oss i Innstillinger, Hjelp eller bunnteksten.
- Språk: rumensk og engelsk.

**Hele teksten**

Alle som bruker {{productName}}, kan kontakte oss her.

Spørsmål, problemer eller klager: Skriv til {{contactEmail}}. Du trenger ikke en konto.

Er du logget inn? Bruk Kontakt oss i Innstillinger, Hjelp eller bunnteksten. Vi sender deg en e-post som bekrefter at vi har fått meldingen, og gir den et referansenummer. Ta vare på nummeret i tilfelle du skriver igjen om det samme.

Et menneske svarer. Teamet vårt leser og svarer på meldinger, ikke bare et automatisk system. Vi svarer innen én måned, som regel mye raskere.

Vil du rapportere innhold? Bruk Rapporter-knappen eller det åpne rapportskjemaet, for de når moderatorene våre med en gang.

Språk: rumensk og engelsk.

## 2. For myndigheter

**Kort sagt**

- Kontaktpunkt for nasjonale myndigheter, EU-kommisjonen og Det europeiske rådet for digitale tjenester: {{authoritiesEmail}}.
- Språk: rumensk, engelsk og svensk.

**Hele teksten**

Dette er det felles kontaktpunktet vårt for myndigheter etter forordningen om digitale tjenester (forordning (EU) 2022/2065, artikkel 11). Det er for myndighetene i EU-landene (medlemsstatene), EU-kommisjonen og Det europeiske rådet for digitale tjenester.

E-post: {{authoritiesEmail}}. Du kan også bruke rapportskjemaet vårt og velge «Pålegg om fjerning fra en myndighet» for å sende et pålegg om å fjerne innhold.

Du kan sende to slags pålegg til den samme adressen:

- pålegg om å gripe inn mot ulovlig innhold (artikkel 9);
- pålegg om å gi opplysninger (artikkel 10).

Vi bekrefter at vi har fått pålegget, og forteller deg hva vi gjorde, og når.

Språk: rumensk, engelsk og svensk.

Hvem som driver {{productName}}, og postadressen vår står under «Hvem som driver {{productName}}» på denne siden.

## 3. Pålegg om å fjerne terrorinnhold

**Kort sagt**

- Send pålegg om å fjerne innhold gjennom rapportskjemaet vårt. Velg «Pålegg om fjerning fra en myndighet».
- Vi følger et pålegg om å fjerne innhold innen én time etter at vi har fått det.
- Språk: rumensk, engelsk og svensk.

**Hele teksten**

Dette er kontaktpunktet vårt for pålegg om å fjerne innhold etter forordning (EU) 2021/784, artikkel 15. Den forordningen handler om å hindre spredning av terrorinnhold på nett.

Slik sender du et pålegg: Bruk rapportskjemaet vårt, og velg «Pålegg om fjerning fra en myndighet». Du trenger ikke en konto. Skjemaet bekrefter med en gang at vi har fått pålegget, med klokkeslettet vi fikk det. Hvis skjemaet er utilgjengelig, kan du skrive til {{authoritiesEmail}}.

Innen én time. Vi fjerner innholdet innen én time etter at vi har fått et pålegg om det, eller vi sperrer tilgangen til det i alle EU-land. Noen i teamet vårt har alltid vakt for å gjøre dette.

Etter fjerningen beholder vi det fjernede innholdet og data som hører til det, i seks måneder, slik forordningen krever. Vi sier fra til den som la det ut, med mindre dere ber oss om å la være.

Språk: rumensk, engelsk og svensk.

## 4. Personopplysningene dine

**Kort sagt**

- Alt om opplysningene dine: {{privacyEmail}}.

**Hele teksten**

Skriv til {{privacyEmail}} om alt som gjelder personopplysningene dine. Du kan be om å få se, laste ned, rette eller slette dem.

Du kan også gjøre det meste selv i Innstillinger, eller bruke Kontakt oss. Vi svarer innen én måned.

Med størrelsen vår trenger vi ikke å utnevne et personvernombud. Spørsmål om opplysningene dine går til {{privacyEmail}}.

Mer i personvernerklæringen vår.

## 5. Rapporter ulovlig innhold

**Kort sagt**

- Hvem som helst kan rapportere innhold gjennom det åpne rapportskjemaet. Du trenger ikke en konto.

**Hele teksten**

Bruk det åpne rapportskjemaet hvis du mener at innhold er ulovlig eller bryter reglene våre. Du trenger ikke en konto. Er du logget inn? Bruk Rapporter-knappen ved siden av innholdet.

For en rapport om ulovlig innhold ber skjemaet om:

- den nøyaktige lenken;
- hvorfor du mener at det er ulovlig;
- navnet og e-postadressen din;
- en erklæring om at du rapporterer i god tro, det vil si at du ærlig mener at rapporten er sann.

Du trenger ikke å oppgi navnet ditt når du rapporterer om seksuelle overgrep mot barn.

Vi bekrefter at vi har fått rapporten din. Et menneske leser den, og vi forteller deg hva vi har bestemt.

Er noen i fare akkurat nå? Ring først nødnummeret der du er. I Norge er det 113 for ambulanse, 112 for politi og 110 for brann. Rapportskjemaet viser nødnumrene og hjelpetelefonene i landet ditt.

Punkt 7, 8 og 9 i vilkårene forklarer hvordan vi behandler rapporter.

## 6. Hvem som driver {{productName}}

**Kort sagt**

- {{operatorName}}, grunnlegger, som privatperson.

**Hele teksten**

- Drives av: {{operatorName}}, grunnlegger, som privatperson.
- Adresse: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Sverige.
- E-post: {{contactEmail}}, eller Kontakt oss.

Ingen selskaper driver {{productName}} i dag. Hvis et selskap overtar senere, sier vi fra til deg før det skjer. Da vil navnet, organisasjonsnummeret, adressen og mva-nummeret stå her.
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
  legal_documents.id, '1.1', 'nb', $legal_text$Tilgjengelighetserklæring$legal_text$,
  $legal_text$## Kort sagt

- Målet vårt er å oppfylle WCAG 2.2 på nivå AA, de internasjonale reglene for nettsteder som alle kan bruke.
- Ingen utenfra har kontrollert oss ennå. Automatiske tilgjengelighetskontroller kjøres ved hver endring.
- Si fra til oss hvis noe er vanskelig å bruke, så svarer et menneske.
- Ingen informasjonskapsler som sporer deg, og ingen sporingsskript utenfra.

## 1. Målet vårt

**Kort sagt**

- Målet vårt er å oppfylle WCAG 2.2 på nivå AA på nettstedet og i nettappen nå. Appene får det samme målet når de kommer.

**Hele teksten**

Vi vil at alle skal kunne lese og skrive på {{productName}}. Det gjelder også folk som bruker skjermleser, tastatur, forstørring, talestyring eller andre hjelpemidler.

Målet vårt er retningslinjene for tilgjengelig nettinnhold, Web Content Accessibility Guidelines (WCAG) 2.2, på nivå AA. Denne erklæringen omfatter nettstedet og nettappen til {{productName}} på {{siteUrl}}. Appene til {{productName}} er ikke ute ennå. De får det samme målet, og denne erklæringen vil omfatte dem også.

Dette gjør vi for å komme dit:

- alle skjermbilder fungerer med bare tastaturet, med synlig fokus;
- alle knapper og felt har et navn som skjermlesere kan lese;
- alle bilder har en alternativ tekst (en kort beskrivelse med ord), som skribenter må legge til når de laster opp et bilde;
- tekst og knapper oppfyller kravene til fargekontrast i WCAG, i lys modus og nattmodus;
- tekst er ekte tekst, aldri et bilde av tekst, også titlene på omslagene til fortellingene;
- hver endring kontrolleres med automatiske tilgjengelighetstester før den publiseres.

Loven. EUs tilgjengelighetsdirektiv er direktiv (EU) 2019/882. I Romania er det lov 232/2022. I Sverige er det lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Reglene har siden 28. juni 2025 gjeldt for noen tjenester som selges til forbrukere, for eksempel nettbutikker og e-bøker.

Mikrobedrifter (svært små bedrifter) som leverer tjenester, er unntatt. Én person driver {{productName}} i dag, så reglene i loven om tjenester gjelder ikke for oss ennå. Målet vårt er WCAG 2.2 AA likevel. Mange av leserne og skribentene våre er unge, og alle skal kunne være med.

Vi laget denne erklæringen 31. oktober 2026 og gikk sist gjennom den 22. desember 2026.

## 2. Hva vi har testet

**Kort sagt**

- Ingen utenfra har kontrollert oss ennå. Automatiske tilgjengelighetskontroller kjøres ved hver endring.

**Hele teksten**

Vi har ikke hatt en uavhengig tilgjengelighetsrevisjon ennå. En revisjon er en full kontroll utført av noen utenfor teamet vårt. Vi publiserer resultatene her når vi har dem.

Automatiske tilgjengelighetstester (axe) kontrollerer hver endring før den publiseres. De kontrollerer hovedsidene i bredden til mobil, nettbrett og datamaskin, i lys modus og nattmodus, på rumensk og engelsk.

## 3. Kjente mangler

**Kort sagt**

- Vi har ikke en full liste ennå. Hvis noe er vanskelig å bruke, kan du si fra til oss, så fører vi det opp her.

**Hele teksten**

Vi har ikke en full liste ennå. Hvis du møter en hindring, kan du si fra til oss. Vi fører den opp her med en planlagt dato for når den skal være rettet.

Deler vi ikke har full kontroll over. Noen deler av {{productName}} kommer fra andre selskaper, for eksempel innlogging med Google, Microsoft eller Discord. Vi velger tjenester som tar tilgjengelighet på alvor. Vi sender videre alle problemer du forteller oss om.

Siden for alderskontroll hos Didit, som bare brukes der alderskontrollen gjelder, kommer også fra et annet selskap.

## 4. Si fra om en hindring

**Kort sagt**

- Skriv til {{contactEmail}}, eller bruk kontaktskjemaet i Innstillinger.
- Vi svarer innen 10 arbeidsdager.

**Hele teksten**

Hvis noe på {{productName}} er vanskelig eller umulig for deg å bruke, kan du si fra til oss.

Slik når du oss:

- skriv til {{contactEmail}};
- eller bruk Kontakt oss i Innstillinger, Hjelp eller bunnteksten.

Fortell oss hvilken side eller oppgave det gjelder, og hva som skjedde. Fortell oss gjerne hvilken enhet og hvilket hjelpemiddel du bruker. Et menneske leser hver melding. Vi svarer innen 10 arbeidsdager og forteller deg hva vi kommer til å gjøre, og når. Hvis vi ikke kan rette det raskt, hjelper vi deg med å få innholdet eller løse oppgaven på en annen måte.

Hvis du ikke er fornøyd med svaret vårt, kan du klage til myndigheten der du bor. I Sverige er det PTS (heter Digitaliseringsmyndigheten fra 1. januar 2027), som kontrollerer tilgjengeligheten til tjenester på nett. I Romania er det ANPC, forbrukermyndigheten. I andre land kan du spørre forbrukermyndigheten din.

## 5. Ingen sporing

**Kort sagt**

- Vi bruker ingen informasjonskapsler som sporer deg, og ingen sporingsskript utenfra.
- Hvert nytt skript eller element som lagres, blir kontrollert før det tas i bruk.

**Hele teksten**

Vi bruker ingen informasjonskapsler som sporer deg, og ingen sporingsskript utenfra. Det er også bra for tilgjengeligheten. Færre skript betyr raskere sider og færre vinduer som spretter opp og er i veien for skjermlesere og tastatur.

Det er ikke noe banner om informasjonskapsler, fordi vi bare lagrer det {{productName}} trenger for å fungere, for eksempel for å holde deg innlogget.

Hvert nytt skript, hver ny informasjonskapsel og hvert nytt element som lagres, blir kontrollert automatisk før det tas i bruk. Hvis det ikke står på den godkjente listen vår, blir det ikke tatt i bruk. Detaljene står i personvernerklæringen vår, under «Informasjonskapsler og lagring».
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
