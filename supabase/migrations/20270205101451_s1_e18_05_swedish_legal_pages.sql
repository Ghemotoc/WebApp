/*
 * Migration: the five legal pages in Swedish: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-05).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until Swedish opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages sv, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/668-swedish-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'sv', $legal_text$Användarvillkor$legal_text$,
  $legal_text$## I korthet

- Det här är avtalet mellan dig och {{operatorName}}, grundaren som driver {{productName}}.
- Ange ditt riktiga födelsedatum när du går med. Om det visar sig vara falskt stänger vi kontot.
- Det du skriver är ditt. Du ger oss en begränsad och kostnadsfri rätt att visa det, och den upphör när du raderar det. Vi använder det aldrig för att träna AI.
- Sätt ärliga åldersgränser på dina berättelser och följ Riktlinjerna för gemenskapen.
- En människa läser varje anmälan. Vi kan dölja eller begränsa innehåll eller ta bort en olaglig del, men vi ändrar aldrig dina ord, och vi berättar alltid varför.
- Du kan överklaga alla beslut, och du behåller alla rättigheter som lagen ger dig som konsument.

## Det här tror vi på

Den som skriver äger sina texter. På {{productName}} kan vem som helst skriva, bli läst och prata om berättelser. Ingen ska behöva ge upp sina verk, bli spårad eller känna sig otrygg för att göra det. De här villkoren säger vad vi gör, vad vi aldrig gör och vad vi ber dig om.

## 1. Det här avtalet

**I korthet**

- De här villkoren, integritetspolicyn och Riktlinjerna för gemenskapen är ett och samma avtal.
- Du godkänner dem när du skapar ett konto. Besökare som bara läser godkänner de delar som handlar om att använda webbplatsen.

**Hela texten**

De här villkoren är avtalet mellan dig och {{operatorName}} (”vi”, ”oss”), som driver {{productName}} som privatperson. Om ett företag tar över {{productName}} längre fram berättar vi det för dig innan det sker. Avtalet går då över till företaget på samma villkor. Våra kontaktuppgifter finns på kontaktsidan.

Integritetspolicyn och Riktlinjerna för gemenskapen är en del av avtalet. Vissa funktioner har egna regler, till exempel en tävling eller ett klassrum. Vi visar dig de reglerna innan du använder funktionen. De kompletterar de här villkoren. De tar aldrig ifrån dig en rättighet som villkoren ger dig.

Om du läser på {{productName}} utan konto gäller avsnitt 6, 7, 8 och 16 också för dig.

## 2. Vem kan gå med

**I korthet**

- Hur gammal du måste vara för att gå med beror på vilket land du bor i. Listan ”Åldersgränser per land” under villkoren visar det.
- Vi frågar efter hela ditt födelsedatum. Det måste vara sant. Ingen annan på {{productName}} ser det.
- I Storbritannien, Australien och Brasilien kontrollerar Didit också din ålder när du går med. Vi sparar bara resultatet.
- Om ditt födelsedatum visar sig vara falskt stänger vi kontot.
- Om du enligt lagen i ditt land är för ung för att själv samtycka till hur dina uppgifter används (16 år i Rumänien) måste en förälder eller vårdnadshavare också säga ja.

**Hela texten**

Ålder. Hur gammal du måste vara för att gå med beror på vilket land du bor i. ”Åldersgränser per land”, under villkoren, visar alla regler vi följer. Om du inte är gammal nog att gå med kan du inte skapa ett konto, och vi sparar inget av det du skrev in. Du kan försöka igen när du är gammal nog.

Ditt land. Vi frågar inte vilket land du bor i. Vi läser av det från din anslutning när du skapar ditt konto. Sedan gäller det landets regler för ditt konto. Om du flyttar, eller om vi har fått fel land, berätta det för oss via Kontakta oss.

Dölj inte var du är när du skapar ditt konto, till exempel med en VPN. Om du gör det kan vi komma att följa fel lands regler. Det är ditt ansvar, inte vårt. Du måste ändå följa åldersreglerna i landet där du bor. Vi kan stänga ditt konto om vi upptäcker att du dolde var du var, med en VPN eller på något annat sätt.

Utanför Storbritannien, Australien och Brasilien är det genom ditt födelsedatum vi vet hur gammal du är. Skydden för den som är under 18 år i de här villkoren och i Riktlinjerna för gemenskapen gäller utifrån det datum du anger.

Ditt födelsedatum. När du går med frågar vi efter hela ditt födelsedatum. Vi använder det för att åldersreglerna ska gälla från rätt dag. Reglerna avgör:

- vilka berättelser du kan se;
- när skydden för den som är under 18 år gäller;
- om en förälder eller vårdnadshavare måste säga ja, där ditt land kräver det.

Ingen annan på {{productName}} kan se ditt födelsedatum, din ålder eller resultatet av någon kontroll. Du kan inte ändra ditt födelsedatum själv. Om du har skrivit fel, skriv till oss. Vi rättar det när vi är säkra på att det nya datumet stämmer.

Ditt födelsedatum måste vara sant. Ett falskt födelsedatum bryter mot de här villkoren. Ibland har vi goda skäl att tro att ett datum är falskt, till exempel på grund av:

- en anmälan;
- något du har publicerat;
- något du har berättat för oss.

Då kan vi be dig om ett åldersbevis, och en person i vårt team kontrollerar det. Medan vi kontrollerar kan du bara läsa. Vi stänger kontot om datumet var falskt, eller om du inte skickar ett åldersbevis inom 14 dagar. Då gäller reglerna om stängning i avsnitt 15. Om du skickar ett bevis senare och det visar att datumet var sant, öppnar vi kontot igen.

Är du förälder eller vårdnadshavare? Om du tror att ditt barn har gått med med ett falskt födelsedatum, skriv till oss så agerar vi.

Ålderskontrollen i Storbritannien, Australien och Brasilien. Lagen i de här länderna kräver att plattformar kontrollerar åldern ordentligt. Om du går med från något av dem kontrollerar därför Didit din ålder när du skapar ett konto. Du tar en snabb selfie på Didits sida. Didit uppskattar din ålder utifrån den.

Vi sparar bara resultatet (till exempel ”18 år eller äldre”), hur kontrollen gjordes och när. Vi får aldrig fotot. Tills en kontroll är godkänd kan du bara läsa.

Ibland stämmer uppskattningen inte med födelsedatumet du angav. Vi stänger aldrig ett konto bara på grund av uppskattningen. Vi öppnar ett supportärende och ber dig om ett åldersbevis. Skicka hela dokumentet, inte en övertäckt eller beskuren kopia. En person i vårt team kontrollerar det. Integritetspolicyn förklarar det under ”Åldersbevis”.

Vi raderar kontot om ingen kontroll har godkänts inom 14 dagar och du inte har skickat ett åldersbevis. Om du har skrivit något på {{productName}} mejlar vi dig först och väntar minst 7 dagar efter det mejlet. Vi kan komma att införa kontrollen i fler länder när lagen där kräver det. Då berättar vi det först för medlemmarna där.

De 14 dagarna för ålderskontrollen börjar när du går med. De börjar om ifall du flyttar till ett land där lagen kräver kontrollen, eller när vi ber dig om ett åldersbevis. Om en förälder eller vårdnadshavare ska skicka beviset väntar vi tills deras länk har gått ut.

Om du är för ung för att själv samtycka i ditt land. I varje land finns en ålder då du själv får samtycka till hur dina uppgifter används. Är du yngre måste en förälder eller vårdnadshavare också säga ja. Åldern är 16 år i Rumänien, 13 år i Storbritannien och 14 år i Quebec. Den är 16 år i alla länder som inte finns i vår tabell.

Du ger oss din förälders eller vårdnadshavares e-postadress och vi skickar en länk dit. Tills de säger ja kan du bara läsa. Om de säger nej, eller inte svarar inom 14 dagar, raderar vi kontot och dess uppgifter, och vi berättar det för dig. Om de inte svarar och du har skrivit något på {{productName}} mejlar vi dig först och väntar minst 7 dagar efter det mejlet. Din förälder eller vårdnadshavare godkänner de här villkoren tillsammans med dig.

Medlemmar som gick med före den 12 december 2026. Nästa gång du loggar in frågar vi efter hela ditt födelsedatum. Vi ber dig också att bekräfta din e-postadress om du inte har gjort det. Tills båda är klara kan du läsa, men inte skriva inlägg, kommentarer eller meddelanden.

Logga in med Google, Microsoft eller Discord. De tjänsterna berättar inte för oss hur gammal du är, så födelsedatumet och, där den gäller, ålderskontrollen gäller ändå.

Lärare. Vuxna kan be om ett Lärarmärke genom att bekräfta en e-postadress på en skola eller skicka bevis på att de undervisar. Vårt team kontrollerar beviset och raderar det sedan. Med märket kan du skapa klassrum. Det är ingen bakgrundskontroll.

## 3. Ditt konto

**I korthet**

- En person, ett konto. Håll ditt lösenord för dig själv.
- Berätta för oss direkt om någon annan tar sig in.
- Teamets konton är separata och kan inte användas som medlemskonton.

**Hela texten**

Ditt konto är bara till för dig. Dela det inte, sälj det inte och låt ingen annan använda det. Använd en e-postadress som du kommer åt, för vi använder den för att skydda ditt konto. Om du förlorar tillgången till adressen kanske vi inte kan ge dig kontot tillbaka.

Skydda ditt lösenord och använd ett annat än på dina andra konton. Om du tror att någon annan har tagit sig in, byt lösenord, logga ut överallt från Inställningar och berätta det för oss. Vi håller dig inte ansvarig för vad någon gjorde efter att du berättade för oss att de hade tagit sig in.

Du väljer ett användarnamn och kan lägga till en pseudonym. Båda måste följa Riktlinjerna för gemenskapen och får inte ge sken av att du är någon annan, till exempel någon i vårt team. Användarnamn som slutar på _{{productName}} tillhör vårt team. Du kan byta pseudonym en gång var 30:e dag.

Du får ha ett konto. Om vi har stängt ett av dina konton för att du bröt mot reglerna får du inte öppna ett nytt så länge spärren gäller, om vi inte har gått med på det skriftligt. Avsnitt 15 säger hur länge en spärr gäller.

## 4. Det du skriver är ditt

**I korthet**

- Du behåller alla rättigheter till det du skriver.
- Du ger oss en begränsad och kostnadsfri rätt att lagra det och visa det för de läsare som dina inställningar tillåter. Den upphör när du raderar verket.
- Vi säljer eller bearbetar aldrig dina verk. Vi använder dem aldrig för att träna AI, och vi låter aldrig någon annan göra det.

**Hela texten**

Du äger det du skriver. Du behåller upphovsrätten till dina berättelser, dikter, pjäser, essäer, kommentarer, inlägg och bilder. Du behåller också dina ideella rättigheter som upphovsperson. Du väljer vilket namn verket bär, och verket förblir helt.

Rätten du ger oss. När du sparar eller publicerar något på {{productName}} ger du oss en licens på de här villkoren:

- Vad den omfattar. Vi får lagra ditt verk och visa det för de läsare som dina inställningar tillåter. Vi får visa det på {{productName}}s webbplats och, när de finns, i {{productName}}s appar. Vi får bara kopiera det så mycket som behövs för att driva {{productName}}. Det betyder vår databas, våra säkerhetskopior och kortlivade cacheminnen (tillfälliga kopior som gör att sidor laddas snabbare).
- De tekniska versioner som behövs. Vi får ändra storlek på bilder och anpassa text till olika skärmar. Vi får visa din berättelses kort (omslag, titel, baksidestext och pseudonym) på hyllor, i listor och i förhandsvisningar av länkar. Vi får låta sökmotorer se det som dina inställningar och din ålder tillåter. Vi får lägga ditt verk i de exportfiler du ber om.
- Vad den aldrig omfattar. Vi får inte sälja ditt verk, trycka det eller göra en e-bok av det. Vi får inte översätta, bearbeta eller redigera det. Det finns ett undantag. Om ditt verk blir anmält och våra moderatorer inte kan läsa språket får vi låta en maskin översätta det åt dem, bara för att de ska kunna fatta beslut om anmälan. Vi får inte använda det i reklam utanför {{productName}}. Vi får inte ge det till någon för deras egna syften. Vi får inte använda det, eller låta någon använda det, för att träna eller förbättra AI. Om vi någon gång vill göra något av detta frågar vi dig först, separat och skriftligt.
- Icke-exklusiv, för hela världen och kostnadsfri. Icke-exklusiv betyder att du kan publicera ditt verk var du vill utöver här. För hela världen betyder att läsare kan se det överallt där {{productName}} är öppet. Kostnadsfri betyder att ingen av oss betalar den andra för licensen.
- Företag som hjälper oss. Några företag lagrar och driver {{productName}} åt oss, och integritetspolicyn räknar upp dem. De får bara hantera ditt verk för att göra det arbetet åt oss.
- Hur länge den gäller. Den upphör när du raderar verket, eller när verket raderas med ditt konto. Kopior kan finnas kvar i cacheminnen i upp till 7 dagar och i säkerhetskopior i upp till 30 dagar. Vi sparar en kopia längre bara i två fall. Antingen kräver lagen det, eller så behöver vi den för en öppen anmälan, ett rättsfall eller ett föreläggande från en myndighet. Då sparar vi den bara så länge det pågår.
- Vem som har den: den som driver {{productName}} och som nämns på kontaktsidan. Om ett företag tar över {{productName}} längre fram går licensen över till företaget på samma villkor.

AI och automatisk insamling. Vi förbehåller oss rättigheterna till medlemmarnas texter när det gäller text- och datautvinning. Text- och datautvinning betyder att använda program för att analysera stora mängder text. Vi anger det i den maskinläsbara form som EU-rätten erkänner, så att också program kan läsa det.

Texten i medlemmarnas berättelser (kapitlen) är stängd för alla AI-robotar vi känner till. Den används aldrig för att träna AI. Varje företag som hanterar dina verk åt oss är genom avtal bundet att inte använda dem för att träna AI.

Sökmotorer och AI-verktyg kan öppna en berättelses förstasida och vuxna medlemmars profiler, så att människor kan hitta dem. Förstasidan visar titeln, skribentens pseudonym, baksidestexten och taggarna. Sökmotorer och AI-söktjänster kan också läsa texten i de flesta klassiker som är fria att använda.

Foruminlägg. När du raderar ditt konto finns dina foruminlägg kvar så att konversationerna fortfarande går att förstå, och de visas under ”Raderat konto”. Licensen för de inläggen gäller så länge de finns kvar. Ta bort ett inlägg innan du går om du vill att det ska försvinna, eller be oss att ta bort dina personliga uppgifter ur det.

Din kopia. Du kan när som helst ladda ner dina berättelser som Word-filer från Inställningar. Ha en egen kopia av allt som är viktigt för dig.

Kopieringsskydd. Vi stänger av högerklick och kopiering av kapiteltext. Det gör det svårare att kopiera, men det går inte att stoppa helt: skärmbilder fungerar fortfarande.

## 5. Det du publicerar

**I korthet**

- Publicera bara det du har skrivit eller får dela.
- Sätt en ärlig åldersgräns på varje berättelse: För alla, Unga vuxna eller Vuxna.
- Märk fan fiction, parodi och hjälp av AI.
- En åldersgräns gör aldrig förbjudet innehåll tillåtet.

**Hela texten**

Du ansvarar för allt du publicerar, lägger upp, kommenterar, laddar upp eller skickar.

Dina egna verk. Publicera bara verk som du har skrivit, eller verk som du har rätt att dela. Verk som är fria att använda (public domain) går bra om du anger det. Korta citat går bra för recension, kritik, kommentar eller parodi, om du anger författaren och källan. Att kopiera någon annans text och ge sig ut för att ha skrivit den är plagiat, och vi tar bort den.

Fan fiction. Du får publicera fan fiction, parodi och andra verk som bygger på någon annans värld om du följer de här reglerna:

- texten är din egen;
- den säljs inte;
- den kopierar inte långa stycken ur originalet;
- du märker den när du publicerar.

Om en rättighetsinnehavare berättar för oss att ett sådant verk gör intrång i deras rättigheter följer vi avsnitt 7.

Verkliga människor. Du får skriva påhittade berättelser om verkliga offentliga personer om det tydligt står att de är påhittade. Du får inte:

- skriva sexuellt innehåll om någon verklig person;
- ta med verkliga människors privata uppgifter i en berättelse;
- använda en berättelse för att trakassera, hota eller håna en privatperson.

Åldersgränser. Sätt åldersgränsen För alla, Unga vuxna eller Vuxna på varje berättelse, efter den starkaste delen. Ett ”i” bredvid varje åldersgräns säger vem den är för, och det gör också Riktlinjerna för gemenskapen. Läsare som är yngre än åldersgränsen kan inte hitta eller öppna berättelsen, och skribenter som är yngre än åldersgränsen kan inte publicera med den. Bara medlemmar som är 18 år eller äldre kan alltså läsa eller publicera berättelser med åldersgränsen Vuxna. Om vi tycker att en åldersgräns är för låg höjer vi den och berättar varför. Vi sänker aldrig en åldersgräns som du har valt. En åldersgräns tillåter aldrig något som Riktlinjerna för gemenskapen förbjuder.

Skriva med AI. När du publicerar väljer du ”Ingen AI”, ”AI för idéer eller disposition” eller ”Delvis skriven av AI”. Ibland anmäler flera läsare att AI har skrivit en berättelse utan att skribenten har sagt det. Om våra moderatorer bekräftar det får berättelsen märkningen ”Skriven av AI, inte angivet” och du får en varning. Vi beslutar aldrig utifrån poäng från AI-detektorer, för de har ofta fel.

Bilder. Du får ladda upp alla bilder som inte visar någon verklig person och som aldrig visar nakenhet eller något sexuellt. Det gäller också för berättelser med åldersgränsen Vuxna. Vi kan kontrollera bilder när de laddas upp, och en människa tittar på varje bild som blir anmäld. Om en bild visar någon under 18 år på ett sexuellt sätt tar vi bort den direkt och stänger kontot. Vi anmäler det också där lagen kräver det.

## 6. Det här får ingen göra på {{productName}}

**I korthet**

- Bryt inte mot lagen, Riktlinjerna för gemenskapen eller andras rättigheter.
- Inga botar, ingen automatisk insamling, inga falska konton eller läsningar och inget kringgående av våra gränser.
- Inga falska anmälningar.

**Hela texten**

Oavsett om du har ett konto får du inte:

- publicera eller skicka något olagligt, eller något som Riktlinjerna för gemenskapen förbjuder;
- ge sken av att vara någon annan, till exempel någon i vårt team;
- skicka spam eller kedjemeddelanden, följa massor av konton på en gång eller göra reklam utanför de platser där vi tillåter det;
- blåsa upp läsningar, gilla-markeringar, följare eller nivåer med botar, extra konton eller byten;
- kopiera, samla in eller ladda ner innehåll från {{productName}} automatiskt (sökmotorer får läsa av det som våra inställningar tillåter);
- använda innehåll från {{productName}} för att bygga en datamängd eller träna AI;
- kringgå våra åldersregler, säkerhetsfunktioner, blockeringar, gränser för antal eller en tillfällig avstängning;
- öppna ett nytt konto medan en spärr gäller för dig;
- förstöra, överbelasta, leta säkerhetshål i eller angripa {{productName}};
- försöka komma åt uppgifter som du inte får se;
- göra anmälningar som du vet är falska, eller anmäla samma sak om och om igen för att trakassera någon.

Om du gör falska eller upprepade anmälningar kan vi sluta hantera dina anmälningar ett tag. Vi berättar varför. Om du hittar ett säkerhetsproblem, berätta det för oss via kontaktadressen.

## 7. Anmälningar om upphovsrätt och plagiat

**I korthet**

- Om någon har publicerat ditt verk utan tillåtelse, berätta det för oss via anmälningsformuläret.
- Skribenten får svara. Vi beslutar utifrån fakta och berättar det för er båda.
- Tre bekräftade upphovsrättsintrång gör att ett konto stängs.

**Hela texten**

Om du tror att något på {{productName}} gör intrång i din upphovsrätt eller någon annan rättighet, använd anmälningsformuläret. Välj ”Kopierat från ett utgivet verk” om texten kommer från en bok eller en artikel. Välj ”Upphovsrätt” för alla andra kopior av ditt verk, och ”Annat” för andra rättigheter. Berätta för oss:

- vem du är;
- vilket verk som är ditt;
- var kopian finns på {{productName}};
- varför du tror att den gör intrång i dina rättigheter.

Vi kan be om bevis.

Vi berättar för skribenten vad som har anmälts, och skribenten får svara. Om anmälan är tydlig och välgrundad tar vi bort eller döljer kopian. Vi skickar skribenten en motivering, ett meddelande som säger vad vi har gjort och varför (avsnitt 8). Om skribenten visar att anmälan var fel lägger vi tillbaka verket och berättar det för er båda.

Varje bekräftat upphovsrättsintrång ger en anmärkning. En anmärkning gäller i 12 månader. Ett konto med tre gällande anmärkningar stängs. Ett enda allvarligt fall, som att ladda upp en hel utgiven bok, kan göra att kontot stängs direkt. En anmärkning tas bort om en invändning mot anmälan eller ett överklagande får rätt.

## 8. Så fungerar modereringen

**I korthet**

- En människa läser varje anmälan. De allvarligaste går först.
- Vilket regelbrott som helst kan göra att ett konto stängs direkt. Brott mot lagen eller säkerhetsreglerna gör det alltid.
- För Riktlinjerna för gemenskapen varnar vi oftast först. Efter tre anmärkningar stängs kontot vid nästa regelbrott.
- Vi redigerar aldrig dina ord, och du får alltid veta varför.

**Hela texten**

Vårt eget team modererar {{productName}}, på rumänska och engelska. Vi använder inga utomstående modereringsföretag. Vi skannar inte dina texter automatiskt. Vi agerar på anmälningar. Om våra moderatorer inte kan läsa språket i en anmälan kan vi låta en maskin översätta den åt dem. Det är alltid en människa som beslutar. Vem som helst kan anmäla en berättelse, ett kapitel, en kommentar, en profil, ett rum, en tråd, ett inlägg, en bild eller ett meddelande, med eller utan konto. Vi tar först hand om allt som kan innebära en risk för ett barn.

Vad vi kan göra. Om något bryter mot lagen, de här villkoren eller Riktlinjerna för gemenskapen kan vi:

- dölja en berättelse, ett kapitel eller ett inlägg, eller begränsa vem som kan se det;
- ändra inställningarna: var det går att läsa, om kommentarer är på, åldersgränsen (bara höja) och märkningen;
- rätta uppgifterna: kategori, taggar eller språk;
- ta bort en olaglig del, eller någons personliga uppgifter. Vi klipper bort just det stycket och lämnar en synlig markering, ”[Borttaget av moderatorerna]”;
- dölja ett omslag (då visas ett automatiskt omslag i stället) eller dölja en titel på offentliga sidor tills du ändrar den;
- lägga till en notering på en berättelse som vi har bekräftat är kopierad, eller ta bort berättelsen;
- varna dig, begränsa vad du kan göra ett tag, stänga av ditt konto tillfälligt eller stänga det.

Så väljer vi. Om du bryter mot de här villkoren eller Riktlinjerna för gemenskapen kan ditt konto stängas direkt, utan varning först. Vad vi oftast gör beror på vilket slags regel du bröt mot.

Stängs direkt. Vissa regler håller {{productName}} lagligt och tryggt. Om du bryter mot lagen eller någon av de reglerna stänger vi kontot direkt, utan varning. Det gäller:

- att skada ett barn, eller grooming;
- terrorisminnehåll;
- verkliga hot om våld;
- att sprida någons intima bilder;
- att ange ett falskt födelsedatum;
- att dölja var du är när du går med, till exempel med en VPN;
- att kringgå en ålderskontroll, en förälders eller vårdnadshavares samtycke eller en spärr;
- att använda någon annans konto eller identitet;
- att köpa eller sälja konton.

Om vi måste kontrollera något först, till exempel en översättning, stänger vi av kontot tillfälligt tills vi har kontrollerat det.

Vi kan också berätta det för polisen.

Varningar först. Riktlinjerna för gemenskapen handlar om hur vi behandlar varandra, åldersgränser och märkning, spam och att spela rättvist. Om du bryter mot någon av dem försöker vi först förstå vad som har hänt. Vi går oftast steg för steg. Varje steg är en anmärkning, och en anmärkning ligger kvar på kontot i 12 månader:

1. Första anmärkningen: en varning, och vi förklarar vad du ska ändra.
1. Andra anmärkningen: en varning och en begränsning i 7 dagar, till exempel inga kommentarer eller meddelanden.
1. Tredje anmärkningen: en varning, och kontot är tillfälligt avstängt i 30 dagar.
1. Efter tre anmärkningar stängs kontot vid nästa regelbrott.

Vid ett allvarligt regelbrott kan vi hoppa över steg.

Det här gör vi aldrig. Vårt team redigerar aldrig dina ord, inte ens om du ber om det. Vi skriver aldrig en ny titel åt dig.

Du får alltid höra av oss. Vi dokumenterar varje steg. Vi kan ångra alla steg utom ett: när vi raderar en bild som visar övergrepp mot barn är den borta för alltid. Om vi tar bort eller begränsar något, eller begränsar ditt konto, får du en motivering. Den berättar:

- vad vi har gjort;
- vad som har hänt;
- om ett automatiskt verktyg var inblandat;
- vilken regel eller lag vi har utgått från;
- hur du kan ifrågasätta beslutet.

Vi kan vänta med att berätta det för dig bara när lagen kräver det, till exempel under en polisutredning.

Privata meddelanden är inte totalsträckskrypterade, vilket betyder att vi tekniskt sett kan läsa dem. Vi behöver det för att kontrollera anmälda meddelanden. Teamet läser ett privat meddelande bara när det är en del av en anmälan eller när lagen kräver det.

Rum. Den som äger ett rum och de moderatorer som ägaren väljer sköter sitt eget rum, och lärare modererar sina klassrum. Våra moderatorer kan agera i alla rum, och deras beslut går först.

Myndigheter. Vi agerar på en avlägsnandeorder om terrorisminnehåll inom en timme. Om vi får veta att någons liv eller säkerhet är i fara kan vi berätta det för polisen eller räddningstjänsten.

## 9. Överklaganden

**I korthet**

- Du kan be oss att titta igen inom sex månader.
- Om du fortfarande inte håller med kan du vända dig till ett certifierat organ utanför domstol eller till en domstol.

**Hela texten**

Du kan överklaga alla beslut om ditt innehåll eller ditt konto. Den som har anmält något kan också överklaga vårt beslut om anmälan. Du har sex månader på dig. Använd länken i vårt meddelande, eller Inställningar. När det är möjligt tittar en moderator som inte fattade det första beslutet på det. Vi berättar resultatet och varför. Om vi hade fel ändrar vi tillbaka det.

Om du är i EU kan du också ta tvisten till ett organ för tvistlösning utanför domstol som är certifierat enligt förordningen om digitala tjänster. Vi medverkar i god tro. Du kan när som helst gå till domstol.

## 10. Så ordnar och rekommenderar vi

**I korthet**

- Hyllorna utgår från allas läsningar, gilla-markeringar, kommentarer, delningar och utlästa kapitel.
- En hylla, ”För att du har läst”, använder berättelserna du har läst ut. Du kan stänga av den.
- Sponsorer kan aldrig flytta upp en berättelse på en lista.

**Hela texten**

Sidan Läs blandar hyllor som Populärt, Nytt, Avslutat och Nya och på väg upp, så att läsare hittar nya skribenter och inte bara populära. En berättelses plats på Populärt bestäms av läsningar, gilla-markeringar, kommentarer, delningar och hur många läsare som läser ut kapitlen. Det som har hänt nyligen räknas mer. Vi använder aldrig privata nedröster. Vårt team väljer Utvalt den här veckan.

Bara en hylla utgår från det du läser. ”För att du har läst” föreslår berättelser utifrån dem du har läst ut. Den är på från början för vuxna och av för den som är under 18 år. Du kan stänga av den eller slå på den i Inställningar › Integritet. ”Liknande berättelser” använder bara summor av vad många läsare har läst ut, utan namn. Kategorierna och taggarna du väljer avgör vilka hyllor du ser först, och du kan ändra dem i Inställningar. Du ser bara berättelser med en åldersgräns som passar din ålder. Sidan ”Så fungerar ordningen” räknar upp alla signaler i klarspråk.

## 11. Annonser och sponsorer

**I korthet**

- Det finns inga annonser på {{productName}} i dag.
- Om vi lägger till annonser märker vi dem och gör dem aldrig personanpassade. De visas aldrig inne i en berättelse. Vi uppdaterar de här villkoren först.

**Hela texten**

Det finns inga annonser och inget sponsrat innehåll på {{productName}} i dag. Om vi lägger till annonser:

- märker vi dem ”Annons”;
- väljer vi dem bara utifrån sidan på skärmen, aldrig utifrån något om dig;
- visar vi dem aldrig inne i en berättelses text eller i klassrum;
- visar vi dem aldrig på sidor för att gå med, trygghet, juridik och hjälp;
- uppdaterar vi de här villkoren och berättar det för dig innan de börjar.

Sponsorer kommer aldrig att få bestämma över vad vi publicerar, hur vi ordnar eller vad vi tar bort.

## 12. Abonnemang och gratis Pro

**I korthet**

- {{productName}} är gratis. Pro är gratis för tidiga medlemmar ett tag.
- Gratis Pro blir aldrig ett betalt abonnemang av sig självt.
- Vi tar inte betalt än.

**Hela texten**

Hur länge du får Pro gratis beror på hur du gick med:

- om du gick med via en inbjudningslänk: 24 månader från dagen då du gick med;
- om du går med senast den 31 januari 2027 (rumänsk tid): 12 månader;
- om båda gäller: den längre av de två.

Gratis Pro kostar ingenting och vi frågar aldrig efter ditt kort. Det blir aldrig ett betalt abonnemang av sig självt. När det tar slut går ditt konto tillbaka till gratisabonnemanget, om du inte själv väljer ett betalt. Vi visar på {{productName}} vad Pro innehåller. Vi berättar det för dig minst 30 dagar innan ditt gratis Pro tar slut.

Vi tar inte betalt i dag. Tills vi gör det får alla medlemmar alla Premium-funktioner gratis. Premium betyder det som {{productName}} beskriver som Premium vid den tidpunkten. Innan vi tar betalt lägger vi till villkoren för betalda abonnemang och berättar det för dig först. Där kommer din rätt att ångra köpet inom 14 dagar att ingå, där lagen ger den.

## 13. Andra tjänster och länkar

Länkar i berättelser och inlägg leder till webbplatser som vi inte styr över.

## 14. När de här villkoren ändras

**I korthet**

- Vi berättar om en viktig ändring minst 30 dagar i förväg, och du godkänner den innan du publicerar något igen.
- En ändring gäller aldrig bakåt i tiden.

**Hela texten**

Vi ändrar bara de här villkoren av goda skäl:

- en ändrad lag, eller ett föreläggande från en myndighet;
- en ny eller borttagen funktion;
- en ändring i hur vi driver {{productName}}, till exempel om ett företag tar över;
- missbruk eller en säkerhetsrisk som vi behöver hantera;
- för att göra villkoren tydligare.

Vid en viktig ändring berättar vi på {{productName}} och via e-post vad som har ändrats och varför. Vi berättar det minst 30 dagar i förväg, om inte lagen eller en säkerhetsrisk kräver att det går snabbare. Du kan fortsätta läsa, men du godkänner den nya versionen innan du publicerar något igen. Om du inte vill godkänna den kan du ladda ner dina uppgifter och radera ditt konto.

En ändring gäller aldrig sådant som hände före den. Ett rättat skrivfel eller en tydligare formulering som inte ändrar betydelsen gäller när vi publicerar den.

Du kan läsa de här villkoren på alla språk som {{productName}} erbjuder. Alla versioner gäller lika. Om de någon gång skiljer sig åt gäller den som är mest förmånlig för dig. Om en kort version och hela texten verkar säga olika saker gäller hela texten, och vi rättar den korta versionen.

## 15. Lämna, tillfällig avstängning och stängning

**I korthet**

- Du kan radera ditt konto när som helst och har 14 dagar på dig att ändra dig.
- Vi kan stänga av ett konto som bryter mot reglerna tillfälligt, eller stänga det (avsnitt 8), och vi berättar varför.
- Konton som inte används stängs efter 5 år.

**Hela texten**

Lämna. Du kan när som helst radera ditt konto från Inställningar. Vi stänger det direkt och raderar det för gott efter 14 dagar. Du kan ändra dig innan dess. Säkerhetskopior där det fortfarande finns skrivs över inom 30 dagar efter det. Vi raderar dina berättelser, kapitel och kommentarer med kontot. Dina foruminlägg finns kvar under ”Raderat konto”. Ladda ner dina uppgifter och berättelser först om du vill ha dem.

Tillfällig avstängning. Medan ditt konto är tillfälligt avstängt kan du fortfarande logga in, läsa, överklaga och ladda ner dina uppgifter. Du kan inte skriva inlägg, kommentarer eller meddelanden. Vi berättar hur länge det gäller.

Stängning. Om vi stänger ditt konto för att du har brutit mot reglerna förblir det stängt. Du får inte öppna ett nytt så länge spärren gäller. Vi spärrar e-postadressen du använde. Vi kan stänga nya konton som vi har rimliga skäl att tro är dina. Innan vi stänger ett konto berättar vi det för dig och ger dig chansen att svara. Det gör vi inte när skadan är allvarlig eller lagen hindrar oss.

Hur länge en spärr gäller. En spärr gäller i 3 år. De 3 åren börjar den dag då vi stänger kontot. Om du överklagar börjar de den dag då vi beslutar om överklagandet. Om vi stängde kontot på grund av en sexuell bild av ett barn får du aldrig öppna ett nytt. Om vi stängde det bara för att du inte skickade ett åldersbevis gäller spärren i 12 månader. Om du var under 18 år när vi spärrade dig kan du be oss att avsluta spärren i förtid. En människa beslutar och berättar varför.

En kopia av dina uppgifter. När vi stänger ditt konto mejlar vi dig en länk till en kopia av dina uppgifter, med dina berättelser i. Du behöver inte be om den. Av det du har skapat utelämnar vi bara det som är olagligt att dela. Vi berättar vad vi har utelämnat och varför. Kopian innehåller inte heller uppgifter om andra personer, våra interna anteckningar eller vissa uppgifter om säkerhet och trygghet. De saknas i alla nedladdningar av uppgifter. Om lagen eller ett polisärende gör att vi måste vänta skickar vi kopian senare. Om du aldrig bekräftade din e-postadress kan du skriva till oss från den adressen, så skickar vi dig länken. Länken fungerar i upp till 7 dagar. Om den inte fungerar längre, be oss om en ny.

Vad vi raderar. Vi raderar berättelserna och allt annat i det stängda kontot 12 månader efter att spärren började. Vi mejlar dig 30 dagar innan. Vi raderar dem tidigare, 30 dagar efter att vi har stängt kontot, i två fall. Antingen har vi goda skäl att tro att du inte är gammal nog att gå med i ditt land, eller så måste en förälder eller vårdnadshavare säga ja och har inte gjort det. Vi skickar dig kopian först. Du kan be oss att radera dem tidigare. Då skickar vi dig kopian först och raderar dem inom en månad från att du bad om det. Medan ett överklagande, ett ärende eller ett föreläggande från en myndighet är öppet väntar vi med det som det gäller. När vi har raderat något kan vi inte ta tillbaka det, inte ens om du får rätt i ett överklagande. Integritetspolicyn säger vad vi sparar.

Konton som ingen använder. Om ingen loggar in på ett konto på 5 år stänger vi det och raderar det. Vi skickar först mejlen som beskrivs i integritetspolicyn. Sedan sparar vi kontots berättelser, kapitel och Story Atlas (inte bilder) i ett privat arkiv i 5 år till. Ingen läser arkivet. För att få tillbaka berättelserna öppnar du ett nytt konto med samma e-postadress och visar att det gamla var ditt. Om du raderar ditt konto själv arkiverar vi ingenting.

Om vi stänger {{productName}} berättar vi det minst 60 dagar innan, så att du kan ladda ner dina uppgifter och berättelser.

Om en medlem dör. En familjemedlem eller den som sköter dödsboet kan skriva till oss. Vi stänger kontot och berättar, där lagen tillåter det, hur berättelserna kan bevaras.

Vad som finns kvar efteråt. Avsnitt 4 (för foruminlägg som finns kvar), 7, 9, 16 och 17 fortsätter att gälla när avtalet har upphört.

## 16. Vårt ansvar

**I korthet**

- Vi arbetar för att {{productName}} ska vara tryggt och fungera, men ibland kan något gå sönder.
- Vi ansvarar för skada som vi orsakar, så som lagen säger. Dina rättigheter som konsument finns kvar.
- Vissa klassiker är historiska dokument som vi inte ställer oss bakom. Du väljer själv att öppna dem och ansvarar för vad du gör med dem.

**Hela texten**

Vi arbetar för att {{productName}} ska vara tryggt, privat och fungera och för att följa de här villkoren. Vi kan inte lova att det alltid är tillgängligt eller fritt från fel. Vi kan ändra eller ta bort funktioner. Om vi tar bort en som du är beroende av berättar vi det i god tid.

Lagen ger konsumenter en lagstadgad garanti för digitala tjänster, och den har du kvar. Om {{productName}} inte fungerar som de här villkoren beskriver rättar vi till det. Du har också de möjligheter att kräva rättelse eller ersättning som lagen ger.

Vi ansvarar för förutsebar skada som vi orsakar genom att bryta mot de här villkoren eller lagen. Inget i de här villkoren begränsar:

- vårt ansvar för dödsfall eller personskada;
- vårt ansvar för skada som orsakats med avsikt eller genom grov vårdslöshet;
- någon rättighet du har som konsument och som lagen inte låter oss begränsa.

Vi ansvarar inte för vad andra människor publicerar. Men vi agerar på anmälningar, så som de här villkoren förklarar.

Historiska dokument i biblioteket. Vissa klassiker i biblioteket är historiska dokument som uttrycker åsikter vi tar avstånd från. Ett exempel är politiska texter av extremister på yttersta högerkanten eller yttersta vänsterkanten. Vi har dem bara för att människor ska kunna studera och förstå historien. Att vi har dem betyder inte att vi håller med om dem eller rekommenderar dem.

- Åldersgränsen Vuxna: de här verken har åldersgränsen Vuxna.
- Bekräftelse krävs: du måste bekräfta ett meddelande innan du läser dem.
- Gränser i lagen: de är dolda i länder där lagen förbjuder dem.
- Ditt ansvar: du väljer själv att läsa dem, och du ansvarar för vad du gör med det du läser. Så långt lagen tillåter ansvarar vi inte för någon läsares åsikter, val eller handlingar. Vi behåller allt ansvar som lagen inte låter oss begränsa (se ovan).

## 17. Klagomål, lagen och domstolar

**I korthet**

- Berätta för oss först. Vi svarar på rumänska eller engelska.
- Svensk lag gäller, men du behåller konsumentskyddet i landet där du bor och kan gå till domstol där.

**Hela texten**

Om något går fel, berätta det för oss först via Kontakta oss eller kontaktadressen. För beslut om innehåll eller konton, använd vägarna för att överklaga i avsnitt 9.

Om du inte är nöjd med hur vi har hanterat ett klagomål kan du vända dig till:

- Allmänna reklamationsnämnden (ARN, den svenska nämnden för konsumenttvister), eller konsumentorganet där du bor;
- Konsumentverket (den svenska konsumentmyndigheten), eller konsumentmyndigheten där du bor, till exempel ANPC i Rumänien;
- PTS (heter Digitaliseringsmyndigheten från och med den 1 januari 2027), den svenska myndigheten som utövar tillsyn över onlineplattformar, eller samordnaren för digitala tjänster i ditt eget EU-land, till exempel ANCOM i Rumänien.

Svensk lag gäller för de här villkoren. Var du än bor, i eller utanför EU, behåller du skyddet i ditt lands tvingande konsumentlagar. Du kan gå till domstol där. Vi ber aldrig konsumenter att avstå från rätten att gå till domstol eller att delta i en grupptalan.

Om en domstol anser att en del av de här villkoren är ogiltig gäller resten ändå. Om vi inte kräver att ett villkor följs direkt kan vi ändå göra det senare.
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
  legal_documents.id, '1.4', 'sv', $legal_text$Integritetspolicy$legal_text$,
  $legal_text$## I korthet

- Vi samlar in så lite vi kan: din e-postadress, ditt användarnamn, ditt födelsedatum och det du väljer att publicera.
- Vi använder uppgifterna för att sköta ditt konto, hålla människor trygga och följa lagen. Vi använder dem aldrig för att välja annonser och vi spårar dig inte.
- Om du enligt lagen i ditt land är för ung för att själv samtycka till hur dina uppgifter används (16 år i Rumänien) måste en förälder eller vårdnadshavare också säga ja.
- Några företag hjälper oss, de flesta i EU. Alla nämns här med namn.
- Du kan se, ladda ner, rätta och radera dina uppgifter. Du kan också klaga hos IMY, den svenska dataskyddsmyndigheten, eller hos myndigheten där du bor.

## 1. Vem ansvarar för dina uppgifter

**I korthet**

- {{operatorName}}, grundaren som driver {{productName}}, ansvarar för dina uppgifter.
- Frågor om dina uppgifter: {{privacyEmail}}.

**Hela texten**

{{productName}} drivs av sin grundare, {{operatorName}}, som privatperson. Om ett företag tar över längre fram berättar vi det för dig innan det sker. Vår postadress finns på kontaktsidan. Vi är ”personuppgiftsansvariga” för dina personuppgifter. Det betyder att vi bestämmer hur och varför de används, och att vi ansvarar för att ta hand om dem.

Så når du oss om dina uppgifter: {{privacyEmail}}, eller Kontakta oss i Inställningar. Du kan skriva på rumänska eller engelska.

Med vår storlek behöver vi inte utse något dataskyddsombud. Frågor om dina uppgifter skickas till {{privacyEmail}}.

Klassrum. I ett klassrum ansvarar skolan för de uppgifter som läraren lägger in, till exempel material, betyg och synpunkter. Eleverna äger sina arbeten, och vi ansvarar för allt annat på {{productName}}.

Den här policyn kan ändras. Om vi gör en viktig ändring berättar vi det på {{productName}} innan den börjar gälla. Vi sparar alla tidigare versioner med datum. Om du vill läsa en av dem, fråga oss.

## 2. Vad vi samlar in

**I korthet**

- Din e-postadress, ditt lösenord, ditt födelsedatum, ditt användarnamn och din pseudonym, om du lägger till en. Vi lagrar lösenordet i en form som ingen kan läsa.
- Det du skriver, kommenterar och skickar i meddelanden, och bilderna du laddar upp.
- I Storbritannien, Australien och Brasilien: resultatet av din ålderskontroll hos Didit, godkänd eller inte. Aldrig fotot.
- Ditt land, som vi hämtar från din anslutning när du skapar ditt konto. Om du gick med senast den 12 december 2026 kan du ha valt det själv, med din provins eller delstat. Avsnitt 3 säger vad vi använder det till.
- Bara i Kanada och USA: din provins eller delstat, om den har egna åldersregler. Vi hämtar den från din anslutning när du skapar ditt konto.

**Hela texten**

Vi samlar in så lite vi kan. Här är allt.

Det du ger oss:

- Ditt konto: din e-postadress, ditt lösenord och ditt födelsedatum. Vi lagrar lösenordet i en omkodad form som ingen kan läsa, inte ens vi. Vi frågar aldrig efter ditt juridiska namn.
- Pro, om du har det gratis: varför du fick det och vilket datum det tar slut. Skälet är antingen en inbjudningslänk eller att du gick med senast den 31 januari 2027. Ingen annan på {{productName}} ser det.
- Din profil: ditt användarnamn, och din pseudonym och din presentation om du lägger till dem. Den ritade avataren du bygger sparar vi som en lista över valen du gjorde. Den är aldrig ett foto, och inget laddas upp.
- Dina inställningar: språket på webbplatsen och hur den ser ut för dig (tema, ljust eller natt, säsongsteman på eller av). Vi sparar också kategorierna och taggarna du gillar, och ditt län eller din region om du väljer ett.
- Din födelsedagsmånad, om du lägger till en: bara månaden, aldrig dagen eller året. Bara du ser den, och vi använder den bara för att gratulera dig den månaden. Du kan när som helst ta bort den i Inställningar.
- Det du gör: berättelser, kapitel, utkast, kommentarer, foruminlägg, privata meddelanden, bilder och teckningar. Också åldersgränserna och märkningarna du ger dina berättelser.
- Hur du använder {{productName}}: gilla-markeringar, vem du följer, ditt bibliotek och var du är i en berättelse, och privata nedröster (bara vårt team kan se dem). Läsningar räknas per dag som summor, inte som en lista över vem som läste vad. Det finns ett undantag. I en klass som använder poäng antecknar vi vilka klasskamraters kapitel du har öppnat, eftersom du bara kan ge poäng till ett kapitel som du har öppnat. Din lärare och dina klasskamrater kan inte se den anteckningen.
- Dina skrivdagar: hur många ord du lägger till i dina kapitel varje dag. Vi sparar bara antalet, aldrig själva orden. Ingen annan medlem kan se det.
- När du kontaktar oss: supportmeddelanden, anmälningar du gör, överklaganden och begäranden om uppgifter.
- Lärarmärke, om du ber om ett: din e-postadress på skolan eller beviset du skickar. Vi raderar beviset när vi har kontrollerat det.
- Åldersbevis, bara om vi ber dig om det: ett dokument som pass, id-kort eller födelsebevis. En person i vårt team använder det för att kontrollera din ålder och inte till något annat. Vi raderar det så fort vi har beslutat, senast inom 30 dagar. Om du inte har något dokument kan en förälder eller vårdnadshavare hjälpa till. Då har vi deras e-postadress, deras id-handling och ditt födelsebevis.

Det vi får från andra:

- Didit: resultatet av din ålderskontroll, som är ”13 år eller äldre”, ”18 år eller äldre” eller inte godkänd. Vi får också datumet och hur kontrollen gjordes (uppskattning från en selfie eller kontroll av en människa). Didit skickar aldrig fotot till oss. Vår server läser den uppskattade åldern en gång, för att jämföra den med ditt födelsedatum, och sparar den aldrig.
- Din förälder eller vårdnadshavare, om du är för ung för att själv samtycka i ditt land: deras e-postadress och deras svar. Vi sparar också datumet och vilken version av den här policyn de såg.
- Google, Microsoft eller Discord, om du loggar in med dem: din e-postadress. Om du tillåter det får vi också ditt namn (från Discord ditt användarnamn). De berättar inte hur gammal du är.
- Ditt land: när du skapar ett konto läser vi av det från din internetanslutning och sparar bara landskoden. I Kanada och USA läser vi också av din provins eller delstat. Vi sparar koden bara om platsen har egna åldersregler.
- Din tidszon, till exempel Europe/Stockholm: vi läser av den från din enhet när du använder {{productName}}. Vi sparar bara den senaste. Ingen annan medlem kan se den, och teamets sidor visar den inte.
- Din ip-adress (numret som identifierar din internetanslutning): när du skapar ett konto sparar vi adressen i omkodad form, i 30 dagar, för säkerhetens skull. Supabase, som sköter vår inloggning, sparar också hela adressen för varje inloggning tills du loggar ut på den enheten. Vi använder inte hela adressen och visar den inte för någon, med ett undantag. Om vårt team bekräftar en misstänkt sexuell bild av ett barn sparar vi ip-adresserna vi har för kontot, till polisen. Om ett konto med en spärr har använt samma omkodade adress de senaste 30 dagarna tittar en moderator på det nya kontot. Vi blockerar ingen på grund av den, eftersom skolor och familjer delar anslutning.
- Hur appen fungerar för dig: vi sparar en anteckning varje gång appen begär något från våra servrar. Den säger vilket slags begäran det var, om den fungerade, felkoden och hur lång tid den tog. Den säger också vilken sida du var på, appens version och, om du är inloggad, ditt kontos id. Den säger aldrig vad du skickade eller vad du såg. Bara ägaren och administratörerna kan titta, och vi loggar varje gång någon tittar på en enskild persons begäranden. Vi raderar anteckningarna efter 30 dagar.
- Andra människor: anmälningar om dig eller ditt innehåll och, i ett klassrum, det som din lärare lägger till.
- Myndigheter: förelägganden och begäranden som de skickar till oss.
- Vårt team: korta anteckningar som de lämnar till varandra om ditt konto. Exempel är vad du frågade supporten eller vad en moderator kontrollerade. Anteckningarna innehåller fakta och är aldrig offentliga. Du kan be om att få se dem.

Ditt användar-id. Varje konto får ett slumpmässigt, permanent id som kopplar ihop allt du gör på {{productName}}. Ingen annan medlem ser det någonsin. Vårt team kan se det, så att de kan hitta rätt konto. Du hittar det när du laddar ner dina egna uppgifter.

Det här samlar vi aldrig in:

- ditt juridiska namn;
- exakt var du är;
- dina kontakter;
- någon selfie.

Diplom visar din pseudonym eller ditt användarnamn. En lärare kan skriva ut klassens diplom med riktiga namn. Läraren skriver in namnen vid utskriften, och vi sparar dem inte.

De enda id-handlingar vi någonsin har är åldersbevis som skickas till oss för att en människa ska kontrollera dem. Vi raderar dem så fort vi har beslutat (se ”Åldersbevis” nedan).

Det du måste ge oss. För att skapa ett konto behöver vi din e-postadress, ett lösenord eller en inloggningslänk och ditt födelsedatum. Om du är för ung för att själv samtycka i ditt land behöver vi också att din förälder eller vårdnadshavare säger ja. Utan det kan vi inte öppna något konto åt dig. Allt annat bestämmer du själv.

Ålderskontroll i Storbritannien, Australien och Brasilien. Om du går med från något av de här länderna behöver du också göra en ålderskontroll hos Didit.

## 3. Varför vi använder dem

**I korthet**

- För att sköta ditt konto och visa dina verk för läsare.
- För att hålla människor trygga, genom ålderskontroller, föräldrars samtycke och moderering, där kontroll av bilder kan ingå.
- Vi använder dina uppgifter för att ge dig tjänsten du har skaffat, för att lagen kräver det eller för att hålla {{productName}} tryggt. Några frivilliga extrafunktioner kräver ditt samtycke. Varje användning och skälet till den står här nedanför.

**Hela texten**

Lagen säger att vi behöver ett giltigt skäl, en ”rättslig grund”, för varje sätt vi använder dina uppgifter på. Det här är skälen vi använder:

- Avtal: vi behöver uppgifterna för att ge dig det du har skaffat.
- Rättslig förpliktelse: en lag säger att vi ska använda uppgifterna.
- Samtycke: du, eller din förälder eller vårdnadshavare, har sagt ja.
- Berättigat intresse: vi har ett bra skäl att använda uppgifterna, och dina rättigheter väger inte tyngre. Du kan invända.
- Grundläggande intressen: vi behöver skydda någons liv eller säkerhet.

Här är varje användning och skälet till den.

Sköta ditt konto och visa dina verk. Det omfattar:

- att skapa ditt konto, och ge dig gratis Pro om du har det;
- att visa dina berättelser, kommentarer och inlägg för de läsare som dina inställningar tillåter;
- meddelanden, notiser, ditt bibliotek och dina inställningar.

Rättslig grund: avtalet mellan oss. Det här är det du skaffade när du godkände villkoren (GDPR artikel 6.1 b). Om du är för ung för att själv samtycka i ditt land måste din förälder eller vårdnadshavare också säga ja.

Ditt födelsedatum. Vi använder det för att åldersreglerna ska gälla från rätt dag. Reglerna avgör vilka berättelser du kan se och när skydden för den som är under 18 år gäller. Där ditt land kräver det avgör de också om en förälder eller vårdnadshavare måste säga ja. Vi frågar efter hela datumet eftersom ett årtal inte räcker för att veta exakt vilken dag du fyller 13, 16 eller 18.

Rättslig grund: avtalet med dig (GDPR artikel 6.1 b) och våra rättsliga förpliktelser att skydda minderåriga (GDPR artikel 6.1 c; förordningen om digitala tjänster, artikel 28).

Kontrollera din ålder. Lagen kräver en riktig ålderskontroll i Storbritannien, Australien och Brasilien. Om du går med från något av de här länderna kontrollerar Didit din ålder. Vi sparar resultatet, hur kontrollen gjordes och när. I andra länder tas ingen selfie. Vi använder födelsedatumet du anger. Om vi har goda skäl att tro att det är falskt ber vi dig om ett åldersbevis (villkoren, avsnitt 2).

Rättslig grund: vår rättsliga förpliktelse i de länderna. För uppskattningen från en selfie är det ditt uttryckliga samtycke på Didits skärm (GDPR artikel 9.2 a).

Åldersbevis. Ibland behöver vi kontrollera din ålder för hand. En ålderskontroll kanske inte stämmer med födelsedatumet du angav. Eller så har vi goda skäl att tro att ett födelsedatum är falskt. Då öppnar vi ett supportärende och ber dig om ett åldersbevis. Tills vi har beslutat kan du bara läsa.

Vi ber också om ett åldersbevis om du berättar för oss att ditt födelsedatum är fel, datumet på ditt konto säger att du är under 18 år och det rätta datumet gör dig äldre. Medan vi kontrollerar det kan du använda ditt konto som förut.

Du kan skicka ett pass, ett id-kort eller ett födelsebevis. Alla officiella dokument som visar ditt födelsedatum går bra, eftersom inte alla i din ålder har ett id-kort. Skicka hela dokumentet, utan att täcka över eller skära bort något, så att vi kan se att det är äkta.

Om du inte har något dokument kan en förälder eller vårdnadshavare hjälpa till. Du ger oss deras e-postadress och vi skickar dem en privat länk. De skickar sin egen id-handling och ditt födelsebevis. Vi använder båda bara för att bekräfta din ålder och att de är din förälder eller vårdnadshavare. Reglerna om radering här nedanför gäller också deras filer.

En person i vårt team kontrollerar det. Vi tittar bara på ditt födelsedatum och på om dokumentet är äkta. Vi kopierar inget annat från det, och vi använder det bara för att bekräfta din ålder. Vi raderar filen så fort vi har beslutat, senast inom 30 dagar. Vi sparar bara resultatet, datumet och vem som beslutade.

Om vi rättar ditt födelsedatum sparar vi det nya datumet på ditt konto. Teamets logg har kvar det gamla och det nya datumet i 3 år.

Rättslig grund: vår rättsliga förpliktelse att skydda minderåriga (GDPR artikel 6.1 c; förordningen om digitala tjänster, artikel 28) och avtalet med dig (GDPR artikel 6.1 b).

Medlemmar som gick med före den 12 december 2026. Nästa gång du loggar in frågar vi efter hela ditt födelsedatum. Vi ber dig också att bekräfta din e-postadress om du inte har gjort det. Vi sparar året och månaden bredvid det fullständiga datumet, eftersom några av våra åldersregler bara läser dem.

En förälders eller vårdnadshavares samtycke för den som är för ung för att själv samtycka i sitt land. Vi ber om det, dokumenterar det och jämför en förälders begäran med det. Rättslig grund: lagen kräver att vi har det och att vi kan visa att vi har fått det.

Föreslå skribenter för andra läsare. Vi visar ditt användarnamn eller din pseudonym, din avatar och dina publicerade berättelser i listor som Nya skribenter på väg upp och Skribenter att följa. Vi gör det bara när ”Föreslå mig och mina berättelser för andra” är på i Inställningar › Integritet. Det är på från början för vuxna och av för den som är under 18 år.

Om du är för ung för att själv samtycka i ditt land måste din förälder eller vårdnadshavare också säga ja. Det är skilt från samtycket till kontot, och de kan ta tillbaka det när som helst.

Rättslig grund: för vuxna vårt berättigade intresse av att hjälpa läsare att hitta skribenter. Du kan stänga av det när som helst. För medlemmar under 18 år ditt samtycke, eftersom du själv slår på det. Om du är för ung för att själv samtycka i ditt land krävs också din förälders eller vårdnadshavares samtycke.

Hålla människor trygga. Vi läser anmälningar, modererar, varnar, stänger av tillfälligt, skickar motiveringar och hanterar överklaganden. Vi kontrollerar också bilder när de laddas upp, när den kontrollen är på. Rättslig grund: våra rättsliga förpliktelser enligt EU:s regler för plattformar. Det är också vårt berättigade intresse av att hålla {{productName}} tryggt, särskilt för unga.

Skydda någon som är i fara. Om någons liv eller säkerhet är i fara kan vi dela det som behövs med polisen eller räddningstjänsten. Rättslig grund: vår rättsliga förpliktelse att anmäla hot mot liv eller säkerhet, och att skydda någons grundläggande intressen.

Ip-adresser till polisen. Om vårt team bekräftar en misstänkt sexuell bild av ett barn sparar vi ip-adresserna vi har för det kontot, så att polisen kan ta reda på vem som använde dem. Rättslig grund: vårt berättigade intresse av att skydda barn.

Konton som vi har stängt med en spärr. Vi döljer kontot och allt i det för alla utom vårt team. Vi sparar det som bevis i 12 månader, så att vi kan svara på ett överklagande. Vi sparar också e-postadressen i omkodad form, så att den inte kan användas för att gå med igen medan spärren gäller.

När vi stänger ditt konto mejlar vi dig en länk till en kopia av dina uppgifter, med dina berättelser i. Du behöver inte be om den. Av det du har skapat utelämnar vi bara det som är olagligt att dela. Vi berättar vad vi har utelämnat och varför. Kopian innehåller inte heller uppgifter om andra personer, våra interna anteckningar eller vissa uppgifter om säkerhet och trygghet. De saknas i alla nedladdningar av uppgifter. Om lagen eller ett polisärende gör att vi måste vänta skickar vi kopian senare. Om du aldrig bekräftade din e-postadress kan du skriva till oss från den adressen, så skickar vi dig länken. Länken fungerar i upp till 7 dagar. Om den inte fungerar längre, be oss om en ny. Rättslig grund för kopian: vårt avtal med dig, villkoren.

Vi raderar dina berättelser, kommentarer, foruminlägg och meddelanden och din profil 12 månader efter att spärren började. Vi mejlar dig 30 dagar innan. Avsnitt 5 nämner två fall där vi raderar dem efter 30 dagar. Om du ber oss att radera dem tidigare skickar vi dig kopian först och raderar dem inom en månad från att du bad om det. När vi har raderat dem kan vi inte ta tillbaka dem, inte ens om du får rätt i ett överklagande. Vi sparar spärren, ärendet om den och den omkodade e-postadressen längre. Vi sparar också de uppgifter som avsnitt 5 räknar upp med en egen tidsgräns. Om lagen kräver att vi sparar något längre sparar vi bara det.

Om vi häver spärren raderar vi den omkodade adressen och du kan radera kontot. Du kan invända mot det vi sparar. Då tittar en människa på dina skäl och svarar dig. Rättslig grund för det vi sparar: vårt berättigade intresse av att hålla personer med en spärr ute och av att kunna visa varför vi stängde kontot.

Förelägganden från myndigheter. Vi agerar på avlägsnandeordrar och andra förelägganden, och sparar borttaget innehåll så som lagen kräver. Rättslig grund: rättslig förpliktelse.

Säkerhet och att stoppa spam. Omkodade ip-adresser, ip-adressen för varje inloggning, gränser för inloggning och gränser mot spam. Rättslig grund: vårt berättigade intresse av att hålla konton och {{productName}} säkra.

Se till att appen fungerar. Anteckningarna om appens begäranden (ovan), för att hitta och rätta fel och för att spåra ett problem du berättar om. Rättslig grund: vårt berättigade intresse av en app som fungerar.

Ditt land. Vi frågar inte efter det. Vi läser av det från din anslutning när du skapar ditt konto, och vi läser aldrig av exakt var du är. Det avgör vilka åldrar som gäller för dig: åldern för att gå med, och åldern då en förälder eller vårdnadshavare måste säga ja för den som är yngre. Vi använder det också för att dölja berättelser som inte är tillgängliga där du är. Och vi räknar läsningar, gilla-markeringar, kommentarer och medlemmar per land, som summor.

Rättslig grund: vår rättsliga förpliktelse att följa åldersreglerna där du bor. För de andra användningarna är det vårt berättigade intresse av att respektera upphovsrätten och visa vad som är populärt i varje land.

Din provins eller delstat, bara i Kanada och USA. Vissa provinser och delstater har egna åldersregler (se ”Åldersgränser per land”). När du skapar ditt konto där läser vi av din provins eller delstat från din anslutning, så att rätt åldrar gäller. Vi läser aldrig av exakt var du är. Vi sparar den bara om platsen har egna åldersregler, och vi använder den inte till något annat.

Ibland kan vi inte avgöra vilken provins eller delstat du är i. Då gäller de strängaste åldrarna i det landet:

- i Kanada måste en förälder eller vårdnadshavare säga ja om du är under 14 år;
- i USA kan du inte gå med om du är under 14 år. En förälder eller vårdnadshavare måste säga ja om du är under 18 år.

Om vi har fått fel, skriv till oss så rättar vi det. Rättslig grund: vårt berättigade intresse av att följa ålderslagarna på platsen där du bor och skydda minderåriga.

Svara dig. Vi svarar på supportfrågor och begäranden om uppgifter. Rättslig grund för support: avtalet mellan oss (GDPR artikel 6.1 b). Rättslig grund för begäranden om uppgifter: vår rättsliga förpliktelse att svara på begäranden om dina uppgifter.

Lärarmärken och diplom. Vi kontrollerar att du undervisar, och skriver ut diplom med din pseudonym eller ditt användarnamn. Rättslig grund: ditt samtycke för Lärarmärket; avtalet med dig för diplom (GDPR artikel 6.1 b).

Behålla foruminlägg efter att ett konto har raderats. För att konversationerna fortfarande ska gå att förstå finns inläggen kvar under ”Raderat konto”. Rättslig grund: vårt berättigade intresse av att diskussioner går att läsa. Du kan be oss att ta bort personliga uppgifter i dem.

Spara uppgifter om det blir en tvist. Vi sparar anmälningar och beslut en begränsad tid efter att de har avslutats. Rättslig grund: vårt berättigade intresse av att kunna visa vad som hände om ett beslut ifrågasätts.

Räkna vad som fungerar. Vi räknar det här som summor, utan cookies och utan att spåra någon:

- publicerade verk, kapitel och kommentarer;
- läsningar och utlästa kapitel;
- nya konton, aktiva medlemmar och läsare som kommer tillbaka;
- skribenter som lägger till ord i sina kapitel, och hur många ord de lägger till tillsammans;
- minuter i appen och minuter av läsning.

För att räkna aktiva medlemmar sparar vi ett datum per medlem: den senaste dagen du använde appen. Varje ny dag ersätter den gamla, så datumet blir aldrig en lista över dagar eller sidor. Vi raderar datumet 35 dagar efter ditt senaste besök.

För att räkna skribenter och ord använder vi alla medlemmars skrivdagar. Vi sparar bara summorna, och summorna visar aldrig vem som skrev. Vi kan visa en månads summor på våra sidor, men bara när minst fem medlemmar skrev den månaden.

Vi räknar också hur många medlemmar varje land har. Vi kan visa den summan på våra sidor, bara för länder med fem medlemmar eller fler. I summan ingår medlemmar i alla åldrar, och den visar aldrig någons namn eller ålder.

Rättslig grund: vårt berättigade intresse av att veta hur det går för {{productName}} och visa det.

Radera konton som ingen använder. För det sparar vi ett andra datum, skilt från det ovan: den senaste dagen du loggade in eller använde appen. Varje ny dag ersätter den gamla. Vi sparar datumet så länge du har ett konto. Så länge ingen använder ett konto händer det här:

- vi mejlar en påminnelse en gång om året, och var 3:e månad under det femte året;
- efter 5 år mejlar vi dig att kontot stängs om 30 dagar;
- den dag det stängs mejlar vi en länk för att ladda ner en kopia av dina uppgifter. Länken fungerar i 14 dagar från den dagen, och du måste logga in för att använda den;
- sedan raderar vi kontot och allt i det, på samma sätt som när du raderar det själv.

För att behålla kontot loggar du in och använder webbplatsen när som helst innan dess. Det räcker inte att bara ladda ner kopian. Rättslig grund: vi sparar personuppgifter bara så länge de behövs (GDPR artikel 5.1 e).

Berättelsearkivet. När vi raderar ett oanvänt konto sparar vi dess berättelser, kapitel och Story Atlas (inte bilder) i ett privat arkiv i 5 år till. Vi gör det för att skribenten ska kunna få tillbaka dem. Ingen läser arkivet, inte heller vårt team. Inget arkiveras när du raderar ditt konto själv.

Tillsammans med berättelserna sparar vi det som gör att vi kan känna igen skribenten: födelseåret, pseudonymen och användarnamnet. Vi sparar också e-postadressen i omkodad form (ett hashvärde), aldrig själva adressen.

För att få tillbaka berättelserna öppnar du ett nytt konto med samma e-postadress och bekräftar den. Sedan anger du födelseåret och dessutom pseudonymen, användarnamnet eller titeln på en berättelse. Efter tre felaktiga försök låses formuläret i en dag.

Vi raderar arkivet efter 5 år. Vi raderar det tidigare om berättelserna hämtas tillbaka, om du ber oss om det eller om {{productName}} stängs. Rättslig grund för arkivet: vårt och skribentens berättigade intresse av att verken inte går förlorade (GDPR artikel 6.1 f). Du kan invända när som helst.

Förslag utifrån läsning. När du läser ut en berättelse kan den räknas in i ”Liknande berättelser”. Listan visar berättelser som minst 5 av samma läsare har läst ut. Den använder summor utan namn. Sidan Läs visar också ”För att du har läst”, utifrån berättelserna du har läst ut. Det är på för vuxna och av för den som är under 18 år. Du kan stänga av det eller slå på det i Inställningar › Integritet. Rättslig grund: vårt berättigade intresse. Medlemmar under 18 år väljer själva om de vill slå på det.

Din tidszon och dina läsdagar. Vi använder din tidszon för tysta timmar, påminnelser, tiderna i dina mejl och ditt läsdiagram. Vi använder den inte till något annat. Om vi inte känner till den använder vi den huvudsakliga tidszonen i ditt land. Om du ber oss att räkna dina läsdagar, med eller utan svit, sparar vi också hur många minuter du läser varje dag, ditt dagliga mål och tiden för din påminnelse. Ingen annan medlem kan se det. Rättslig grund: avtalet med dig. För de tysta timmarna som skyddar medlemmar under 18 år är det vårt berättigade intresse av att de får vila på natten.

Dina skrivdagar. Vi visar dig vilka dagar du skrev och hur långt du har kommit i din skrivmånad. Rättslig grund: avtalet med dig.

Skriver just nu. Din avatar kan synas i raden ”skriver just nu” på startsidan om:

- du är 18 år eller äldre;
- din profil är öppen för alla;
- du har sparat eller publicerat ett kapitel de senaste 7 dagarna.

Varje ansikte leder till en profil. Raden visar aldrig vad någon skriver, och siffran bredvid är en summa. När ingen har skrivit visas inte raden. De du har blockerat ser dig aldrig där. Vi visar aldrig någon under 18 år.

Det är på för vuxna. Du kan stänga av det när som helst i Inställningar › Integritet (”Visa mig i Skriver just nu”). Vi lagrar inget nytt för det utöver det valet. Rättslig grund: vårt berättigade intresse av att visa att verkliga människor skriver här. Du kan invända genom att stänga av det.

Lösennycklar. Med en lösennyckel loggar du in med ditt fingeravtryck, ditt ansikte eller ditt skärmlås i stället för ett lösenord. Om du lägger till en sparar vi bara dess offentliga nyckel och ett namn på den. Den offentliga nyckeln är en kod som gör att vi kan kontrollera att det är du, och den kan inte användas för att logga in. Namnet gör att du kan skilja dina lösennycklar åt. Ditt fingeravtryck, ansikte eller skärmlås lämnar aldrig din enhet.

Inloggningslänkar och koder. Om du loggar in med en länk eller en kod mejlar vi den till ditt kontos adress via Brevo. Den fungerar en gång och slutar gälla efter en timme.

Där vi utgår från ett berättigat intresse kan du invända, så som vi förklarar i ”Dina rättigheter”.

Ta tillbaka samtycke. Vi utgår från ditt samtycke bara för frivilliga extrafunktioner. Du kan ta tillbaka det när som helst genom att skriva till {{privacyEmail}} eller via Kontakta oss. Det vi gjorde innan du tog tillbaka det är fortfarande lagligt. Om du vill att vi slutar använda dina uppgifter för att sköta ditt konto raderar du kontot.

För ung för att själv samtycka i ditt land. Var du bor avgör från vilken ålder du själv kan samtycka till hur dina uppgifter används. Den är 16 år i Rumänien. ”Åldersgränser per land” räknar upp de andra länderna. Om du är yngre måste en förälder eller vårdnadshavare också säga ja. Vi mejlar dem en länk. Tills de säger ja kan du bara läsa. En förälder eller vårdnadshavare kan ta tillbaka sitt samtycke när som helst. Då kan du bara läsa, och vi berättar för er båda vad som händer sedan.

Skydd för den som är under 18 år. Om du är under 18 år har dina inställningar från början de mest privata valen. Vuxna kan aldrig skicka meddelanden till någon under 16 år. Om du är 16 eller 17 år är meddelanden från vuxna avstängda om du inte slår på dem, och bara du kan göra det. Inget på {{productName}} berättar för en vuxen hur gammal du är. Du får inga reklammejl, och tysta timmar gäller för notiser.

Automatiska beslut. Vi låter aldrig en dator ensam fatta ett beslut om dig som har rättsliga eller liknande allvarliga följder. Vissa saker är delvis automatiska, och det finns alltid en människa att vända sig till:

- Ålderskontrollen. Didits uppskattning från en selfie avgör vilken åldersgrupp du hör till. Om resultatet är fel kan du be någon i vårt team att kontrollera din ålder. De kan be dig om ett åldersbevis.

Det här gör vi aldrig. Vi säljer inte dina uppgifter. Vi använder dem inte för att välja annonser, inte för någon. Bara ”För att du har läst” ger dig förslag utifrån berättelserna du har läst ut. ”Liknande berättelser” använder bara summor utan namn. Ett och samma reglage stoppar båda från att använda berättelserna du läser ut (se ”Förslag utifrån läsning”).

## 4. Vem mer ser dem

**I korthet**

- Didit, för ålderskontrollen.
- Företagen som lagrar {{productName}} och skickar våra mejl, vart och ett med ett avtal med oss. De flesta finns i EU.
- Vi använder inte dina uppgifter för att välja annonser.

**Hela texten**

Andra människor på {{productName}}. De läsare som dina inställningar och åldersgränser tillåter ser det du publicerar, under din pseudonym eller ditt användarnamn. De du skriver till ser dina meddelanden. Medlemmar i ett rum eller en klass ser det du publicerar där, och din lärare ser det du delar med klassen. Om du är vuxen och inte har stängt av det kan besökare se att du skriver just nu (avsnitt 3). De ser aldrig vad du skriver där.

Skribenter ser sina läsare bara som summor. Under fem läsare ser de ”färre än 5”. Ingen annan ser din e-postadress, din ålder, ditt födelsedatum eller resultatet av din ålderskontroll.

Sökmotorer och AI-verktyg. Sökmotorer och AI-verktyg, till exempel AI-sök, kan öppna två saker, så att människor kan hitta dem:

- förstasidorna för publicerade berättelser (titel, pseudonym, baksidestext och taggar);
- profilerna för medlemmar som är 18 år eller äldre.

De företagen sparar och använder det de läser enligt sina egna regler. De kan inte öppna texten i dina kapitel, profiler för medlemmar under 18 år, dina meddelanden eller dina läslistor. Vi ger aldrig dina texter till någon för att träna AI. Rättslig grund: vårt berättigade intresse av att hjälpa läsare att hitta berättelser och skribenter (GDPR artikel 6.1 f).

Vårt team. Bara de i teamet som behöver dina uppgifter för sitt arbete kan se dem. Vi loggar när de öppnar något känsligt, till exempel din fullständiga e-postadress, ett anmält meddelande, en bild som hålls tillbaka eller ditt åldersbevis. De läser privata meddelanden bara när meddelandena är en del av en anmälan eller när lagen kräver det. När en människa kontrollerar din ålder ser den personen i teamet ditt födelsedatum och de åldersbevis du skickar. Ingen annan i teamet gör det.

Företag som arbetar åt oss. De här företagen hanterar uppgifter enligt våra instruktioner, med ett avtal som skyddar dem (ett personuppgiftsbiträdesavtal). Bara Didit använder också vissa uppgifter för ett eget syfte, och deras rad här nedanför säger vilka:

- Didit (ålderskontroll). Vårt avtal är med Didit Identity, Inc., ett företag i USA. Själva kontrollen görs i EU (Irland) och lagras där. Didit behandlar selfien för att kontrollera din ålder och sparar bara det som vårt avtal med dem tillåter. Didit använder också vissa uppgifter från kontrollerna för att förhindra bedrägerier, i en form som döljer vem du är. För den användningen ansvarar Didit, inte vi.
- Supabase (vår databas, inloggning och fillagring), i EU (Irland).
- Cloudflare (lagring av webbplatsen, genom Cloudflare Pages), ett amerikanskt företag som omfattas av EU–US Data Privacy Framework.
- Brevo (skickar våra mejl), i EU.
- Google Workspace (vår e-postlåda). Google får mejlen du skickar till oss. Företaget omfattas av EU–US Data Privacy Framework.

- Cloudflare Workers AI (smart sökning). När du söker gör Cloudflare om dina sökord till siffror. Det gör samma sak med berättelsernas offentliga titlar, baksidestexter och taggar. Då kan vi hitta berättelser som betyder samma sak, även när orden är andra eller felstavade. Cloudflare gör det bara åt oss, sparar ingenting och tränar aldrig på det. För sökningen skickar vi aldrig kapiteltext, privata meddelanden eller något om dig. Cloudflare omfattas av EU–US Data Privacy Framework.
- Cloudflare Workers AI (översättning av anmälningar). När våra moderatorer inte kan läsa språket i en anmälan kan de låta en maskin översätta texten. Cloudflare får den anmälda texten, anteckningarna från dem som anmälde den och en eventuell överklagan. Om ett privat meddelande blir anmält får Cloudflare också upp till fem meddelanden före det. Vi lägger inte till användarnamn, men texten kan innehålla namn som människor har skrivit. Cloudflare gör det bara åt oss och tränar aldrig på texten. Cloudflare sparar inte texten, om inte lagen eller företagets egna villkor kräver det. Det är alltid en människa som fattar beslutet. Cloudflare omfattas av EU–US Data Privacy Framework.

Tjänster du väljer att använda. När du loggar in med Google, Microsoft eller Discord får det företaget uppgifter enligt sina egna integritetsregler. Inget laddas från dem förrän du trycker på deras knapp.

Skolor. Om du är med i ett klassrum får skolan de uppgifter som läraren hanterar för klassen, till exempel betyg och synpunkter.

Din förälder eller vårdnadshavare. Om du är för ung för att själv samtycka i ditt land får de begäran om samtycke och kan be om dina uppgifter åt dig.

Myndigheter. Vi delar uppgifter med myndigheter bara när lagen kräver det, eller när någons liv eller säkerhet är i fara. Det kan vara polisen, åklagare, domstolar, PTS (heter Digitaliseringsmyndigheten från och med den 1 januari 2027), IMY eller andra.

Rådgivare. Våra jurister och revisorer, när de behöver uppgifterna för att ge oss råd, med tystnadsplikt.

Uppgifter utanför EU. De flesta av dina uppgifter stannar i EU. Cloudflare omfattas av EU–US Data Privacy Framework, en uppsättning dataskyddsregler som amerikanska företag ansluter sig till. Vi skickar uppgifter utanför EU bara i två fall:

- Europeiska kommissionen har beslutat att landet skyddar uppgifter ordentligt;
- företaget har skrivit under kommissionens standardavtalsklausuler, som är fasta regler för att skydda uppgifter.

Du kan be oss om en kopia av de här skyddsåtgärderna på {{privacyEmail}}.

Ålderskontroller utanför EU. Didit är ett företag i USA, men det gör ålderskontrollen i EU (Irland). Några av Didits egna leverantörer, till exempel för e-post och felrapporter, finns i USA. När de hanterar personuppgifter använder Didit EU–US Data Privacy Framework eller kommissionens standardavtalsklausuler.

Annonser. Vi använder inte dina uppgifter för att välja annonser, inte för någon.

## 5. Hur länge vi sparar dem

**I korthet**

- Varje slags uppgift har sin egen tidsgräns, som står här nedanför. Anmälningar sparas i 3 år efter att de har avslutats.
- När du raderar ditt konto raderar vi dina uppgifter och dina berättelser, utom det som lagen säger att vi måste spara. Dina foruminlägg finns kvar och visas som ”Raderat konto”.
- Om ingen använder ett konto på 5 år mejlar vi dig och stänger det 30 dagar senare. Vi raderar det på samma sätt 14 dagar efter det. Berättelserna ligger kvar i ett privat arkiv i 5 år till.

**Hela texten**

Vi sparar uppgifter bara så länge vi behöver dem. Sedan raderar våra system dem automatiskt.

Ditt konto

- Uppgifter om konto och profil: så länge du har ett konto. När du raderar ditt konto stänger vi det direkt och raderar det för gott efter 14 dagar, om du inte ändrar dig.
- Innehållet och profilen i ett konto som är avstängt med en spärr: 12 månader efter att spärren började (30 dagar i de två fallen nedan), eller inom en månad om du ber oss att radera dem. Medan ett överklagande, ett ärende eller ett föreläggande från en myndighet är öppet väntar vi med det som det gäller. Om spärren är äldre än den här versionen av policyn börjar de 12 månaderna den dag då versionen publiceras.
- Spärren, ärendet om den och den omkodade e-postadressen: 3 år efter att spärren började, eller efter att vi har beslutat om ditt överklagande om det är senare. Om vi har bekräftat en sexuell bild av ett barn: 5 år. Om vi stängde kontot bara för att du inte skickade ett åldersbevis: 12 månader. Sedan raderar vi dem.
- Uppgiften om att du godkände villkoren och den här policyn, med version och datum: vi sparar den som bevis även efter att ditt konto har raderats. Vi raderar den när ingen längre kan ställa rättsliga krav som gäller den.
- Ditt användar-id ges aldrig till någon annan, inte ens efter att ditt konto har raderats.
- Konton som aldrig blir klara: om du inte bekräftar din e-postadress påminner vi dig efter 7 dagar. Efter 30 dagar raderar vi kontot och allt i det.
- I ett land där lagen kräver ålderskontrollen raderar vi kontot och allt i det om ingen kontroll har godkänts inom 14 dagar och du inte har skickat ett åldersbevis. Om du har skrivit något på {{productName}} mejlar vi dig först och väntar minst 7 dagar efter det mejlet. I andra länder stänger vi kontot om vi ber om ett åldersbevis för att vi tror att ditt födelsedatum är falskt och du inte skickar det inom 14 dagar. Vi raderar det, spärren och den omkodade e-postadressen efter 12 månader. Vi raderar också kontot och allt i det om en förälder eller vårdnadshavare inte säger ja inom 14 dagar. Även här gäller att vi mejlar dig först och väntar minst 7 dagar efter det mejlet om du har skrivit något. Om en förälder eller vårdnadshavare säger nej raderar vi det direkt.
- För ett konto som vi har stängt raderar vi innehållet och profilen efter 30 dagar i två fall. Antingen har vi goda skäl att tro att du inte är gammal nog att gå med i ditt land, eller så måste en förälder eller vårdnadshavare säga ja och har inte gjort det. Vi skickar dig kopian först. Det här gäller inte nya konton som väntar på svar från en förälder eller vårdnadshavare: för dem gäller de 14 dagarna ovan.
- De 14 dagarna för ålderskontrollen börjar när du går med. De börjar om ifall du flyttar till ett land där lagen kräver kontrollen, eller när vi ber dig om ett åldersbevis. Om en förälder eller vårdnadshavare ska skicka beviset väntar vi tills deras länk har gått ut.
- Om du inte är gammal nog att gå med i ditt land sparar vi inget av det du skrev in.

Ålderskontroll

- Ditt resultat, hur kontrollen gjordes och datumet: så länge du har ett konto.
- Den tillfälliga kopplingen mellan ditt konto och din session hos Didit: raderas så fort resultatet kommer.
- Hos Didit: vi raderar kontrollen, med fotot, så fort vi har resultatet. Didit raderar allt som är kvar senast efter 30 dagar.

En förälders eller vårdnadshavares samtycke

- Uppgiften om samtycket: så länge kontot finns. Den säger vem som sa ja, när, vilken e-postadress det skickades till och vilken version av den här policyn de såg.

Det du skapar

- Berättelser, kapitel, kommentarer och bilder: tills du raderar dem, eller tills ditt konto raderas. Det som har raderats tas bort från våra system inom 30 dagar.
- Foruminlägg: de finns kvar efter att ditt konto har raderats, under ”Raderat konto”, tills en moderator eller rummet tar bort dem.
- Poäng i en klass, och anteckningen om vilka kapitel du öppnade där: raderas 30 dagar efter att klassen har arkiverats, eller när du lämnar klassen.
- Privata meddelanden: raderas när båda har raderat konversationen.
- Kopior i säkerhetskopior: skrivs över inom 30 dagar.

Trygghet

- Anmälningar, med namn och e-postadress till den som anmälde: 3 år efter att anmälan har avslutats, sedan raderas de.
- Modereringsbeslut, motiveringar och överklaganden: 3 år efter att ärendet har avslutats, sedan raderas de.
- Anmälda privata meddelanden, med upp till 20 meddelanden före varje: 3 år efter att vi har beslutat, sedan raderas de.
- Innehåll som har tagits bort efter en avlägsnandeorder om terrorisminnehåll: sparas i 6 månader, så som lagen kräver, om inte en myndighet ber om längre tid.
- Innehåll som ingår i ett öppet rättsfall: sparas tills fallet är avslutat.
- Bevis som sparas till polisen i ett ärende om ett barns säkerhet: så länge polisen eller en domstol behöver dem för ärendet. Sedan raderar vi dem.
- Anteckningar som vårt team lämnar om ditt konto: 3 år från att varje anteckning skrevs. Vi sparar uppgifterna om vad teamet har gjort lika länge.
- En misstänkt sexuell bild av ett barn: vi raderar själva bilden direkt och sparar den aldrig. Vi sparar bevisen i 5 år. Bevisen är ärendet, kontot och när bilden laddades upp och hittades. Där ingår också filens fingeravtryck (ett SHA-256-hashvärde, en kod som räknas ut från filen) och en moderators korta beskrivning till polisen. Vi sparar dem längre bara om polisen ber om dem inom den tiden. Ip-adresser har en egen gräns, under ”Säkerhet” nedan. Om vi senare kommer fram till att bilden inte visade detta raderar vi bevisen direkt, med ip-adresserna. Vi sparar dem bara om polisen har bett om dem. Om vi redan har berättat det för polisen berättar vi också för dem att vårt beslut var fel.

Säkerhet

- Anteckningarna om appens begäranden: 30 dagar.
- Den fullständiga ip-adressen som Supabase sparar för en inloggning: tills du loggar ut på den enheten. En misstänkt sexuell bild av ett barn är undantaget (nedan).
- Omkodade ip-adresser: raderas efter 30 dagar. En misstänkt sexuell bild av ett barn är undantaget (nedan).
- Ip-adresser som sparas till polisen, när vårt team bekräftar en misstänkt sexuell bild av ett barn: vi sparar de ip-adresserna, fullständiga och omkodade, i 12 månader. Vi sparar dem längre bara om polisen ber om dem inom den tiden. Bara de i teamet som arbetar med barns säkerhet kan se dem.
- Listan över enheter där du är inloggad: en enhet finns kvar på listan tills du loggar ut där eller loggar ut överallt. Listan försvinner när du raderar ditt konto.

Begäranden och support

- Filerna när du laddar ner dina uppgifter: raderas 7 dagar efter att de är klara.
- Dokumentation av begäranden om uppgifter: 3 år efter att begäran har avslutats. Den säger vad som begärdes, när, hur vi kontrollerade vem som frågade och vad vi skickade. Den innehåller inte filerna.
- Supportfrågor: 2 år efter att frågan har avslutats.

Frivilliga extrafunktioner

- Bevis för Lärarmärket: raderas så fort vi har kontrollerat det. Vi sparar bara hur du ansökte, vårt beslut, datumet och vem som beslutade.
- Åldersbevis: raderas så fort vi har beslutat, senast inom 30 dagar. Vi sparar bara resultatet, datumet och vem som beslutade. Om en förälder eller vårdnadshavare hjälpte till raderar vi deras e-postadress och länken inom 30 dagar efter att länken har använts eller gått ut.
- Din tidszon: bara den senaste, tills ditt konto raderas.
- Dina läsdagar: minuterna för varje dag raderas efter 14 dagar. Om du stänger av räkningen raderar vi minuterna, målet och tiden för påminnelsen direkt.
- Dina skrivdagar: 400 dagar. Om ditt konto raderas före det raderar vi dem samtidigt.
- Diplom: raderas när ditt konto raderas. Diplomets kod visar då ”inte längre tillgängligt”.

Uppgifter som lagen kräver att vi sparar

- Fakturor och räkenskaper, om sponsorer eller skolor betalar oss: 7 år efter slutet av det år de hör till. Den svenska bokföringslagen kräver det.

## 6. Dina rättigheter

**I korthet**

- Se dina uppgifter och ladda ner en fullständig kopia från Inställningar. Du kan öppna den i andra appar. Du får också dina berättelser som Word-filer.
- Rätta dem, radera dem eller invänd mot hur vi använder dem.
- Klaga hos IMY, den svenska dataskyddsmyndigheten, eller hos myndigheten där du bor.

**Hela texten**

Du har de här rättigheterna när det gäller dina uppgifter. Det är gratis att använda dem.

- Se dina uppgifter och få en kopia. I Inställningar kan du ladda ner allt du har lagt in på {{productName}}, och dessutom dina kontouppgifter och ditt användar-id. Andra appar kan läsa filen. Du kan också ladda ner dina berättelser som Word-filer, en per berättelse eller alla på en gång.
- Ta med dina uppgifter någon annanstans. Samma nedladdning ger dig dina uppgifter i en form som du kan flytta till en annan tjänst.
- Rätta dem. Det mesta kan du ändra själv i Inställningar. Fråga oss om allt annat.
- Radera dem. Du kan radera ditt konto och dess uppgifter från Inställningar, på vilken enhet som helst eller på webbplatsen. Du kan också radera enskilda berättelser, kommentarer och inlägg när som helst.
- Begränsa hur vi använder dem, till exempel medan vi kontrollerar ett klagomål från dig.
- Invända mot hur vi använder dem, där vi utgår från vårt berättigade intresse. Då slutar vi, om vi inte har starka skäl som lagen godtar.
- Ta tillbaka ditt samtycke när som helst. Se ”Varför vi använder dem”.
- Be att en människa tittar igen på alla beslut som har fattats med ett automatiskt verktyg.

Så frågar du. Använd Inställningar, Kontakta oss eller {{privacyEmail}}. Vi svarar inom en månad. Om en begäran är komplicerad kan vi behöva upp till två månader till. I så fall berättar vi det under den första månaden.

Om du frågar på annat sätt än från ditt konto kontrollerar vi först att du är den du säger att du är. Vi skickar en länk till ditt kontos e-postadress eller ber dig att logga in. Vi skickar aldrig dina uppgifter till någon annan adress.

Om du är för ung för att själv samtycka i ditt land. Du kan ladda ner dina egna uppgifter från ditt eget konto. En förälder eller vårdnadshavare kan också fråga åt dig; vi jämför dem med uppgiften om samtycket först.

Klagomål. Om du tycker att vi har gjort något fel, berätta det för oss först om du kan. Du kan alltid klaga hos Integritetsskyddsmyndigheten (IMY), den svenska dataskyddsmyndigheten (imy.se). Du kan också klaga hos myndigheten där du bor eller arbetar, till exempel ANSPDCP i Rumänien (dataprotection.ro).

## 7. Cookies och lagring

**I korthet**

- Inga spårningscookies.
- Vi lagrar bara det som appen behöver för att fungera på din enhet, till exempel för att hålla dig inloggad. Därför finns det ingen cookieruta.

**Hela texten**

Vi använder inga spårningscookies, och vi låter ingen annan spåra dig genom {{productName}}.

Det vi lagrar på din enhet. Bara det som {{productName}} behöver för att fungera, för att du har bett om att få använda det. Inget av det är en cookie. Din inloggning och svaren du ger innan du öppnar vissa berättelser skickas till våra servrar med varje begäran, så att vi vet vad vi ska visa dig. Resten finns kvar på din enhet tills du skickar det, eller tills vi sparar det på ditt konto:

- auth-session: håller dig inloggad. Tills du loggar ut.
- interface-language: språket du har valt. Tills du ändrar det.
- theme-preference, theme-look-choice och theme-shown-look: ljust läge eller nattläge och utseendet du har valt, så att sidan öppnas med det. Tills du ändrar dem.
- high-contrast och less-motion: dina val för visningen. Tills du ändrar dem.
- tmc-reading-settings: dina läsinställningar, till exempel textstorlek och typsnitt. Tills du ändrar dem.
- story-reading-language: språkversionen du har valt för en berättelse. Tills du rensar webbläsarens lagring.
- remembered-… (en post för varje slags plats): var du var i en berättelse eller dess Story Atlas, så att den öppnas där igen. Vi sparar högst 200 platser av varje slag. Tills du rensar webbläsarens lagring.
- recent-searches: dina senaste sökningar, som bara visas för dig. Tills du rensar dem.
- story-list-sort: hur du har sorterat en lista med berättelser. Raderas när du stänger fliken.
- path-after-sign-up: sidan du ska komma tillbaka till när du har skapat ett konto. Raderas när du är tillbaka.
- visitor-said-adult: att du har sagt att du är 18 år eller äldre innan du öppnade en berättelse med 18+ utan att vara inloggad. Tills du rensar webbläsarens lagring.
- forum-thread-draft:… och writing-drafts: en forumtråd eller ett kapitel som du inte har skickat klart. Inget går förlorat om anslutningen bryts. Raderas när det har nått oss.
- tmc-atlas-visits, atlas-storyline-view och atlas-tree-swipe-seen: vilka tips i Story Atlas du har sett och vilken vy du har valt. Tills du rensar webbläsarens lagring.
- website-content:…: den senaste kopian av en webbsida du öppnade, som visas om sidan inte går att ladda. Tills en nyare kopia ersätter den.
- reader-counted-chapters, forum-counted-threads och tmc-atlas-visit-counted: att det här besöket redan har räknat ett kapitel, en tråd eller ett besök i Story Atlas. Då räknar vi inget två gånger. Raderas när du stänger fliken.
- closed-notices: meddelandena du har stängt högst upp på sidan. Raderas när du stänger fliken.
- offer-banner-hidden: erbjudandet du har stängt högst upp på sidan. Tills du rensar webbläsarens lagring.
- joinPrompt.visit och joinPrompt.notNow: om vi redan har frågat om du vill gå med, och att du svarade ”Inte nu”. Då frågar vi dig inte för ofta. Den första raderas när du stänger fliken. Den andra finns kvar tills du rensar webbläsarens lagring.
- kept-sketch: det du skrev i den lilla editorn på startsidan, så att det blir ett utkast i ditt nya konto. Raderas när du skapar ett konto. Vi använder det inte efter 30 dagar.
- reading-place-before-sign-in: var du var i en berättelse innan du loggade in, så att den hamnar i ditt bibliotek. Raderas när du har loggat in. Vi använder det inte efter en dag.
- social-sign-up-answers: dina svar när du skapar ett konto, även ditt födelsedatum, medan du är hos Google, Microsoft eller Discord. Raderas när du kommer tillbaka eller stänger fliken.
- visitor-said-mature och visitor-said-historical: att du har gått med på att öppna en berättelse med innehåll för vuxna eller ett historiskt dokument utan att vara inloggad. Raderas när du stänger fliken.
- finish-account-shown-…: att vi har visat dig sidan ”Gör klart kontot” under det här besöket. Raderas när du stänger fliken.
- recipe-ticks:… och cook-view:…: ingredienserna du har bockat av i ett recept och vilket steg du är på. Bockarna finns kvar tills du rensar dem. Vi glömmer steget efter 12 timmar.
- canva-trip: vilken berättelse du gör ett omslag till, medan du är hos Canva. Raderas när du stänger fliken.
- staleBuildReloadAt: när sidan senast laddades om för att få en nyare version av {{productName}}. Raderas när du stänger fliken.
- staff-…: hur vårt team har ordnat sina egna sidor. Bara teamet har de här.

Det vi inte lagrar. Inga annonscookies, inga analyscookies och inget som följer dig på andra webbplatser. Vi räknar besökare utan cookies.

Eftersom allt vi lagrar behövs för att {{productName}} ska fungera kräver lagen inte att vi frågar först. Därför finns det ingen cookieruta.

Varje nytt skript och allt nytt som lagras kontrolleras innan det publiceras, så att listan fortsätter att stämma.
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
  legal_documents.id, '1.1', 'sv', $legal_text$Riktlinjer för gemenskapen$legal_text$,
  $legal_text$## I korthet

- Skriv fritt och var varsam om andra.
- En berättelse får visa allt som en bra berättelse behöver. Den får inte användas för att skada verkliga människor.
- Håll alla trygga, särskilt den som är under 18.
- Publicera dina egna verk, ange en ärlig åldersgräns och märk fan fiction, parodi och hjälp av AI.
- Anmäl det som är fel. En människa läser varje anmälan.

## Därför har vi regler

{{productName}} är en plats för att skriva, och mörka, märkliga och smärtsamma berättelser är också välkomna. Människor publicerar och säger vad de tänker bara när de känner sig trygga. Därför ger de här riktlinjerna dina berättelser stor frihet och ber dig att vara varsam om andra människor.

De gäller överallt: i berättelser, kapitel, kommentarer, forum, rum, profiler, användarnamn, bilder och privata meddelanden. De gäller på samma sätt för det du har gjort själv och det som är gjort med AI. De gäller också för teamets konton.

## 1. Berättelser är fria, människor är verkliga

**I korthet**

- Berättelser får utforska våld, grymhet, sorg, övergrepp och brott.
- En berättelse får inte sexualisera barn, lära ut hur man gör verklig skada eller rikta sig mot verkliga människor.

**Hela texten**

Karaktärer får hata, och berättare får göra fruktansvärda saker. En dikt får handla om förtvivlan utan att trösta. Allt det är välkommet här när du sätter en ärlig åldersgräns och märker innehållet.

Alla slags politiska idéer är också välkomna. Du får diskutera dem, kritisera dem eller visa dem i en berättelse, även genom karaktärer som tror på dem. Samma regel gäller för alla sidor. Du får inte använda en berättelse, en dikt eller ett inlägg för att sprida hat eller driva människor mot det.

Vi ställer en fråga om mörkt innehåll. Finns det där för att berätta något, eller för att skada? Innehåll är inte tillåtet, oavsett åldersgräns, när det:

- sexualiserar någon under 18 år, på något sätt (avsnitt 3);
- ger verkliga, användbara instruktioner för allvarlig skada. Exempel är att tillverka vapen eller sprängämnen, metoder för självmord eller självskada eller hur man döljer övergrepp;
- hyllar eller värvar till terroristgrupper, våldsbejakande extremistgrupper eller verkliga attentat;
- främjar extremism för dess egen skull, från vilken sida som helst;
- uppmuntrar till hat, diskriminering eller våld mot människor för vilka de är, även hatbrott;
- angriper, hotar eller sexualiserar en verklig person eller sprider personens privata uppgifter;
- bara finns för att chockera eller förnedra, utan någon berättelse omkring.

## 2. Var snäll mot människor

**I korthet**

- Prata om texten, inte om skribenten.
- Inga trakasserier, hot eller hat.

**Hela texten**

Ärliga synpunkter hjälper skribenter att utvecklas. Säg vad som fungerade och vad som inte gjorde det, och var konkret. Gå inte till angrepp mot personen.

Det här är inte tillåtet:

- mobbning, trakasserier, förolämpningar eller att få andra att ge sig på någon;
- hot av alla slag, även ”skämt” som låter som hot;
- hat, alltså att angripa eller förnedra människor på grund av hudfärg eller etniskt ursprung, nationalitet, religion, funktionsnedsättning, kön, könsidentitet, sexuell läggning, ålder eller någon liknande egenskap;
- att följa efter någon på {{productName}} när personen har blockerat dig, eller använda ett annat konto för att nå personen;
- användarnamn, pseudonymer eller profilbilder som är hatiska eller sexuella eller som utger sig för att vara vårt team eller {{productName}}.

## 3. Håll människor trygga

**I korthet**

- Inget sexuellt innehåll med någon under 18 år, verklig eller påhittad.
- Ingen grooming. Vuxna skickar aldrig meddelanden till någon under 16 år.
- Ingens privata uppgifter utan personens tillåtelse.

**Hela texten**

{{productName}} har både unga och vuxna läsare och skribenter. Ungas trygghet går först. Vi tillåter aldrig det som står här nedanför, och vi anmäler det till myndigheterna när lagen säger det:

- Sexuellt innehåll med någon under 18 år, verklig eller påhittad, i ord eller bild. Berättelser får handla om övergrepp och tvång och vad det gör med människor. Karaktärer som är 16 eller 17 år får ha känslor för varandra, vara tillsammans och kyssas. Berättelsen får säga att något har hänt mellan dem. Men ingen berättelse får skildra en sexuell handling med någon under 18 år, inte ens på ett milt sätt. Ingen berättelse får framställa någon under 18 år på ett erotiskt sätt. Det gäller också berättelser om övergrepp: berätta att det hände, men skildra inte handlingen. Ge en berättelse åldersgränsen Unga vuxna eller Vuxna om den handlar om övergrepp eller tvång, eller säger att något sexuellt har hänt. Lägg också till en innehållsvarning.
- Grooming: en vuxen som försöker skapa en privat relation med någon under 18 år. Den vuxna ber till exempel om bilder, personliga uppgifter eller att något ska hållas hemligt, eller ber personen att byta till en annan app.
- Att sprida någons intima bilder, eller hota att göra det.
- Verkliga hot om att skada någon, eller planer på det.

Bilder. Du får ladda upp alla bilder som inte visar någon verklig person och som aldrig visar nakenhet eller något sexuellt. Det gäller också för berättelser med åldersgränsen Vuxna, och för teckningar.

Privata uppgifter. Sprid inte någons adress, telefonnummer, e-postadress, skola, riktiga namn eller foton utan personens tillåtelse. Om du är under 18 år, skriv inte ut dina egna i profilen eller i offentliga inlägg.

Meddelanden. Vuxna kan aldrig skicka meddelanden till någon under 16 år. Om du är 16 eller 17 år är meddelanden från vuxna avstängda om du inte slår på dem. Ingen på {{productName}} kan se hur gammal du är.

Rum. Rum som någon under 16 år har skapat är bara för den som är under 16. Rum som någon har skapat som är 16 år eller äldre är bara för den som är 16 år eller äldre. Till klassrum behövs en inbjudan, och där är läraren och eleverna tillsammans.

Självskada och självmord. Berättelser får utforska det med omsorg och rätt åldersgräns. Inget får uppmuntra till det eller visa hur man gör. Om någon berättar för dig att de är i fara, anmäl det så hjälper vi till. Om det är bråttom, ring det lokala nödnumret (112 i hela EU).

Bedrägerier och olagliga varor. Försök inte lura av människor pengar, lösenord eller personliga uppgifter. Sälj inte och gör inte reklam för något olagligt, till exempel droger eller vapen.

## 4. Dina egna verk, ärligt märkta

**I korthet**

- Kopiera inte andras texter.
- Fan fiction, parodi och berättelser om verkliga personer har egna regler.
- Sätt åldersgränsen efter den starkaste delen. En åldersgräns gör aldrig förbjudet innehåll tillåtet.

**Hela texten**

Publicera dina egna verk. Kopiera inte andras texter eller bilder och ge dig inte ut för att ha gjort dem. Korta citat går bra om du anger författaren och källan. Om en berättelse kopierar ett utgivet verk kan läsare anmäla den som ”Kopierat från ett utgivet verk”. Om vi bekräftar det lägger vi till en notering eller tar bort berättelsen.

Fan fiction och parodi är välkomna när texten är din egen, inte säljs och inte kopierar långa stycken ur originalet. Märk dem och låtsas inte att de är officiella.

Påhittade berättelser om verkliga offentliga personer är tillåtna när det tydligt står att de är påhittade. De får aldrig vara sexuella, sprida privata uppgifter eller rikta sig mot privatpersoner.

AI. Ange om AI har hjälpt till: ”Ingen AI”, ”AI för idéer eller disposition” eller ”Delvis skriven av AI”.

Åldersgränser. Sätt varje berättelses åldersgräns efter den starkaste delen. Om du är osäker, välj den högre. Om en åldersgräns är för låg kan vi höja den, och då berättar vi varför. Vi sänker aldrig din.

- **För alla.** Vem får läsa: alla som är gamla nog att gå med, och det passar i skolan. Får innehålla: lindrigt våld och fara, några svordomar, romantik utan sexuella detaljer, sorgliga eller läskiga teman.
- **Unga vuxna.** Vem får läsa och publicera: den som är 16 år eller äldre. Får innehålla: grova svordomar, mer intensivt våld, sex som nämns men inte skildras, droger och alkohol. Får också innehålla självskada som skildras med omsorg, med en innehållsvarning där det behövs.
- **Vuxna.** Vem får läsa och publicera: den som är 18 år eller äldre. Får innehålla: detaljerat sex mellan vuxna, grovt våld, genren Erotik (som alltid ger åldersgränsen Vuxna).
- **Aldrig, oavsett åldersgräns:** sexuellt innehåll med någon under 18 år, verkliga instruktioner för att skada, hat eller trakasserier mot verkliga människor, bilder med nakenhet eller sexuellt innehåll.

## 5. Spela rättvist

Fuska inte och skaffa inte falsk popularitet. Vi tillåter inte:

- botar eller extra konton;
- att byta läsningar, gilla-markeringar eller följare med varandra;
- att köpa eller sälja läsningar, följare eller konton;
- spam, kedjemeddelanden eller att följa massor av konton på en gång;
- att publicera samma berättelse många gånger;
- taggar som inte passar berättelsen;
- berättelser eller inlägg som bara finns för att skicka människor till en annan webbplats.

## 6. Om du ser något som är fel

**I korthet**

- Använd Anmäl. En människa läser varje anmälan.
- Blockera vem du vill, när du vill.

**Hela texten**

Varje berättelse, kapitel, kommentar, profil, rum, tråd, inlägg, bild och meddelande har knappen Anmäl. Har du inget konto? Använd det öppna anmälningsformuläret. Det tar emot alla slags anmälningar, även om upphovsrätt och ett barns säkerhet. Vi bekräftar att vi har fått din anmälan och berättar vad vi har beslutat.

Du kan blockera vem som helst från personens profil eller en konversation. Personen kan inte skicka meddelanden till dig, nämna dig eller följa dig. Vi berättar det inte för personen.

Vi berättar aldrig för den du anmäler vem som gjorde anmälan. Du kan anmäla något som gäller ett barns säkerhet utan att uppge ditt namn.

Om du tror att någon har brutit mot reglerna, anmäl det. Häng inte ut personen, skamma inte och få inte andra att ge sig på personen. Anmäl ärligt. Att anmäla samma person om och om igen utan skäl bryter också mot reglerna, och då kan vi pausa dina anmälningar ett tag.

## 7. Om du bryter mot reglerna

**I korthet**

- Om du bryter mot reglerna kan vi stänga kontot direkt, utan varning.
- Om du bryter mot lagen eller säkerhetsreglerna gör vi det alltid.
- För allt annat varnar vi oftast först. Efter tre anmärkningar stängs kontot vid nästa regelbrott.
- Vi berättar alltid varför, och du kan överklaga.

**Hela texten**

Stängs direkt. Det här gör att kontot stängs direkt, utan varning:

- sexuellt innehåll med ett barn, eller grooming;
- terrorisminnehåll;
- verkliga hot;
- att sprida intima bilder;
- ett falskt födelsedatum;
- att dölja var du är när du går med, till exempel med en VPN;
- att kringgå en ålderskontroll, en förälders eller vårdnadshavares samtycke eller en spärr;
- att använda någon annans konto eller identitet;
- att köpa eller sälja konton.

Om vi måste kontrollera något först, till exempel en översättning, stänger vi av kontot tillfälligt tills vi har kontrollerat det.

Vi kan informera polisen.

Varningar först. För resten av riktlinjerna försöker vi först förstå vad som har hänt. Vi tittar på hur allvarligt det är, om det har hänt förut, vilken skada det gjorde och om det verkar vara med avsikt. Om innehållet är okej gör vi ingenting.

Om det bryter mot reglerna kan vi lägga till en märkning eller en notering, höja åldersgränsen eller begränsa vem som ser det. Vi kan också ta bort det, eller just den del som bryter mot reglerna. Varje regelbrott ger också en anmärkning, och den ligger kvar på kontot i 12 månader:

1. Första anmärkningen: en varning, och vi förklarar vad du ska ändra.
1. Andra anmärkningen: en varning och en begränsning i 7 dagar, till exempel inga kommentarer eller meddelanden.
1. Tredje anmärkningen: en varning, och kontot är tillfälligt avstängt i 30 dagar. Du kan fortfarande logga in, läsa, överklaga och ladda ner dina uppgifter, men inte skriva inlägg, kommentarer eller meddelanden.
1. Efter tre anmärkningar stängs kontot vid nästa regelbrott. Du får inte öppna ett nytt så länge spärren gäller. Avsnitt 15 i villkoren säger hur länge.

Vid ett allvarligt regelbrott kan vi hoppa över steg.

Vi berättar alltid vad vi har gjort, varför och om ett automatiskt verktyg var inblandat. Du kan be oss att titta igen inom sex månader. När det är möjligt beslutar en annan moderator. Alla detaljer finns i avsnitt 8 och 9 i villkoren.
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
  legal_documents.id, '1.2', 'sv', $legal_text$Kontakt och juridiska uppgifter$legal_text$,
  $legal_text$## I korthet

- Användare: {{contactEmail}} eller Kontakta oss i Inställningar.
- Myndigheter: en enda kontaktpunkt, via e-post eller anmälningsformuläret.
- Avlägsnandeordrar om terrorisminnehåll: via anmälningsformuläret. Vi agerar inom en timme.
- Dina uppgifter: {{privacyEmail}}.
- Alla kan anmäla olagligt innehåll, med eller utan konto.

## 1. För användare

**I korthet**

- Mejla {{contactEmail}} om du har en fråga, ett problem eller ett klagomål. En människa svarar inom en månad.
- Är du inloggad? Då kan du också använda Kontakta oss i Inställningar, Hjälp eller sidfoten.
- Språk: rumänska och engelska.

**Hela texten**

Alla som använder {{productName}} kan kontakta oss här.

Frågor, problem eller klagomål: mejla {{contactEmail}}. Du behöver inget konto.

Är du inloggad? Använd Kontakta oss i Inställningar, Hjälp eller sidfoten. Vi mejlar dig en bekräftelse på att vi har fått meddelandet och ger det ett referensnummer. Spara numret om du behöver skriva igen om samma sak.

En människa svarar. Vårt team läser och besvarar meddelandena, inte bara ett automatiskt system. Vi svarar inom en månad, oftast mycket snabbare.

Vill du anmäla innehåll? Använd knappen Anmäl eller det öppna anmälningsformuläret, för de går direkt till våra moderatorer.

Språk: rumänska och engelska.

## 2. För myndigheter

**I korthet**

- Kontaktpunkt för nationella myndigheter, Europeiska kommissionen och Europeiska nämnden för digitala tjänster: {{authoritiesEmail}}.
- Språk: rumänska, engelska och svenska.

**Hela texten**

Det här är vår gemensamma kontaktpunkt för myndigheter enligt förordningen om digitala tjänster (förordning (EU) 2022/2065, artikel 11). Den är till för EU-ländernas (medlemsstaternas) myndigheter, Europeiska kommissionen och Europeiska nämnden för digitala tjänster.

E-post: {{authoritiesEmail}}. Ni kan också använda vårt anmälningsformulär och välja ”Avlägsnandeorder från en myndighet” för att skicka en avlägsnandeorder.

Ni kan skicka två slags förelägganden till samma adress:

- förelägganden att agera mot olagligt innehåll (artikel 9);
- förelägganden att lämna information (artikel 10).

Vi bekräftar att vi har tagit emot föreläggandet och berättar vad vi har gjort och när.

Språk: rumänska, engelska och svenska.

Vem som driver {{productName}} och vår postadress står under ”Vem driver {{productName}}” på den här sidan.

## 3. Avlägsnandeordrar om terrorisminnehåll

**I korthet**

- Skicka avlägsnandeordrar via vårt anmälningsformulär. Välj ”Avlägsnandeorder från en myndighet”.
- Vi agerar på en avlägsnandeorder inom en timme från att vi har tagit emot den.
- Språk: rumänska, engelska och svenska.

**Hela texten**

Det här är vår kontaktpunkt för avlägsnandeordrar enligt förordning (EU) 2021/784, artikel 15. Den förordningen handlar om åtgärder mot spridning av terrorisminnehåll online.

Så skickar ni en avlägsnandeorder: använd vårt anmälningsformulär och välj ”Avlägsnandeorder från en myndighet”. Inget konto behövs. Formuläret bekräftar direkt att vi har tagit emot ordern, med tidpunkten. Om formuläret inte fungerar, mejla {{authoritiesEmail}}.

Inom en timme. Vi tar bort innehållet inom en timme från att vi har tagit emot en avlägsnandeorder, eller gör det oåtkomligt i alla EU-länder. Någon i vårt team har alltid jour för detta.

När innehållet är borttaget sparar vi det och tillhörande uppgifter i sex månader, som förordningen kräver. Vi berättar för personen som publicerade det, om ni inte säger att vi inte ska göra det.

Språk: rumänska, engelska och svenska.

## 4. Dina personuppgifter

**I korthet**

- Allt som gäller dina uppgifter: {{privacyEmail}}.

**Hela texten**

Mejla {{privacyEmail}} om allt som gäller dina personuppgifter. Du kan be om att få se, ladda ner, rätta eller radera dem.

Du kan också göra det mesta själv i Inställningar, eller använda Kontakta oss. Vi svarar inom en månad.

Med vår storlek behöver vi inte utse något dataskyddsombud. Frågor om dina uppgifter skickas till {{privacyEmail}}.

Läs mer i vår integritetspolicy.

## 5. Anmäl olagligt innehåll

**I korthet**

- Alla kan anmäla innehåll via det öppna anmälningsformuläret. Du behöver inget konto.

**Hela texten**

Använd det öppna anmälningsformuläret om du tror att innehåll är olagligt eller bryter mot våra regler. Du behöver inget konto. Är du inloggad? Använd knappen Anmäl bredvid innehållet.

När du anmäler olagligt innehåll ber formuläret om:

- den exakta länken;
- varför du tror att det är olagligt;
- ditt namn och din e-postadress;
- en försäkran om att du anmäler i god tro, alltså att du ärligt tror att anmälan stämmer.

Du behöver inte uppge ditt namn när du anmäler sexuella övergrepp mot barn.

Vi bekräftar att vi har fått din anmälan. En människa läser den och vi berättar vad vi har beslutat.

Om någon är i fara just nu, ring först det lokala nödnumret (112 i Rumänien och i hela EU). Anmälningsformuläret visar nödnummer och stödlinjer för ditt land.

I avsnitt 7, 8 och 9 i villkoren förklarar vi hur vi hanterar anmälningar.

## 6. Vem driver {{productName}}

**I korthet**

- {{operatorName}}, grundare, som privatperson.

**Hela texten**

- Drivs av: {{operatorName}}, grundare, som privatperson.
- Adress: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Sverige.
- E-post: {{contactEmail}}, eller Kontakta oss.

Inget företag driver {{productName}} i dag. Om ett företag tar över längre fram berättar vi det för dig innan det sker. Då står företagets namn, organisationsnummer, adress och momsregistreringsnummer här.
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
  legal_documents.id, '1.1', 'sv', $legal_text$Tillgänglighetsredogörelse$legal_text$,
  $legal_text$## I korthet

- Vårt mål är att uppfylla WCAG 2.2 på nivå AA, de internationella reglerna för webbplatser som alla kan använda.
- Ingen utomstående har granskat oss än. Automatiska tillgänglighetstester körs vid varje ändring.
- Berätta för oss om något är svårt att använda, så svarar en människa.
- Inga spårningscookies och inga spårningsskript från andra.

## 1. Vårt mål

**I korthet**

- Vårt mål är att uppfylla WCAG 2.2 på nivå AA på webbplatsen och i webbappen redan nu. Apparna får samma mål när de kommer.

**Hela texten**

Vi vill att alla ska kunna läsa och skriva på {{productName}}. Det gäller också den som använder skärmläsare, tangentbord, förstoring, röststyrning eller andra hjälpmedel.

Vårt mål är Web Content Accessibility Guidelines (WCAG) 2.2 på nivå AA. Den här redogörelsen gäller {{productName}}s webbplats och webbapp på {{siteUrl}}. {{productName}}s appar har inte kommit ut än. De får samma mål, och redogörelsen kommer att gälla dem också.

Så här arbetar vi för att nå dit:

- varje skärm går att använda med bara tangentbordet, med synligt fokus;
- varje knapp och fält har ett namn som skärmläsare kan läsa upp;
- varje bild har en alternativtext (en kort beskrivning i ord), som skribenten måste lägga till när bilden laddas upp;
- text och knappar uppfyller kontrastkraven i WCAG, i både ljust läge och nattläge;
- text är riktig text, aldrig en bild av text, även titlarna på berättelsernas omslag;
- varje ändring kontrolleras med automatiska tillgänglighetstester innan den publiceras.

Lagen. EU:s tillgänglighetsdirektiv är direktiv (EU) 2019/882. I Rumänien är det lag 232/2022. I Sverige är det lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Reglerna gäller sedan den 28 juni 2025 för vissa tjänster som säljs till konsumenter, till exempel nätbutiker och e-böcker.

Mikroföretag (mycket små företag) som erbjuder tjänster är undantagna. En person driver {{productName}} i dag, så reglerna för tjänster gäller inte oss än. Vi har ändå WCAG 2.2 AA som mål. Många av våra läsare och skribenter är unga, och alla ska kunna vara med.

Redogörelsen skrevs den 31 oktober 2026 och sågs senast över den 22 december 2026.

## 2. Vad vi har testat

**I korthet**

- Ingen utomstående har granskat oss än. Automatiska tillgänglighetstester körs vid varje ändring.

**Hela texten**

Vi har inte haft någon oberoende tillgänglighetsgranskning än. Det är en fullständig kontroll som görs av någon utanför vårt team. Vi publicerar resultatet här när vi har det.

Automatiska tillgänglighetstester (axe) kontrollerar varje ändring innan den publiceras. De kontrollerar de viktigaste sidorna i mobil-, surfplatte- och datorbredd, i ljust läge och nattläge, på rumänska och engelska.

## 3. Kända brister

**I korthet**

- Vi har ingen fullständig lista än. Om något är svårt att använda, berätta det för oss så tar vi upp det här.

**Hela texten**

Vi har ingen fullständig lista än. Om du stöter på ett hinder, berätta det för oss. Vi tar upp det här med ett datum då vi planerar att ha löst det.

Delar som vi inte helt styr över. Vissa delar av {{productName}} kommer från andra företag, till exempel inloggning med Google, Microsoft eller Discord. Vi väljer tjänster som tar tillgänglighet på allvar. Vi för vidare alla problem du berättar om.

Didits sida för ålderskontroll, som bara används där ålderskontrollen gäller, kommer också från ett annat företag.

## 4. Berätta om ett hinder

**I korthet**

- Mejla {{contactEmail}} eller använd kontaktformuläret i Inställningar.
- Vi svarar inom 10 arbetsdagar.

**Hela texten**

Om något på {{productName}} är svårt eller omöjligt för dig att använda, berätta det för oss.

Så når du oss:

- mejla {{contactEmail}};
- eller använd Kontakta oss i Inställningar, Hjälp eller sidfoten.

Berätta vilken sida det gäller eller vad du försökte göra, och vad som hände. Om du vill kan du också berätta vilken enhet och vilka hjälpmedel du använder. En människa läser varje meddelande. Vi svarar inom 10 arbetsdagar och berättar vad vi ska göra och när. Om vi inte kan lösa det snabbt hjälper vi dig att få innehållet eller göra det du behöver på ett annat sätt.

Om du inte är nöjd med vårt svar kan du klaga hos myndigheten där du bor. I Sverige är det PTS (heter Digitaliseringsmyndigheten från och med den 1 januari 2027), som kontrollerar tillgängligheten i digitala tjänster. I Rumänien är det konsumentmyndigheten ANPC. I andra länder kan du fråga din konsumentmyndighet.

## 5. Ingen spårning

**I korthet**

- Vi använder inga spårningscookies och inga spårningsskript från andra.
- Varje nytt skript och allt nytt som lagras kontrolleras innan det publiceras.

**Hela texten**

Vi använder inga spårningscookies och inga spårningsskript från andra. Det är bra för tillgängligheten också. Färre skript ger snabbare sidor och färre popup-rutor i vägen för skärmläsare och tangentbord.

Det finns ingen cookieruta, eftersom vi bara lagrar det som {{productName}} behöver för att fungera, till exempel för att hålla dig inloggad.

Varje nytt skript, varje cookie och allt nytt som lagras kontrolleras automatiskt innan det publiceras. Det som inte finns på vår godkända lista publiceras inte. Mer finns i vår integritetspolicy, under ”Cookies och lagring”.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
