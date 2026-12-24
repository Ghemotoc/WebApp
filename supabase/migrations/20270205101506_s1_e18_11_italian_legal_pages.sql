/*
 * Migration: the five legal pages in Italian: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-11).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until Italian opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages it, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/676-italian-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'it', $legal_text$Condizioni d’uso$legal_text$,
  $legal_text$## In breve

- Questo è l’accordo tra te e {{operatorName}}, il fondatore che gestisce {{productName}}.
- Quando ti iscrivi, indica la tua vera data di nascita. Se risulta falsa, chiudiamo l’account.
- Quello che scrivi resta tuo. Ci dai un permesso limitato e gratuito di mostrarlo, che finisce quando lo elimini. Non lo usiamo mai per addestrare l’IA.
- Classifica le tue storie con onestà e rispetta le Regole della community.
- Una persona legge ogni segnalazione. Possiamo nascondere o limitare dei contenuti o rimuovere una parte illecita, ma non cambiamo mai le tue parole, e ti diciamo sempre perché.
- Puoi contestare qualsiasi decisione, e conservi tutti i diritti che la legge ti dà come consumatore.

## In che cosa crediamo

Quello che si scrive è di chi lo scrive. Su {{productName}} chiunque può scrivere, essere letto e parlare di storie. Nessuno deve rinunciare alla propria opera, farsi tracciare o sentirsi in pericolo per farlo. Queste condizioni dicono che cosa facciamo, che cosa non facciamo mai e che cosa ti chiediamo.

## 1. Questo accordo

**In breve**

- Queste condizioni, l’Informativa sulla privacy e le Regole della community sono un unico accordo.
- Le accetti quando crei un account. Chi visita il sito e legge soltanto accetta le parti sull’uso del sito.

**Testo completo**

Queste condizioni sono l’accordo tra te e {{operatorName}} (“noi”), che gestisce {{productName}} come privato. Se in seguito una società subentra nella gestione di {{productName}}, te lo diremo prima che lo faccia. L’accordo passa allora alla società alle stesse condizioni. I nostri contatti sono nella pagina dei contatti.

L’Informativa sulla privacy e le Regole della community fanno parte di questo accordo. Alcune funzioni hanno regole proprie, per esempio un concorso o uno spazio classe. Ti mostriamo quelle regole prima che tu usi la funzione. Si aggiungono a queste condizioni. Non ti tolgono mai un diritto che queste condizioni ti danno.

Se leggi {{productName}} senza un account, anche a te si applicano le sezioni 6, 7, 8 e 16.

## 2. Chi può iscriversi

**In breve**

- L’età minima per iscriversi dipende dal paese in cui vivi. La trovi nell’elenco “Età per paese”, sotto queste condizioni.
- Ti chiediamo la data di nascita completa. Deve essere vera. Nessun altro su {{productName}} la vede.
- Nel Regno Unito, in Australia e in Brasile, quando ti iscrivi anche Didit verifica la tua età. Noi conserviamo solo il risultato.
- Se la tua data di nascita risulta falsa, chiudiamo l’account.
- Se non hai ancora l’età per dare il consenso nel tuo paese (16 anni in Romania), anche un genitore o tutore deve dire di sì.

**Testo completo**

Età. L’età minima per iscriversi dipende dal paese in cui vivi. “Età per paese”, sotto queste condizioni, elenca ogni regola che applichiamo. Se non hai l’età per iscriverti, non puoi farlo, e non conserviamo niente di quello che hai scritto. Puoi riprovare quando avrai l’età giusta.

Il tuo paese. Non ti chiediamo in quale paese vivi. Lo ricaviamo dalla tua connessione quando crei l’account. Poi applichiamo al tuo account le regole di quel paese. Se cambi paese, o se abbiamo sbagliato paese, diccelo tramite Contattaci.

Quando crei l’account non nascondere dove ti trovi, per esempio con una VPN. Se lo fai, potremmo applicare le regole del paese sbagliato. La responsabilità è tua, non nostra. Devi comunque rispettare le regole sull’età del paese in cui vivi. Possiamo chiudere il tuo account se scopriamo che hai nascosto dove ti trovavi, con una VPN o in un altro modo.

Fuori dal Regno Unito, dall’Australia e dal Brasile, conosciamo la tua età dalla data di nascita. Le protezioni per chi ha meno di 18 anni, in queste condizioni e nelle Regole della community, si applicano in base alla data che indichi.

La tua data di nascita. Quando ti iscrivi, ti chiediamo la data di nascita completa. La usiamo per applicare le regole sull’età nel giorno giusto. Queste regole decidono:

- quali storie puoi vedere;
- quando si applicano le protezioni per chi ha meno di 18 anni;
- se un genitore o tutore deve dare il consenso, dove il tuo paese lo richiede.

Nessun altro su {{productName}} può vedere la tua data di nascita, la tua età o il risultato di una verifica. Non puoi cambiare da te la data di nascita. Se hai sbagliato, scrivici. La correggiamo quando abbiamo la certezza che la nuova data è giusta.

La tua data di nascita deve essere vera. Una data di nascita falsa viola queste condizioni. A volte abbiamo buoni motivi per pensare che una data sia falsa, per esempio per via di:

- una segnalazione;
- qualcosa che hai pubblicato;
- qualcosa che ci hai detto.

In questi casi possiamo chiederti una prova dell’età, e una persona del nostro team la controlla. Mentre la controlliamo, puoi solo leggere. Chiudiamo l’account se la data era falsa, o se non invii la prova dell’età entro 14 giorni. Si applicano allora le regole sulla chiusura della sezione 15. Se invii la prova più tardi e dimostra che la data era vera, riapriamo l’account.

Sei un genitore o tutore? Se pensi che tuo figlio o tua figlia si sia iscritto con una data di nascita falsa, scrivici e interverremo.

La verifica dell’età nel Regno Unito, in Australia e in Brasile. La legge di questi paesi chiede alle piattaforme di verificare davvero l’età. Quindi, se ti iscrivi da uno di questi paesi, Didit verifica la tua età durante l’iscrizione. Ti fai un selfie veloce sulla pagina di Didit. Didit stima la tua età da quello.

Conserviamo solo il risultato (per esempio “18 anni o più”), come è stata fatta la verifica e quando. Non riceviamo mai la foto. Finché una verifica non è superata, puoi solo leggere.

A volte la stima non corrisponde alla data di nascita che hai indicato. Non chiudiamo mai un account solo per la stima. Apriamo una richiesta di assistenza e ti chiediamo una prova dell’età. Invia il documento intero, non una copia coperta o ritagliata. Una persona del nostro team lo controlla. L’Informativa sulla privacy lo spiega sotto “Prova dell’età”.

Eliminiamo l’account se nessuna verifica viene superata entro 14 giorni e non hai inviato una prova dell’età. Se hai scritto qualcosa su {{productName}}, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Possiamo aggiungere la verifica in altri paesi quando la loro legge lo richiede. Prima lo diremo ai membri che vivono lì.

I 14 giorni per la verifica dell’età partono da quando ti iscrivi. Ripartono se ti trasferisci in un paese dove la legge richiede la verifica, o quando ti chiediamo una prova dell’età. Se la prova la invia un genitore o tutore, aspettiamo la scadenza del suo link.

Se non hai ancora l’età per dare il consenso nel tuo paese. In ogni paese c’è un’età sotto la quale anche un genitore o tutore deve dire di sì. È di 16 anni in Romania, 13 nel Regno Unito e 14 in Québec. È di 16 anni in ogni paese che la nostra tabella non elenca.

Ci dai l’indirizzo email del tuo genitore o tutore e noi gli mandiamo un link. Finché non dà il consenso, puoi solo leggere. Se dice di no, o non risponde entro 14 giorni, eliminiamo l’account e i suoi dati, e te lo diciamo. Se non risponde e hai scritto qualcosa su {{productName}}, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Il tuo genitore o tutore accetta queste condizioni insieme a te.

Membri iscritti prima del 12 dicembre 2026. Al prossimo accesso ti chiediamo la data di nascita completa. Ti chiediamo anche di confermare l’indirizzo email, se non l’hai ancora fatto. Finché non hai fatto tutte e due le cose, puoi leggere ma non pubblicare, commentare o mandare messaggi.

Accedere con Google, Microsoft o Discord. Questi servizi non ci dicono quanti anni hai, quindi la data di nascita e, dove prevista, la verifica dell’età valgono lo stesso.

Docenti. Gli adulti possono chiedere un badge Docente confermando un indirizzo email della scuola o inviando una prova che insegnano. Il nostro team la controlla e poi la elimina. Il badge permette di creare spazi classe. Non è un controllo dei precedenti.

## 3. Il tuo account

**In breve**

- Una persona, un account. Tieni la password per te.
- Diccelo subito se qualcun altro entra nel tuo account.
- Gli account del team sono separati e non si possono usare come account di membri.

**Testo completo**

Il tuo account è solo per te. Non condividerlo, non venderlo e non farlo usare a nessun altro. Usa un indirizzo email a cui puoi accedere, perché ci serve per tenere al sicuro il tuo account. Se perdi quell’indirizzo, potremmo non riuscire a restituirti l’account.

Tieni al sicuro la password e usane una diversa da quelle dei tuoi altri account. Se pensi che qualcun altro sia entrato, cambia la password, disconnetti tutti i dispositivi dalle Impostazioni e diccelo. Non ti riterremo responsabile di quello che qualcuno ha fatto dopo che ci hai detto che era entrato.

Scegli un nome utente e puoi aggiungere uno pseudonimo. Tutti e due devono rispettare le Regole della community e non devono farti passare per qualcun altro, nemmeno per il nostro team. I nomi utente che finiscono in _{{productName}} appartengono al nostro team. Puoi cambiare lo pseudonimo una volta ogni 30 giorni.

Puoi avere un solo account. Se abbiamo chiuso un tuo account per violazione delle regole, non puoi aprirne un altro finché dura l’espulsione, a meno che non siamo d’accordo per iscritto. La sezione 15 dice quanto dura un’espulsione.

## 4. Quello che scrivi resta tuo

**In breve**

- Conservi ogni diritto su quello che scrivi.
- Ci dai un permesso limitato e gratuito di conservarlo e di mostrarlo ai lettori ammessi dalle tue impostazioni. Finisce quando elimini l’opera.
- Non vendiamo e non adattiamo mai la tua opera. Non la usiamo mai per addestrare l’IA, e non permettiamo mai a nessun altro di farlo.

**Testo completo**

Quello che scrivi è tuo. Conservi il diritto d’autore sulle tue storie, poesie, opere teatrali, saggi, commenti, post e immagini. Conservi anche i tuoi diritti come autore. Scegli il nome che accompagna la tua opera, e la tua opera resta integra.

Il permesso che ci dai. Quando salvi o pubblichi qualcosa su {{productName}}, ci dai una licenza a queste condizioni:

- Che cosa comprende. Possiamo conservare la tua opera e mostrarla ai lettori ammessi dalle tue impostazioni. Possiamo mostrarla sul sito di {{productName}} e, quando esisteranno, nelle app di {{productName}}. Possiamo copiarla solo quanto serve per far funzionare {{productName}}. Cioè nel nostro database, nei nostri backup e in cache di breve durata (copie temporanee che fanno caricare le pagine più in fretta).
- Le versioni tecniche necessarie. Possiamo ridimensionare le immagini e adeguare il testo a schermi diversi. Possiamo mostrare la scheda della tua storia (copertina, titolo, trama e pseudonimo) sugli scaffali, negli elenchi e nelle anteprime dei link. Possiamo far vedere ai motori di ricerca quello che le tue impostazioni e la tua età permettono. Possiamo mettere la tua opera nei file di esportazione che chiedi.
- Che cosa non comprende mai. Non possiamo vendere la tua opera, stamparla o farne un ebook. Non possiamo tradurla, adattarla o modificarla. C’è un’eccezione. Se la tua opera viene segnalata e i nostri moderatori non sanno leggere la lingua, una macchina può tradurla per loro, solo perché possano decidere sulla segnalazione. Non possiamo usarla nella pubblicità fuori da {{productName}}. Non possiamo darla a nessuno perché la usi per i propri scopi. Non possiamo usarla, né permettere ad altri di usarla, per addestrare o migliorare l’IA. Se un giorno vorremo fare una di queste cose, te lo chiederemo prima, a parte e per iscritto.
- Non esclusiva, mondiale e gratuita. Non esclusiva vuol dire che puoi pubblicare la tua opera da qualsiasi altra parte. Mondiale vuol dire che i lettori possono vederla ovunque {{productName}} sia aperto. Gratuita vuol dire che nessuno dei due paga l’altro per la licenza.
- Le società che ci aiutano. Alcune società ospitano e fanno funzionare {{productName}} per noi, e l’Informativa sulla privacy le elenca. Possono trattare la tua opera solo per fare quel lavoro per noi.
- Quanto dura. Finisce quando elimini l’opera, o quando l’opera viene eliminata con il tuo account. Delle copie possono restare nelle cache fino a 7 giorni e nei backup fino a 30 giorni. Conserviamo una copia più a lungo solo in due casi. O lo richiede la legge, o ci serve per una segnalazione aperta, una causa o l’ordine di un’autorità. In quel caso la conserviamo solo finché dura.
- Chi la detiene: il gestore indicato nella pagina dei contatti. Se in seguito una società subentra nella gestione di {{productName}}, la licenza passa a lei alle stesse condizioni.

IA e raccolta automatica. Riserviamo i diritti sui testi dei membri contro l’estrazione di testo e di dati. L’estrazione di testo e di dati è l’uso di software per analizzare grandi quantità di testo. Lo dichiariamo nella forma leggibile da dispositivo automatico che il diritto dell’UE riconosce, così che anche il software possa leggerlo.

Il testo delle storie dei membri (i loro capitoli) è chiuso a ogni crawler dell’IA che conosciamo. Non viene mai usato per addestrare l’IA. Ogni società che tratta la tua opera per noi è vincolata per contratto a non usarla per addestrare l’IA.

I motori di ricerca e gli strumenti di IA possono aprire la pagina di presentazione di una storia e i profili dei membri adulti, così le persone possono trovarli. La pagina di presentazione mostra il titolo, lo pseudonimo di chi l’ha scritta, la trama e i tag. I motori di ricerca e gli strumenti di ricerca con IA possono anche leggere il testo della maggior parte dei classici di pubblico dominio.

Post nei forum. Quando elimini l’account, i tuoi post nei forum restano perché le conversazioni si capiscano ancora, con il nome “Account eliminato”. La licenza per quei post dura finché restano pubblicati. Elimina un post prima di andartene se vuoi che sparisca, o chiedici di togliere da lì i tuoi dati personali.

La tua copia. Puoi scaricare le tue storie come file Word dalle Impostazioni in qualsiasi momento. Tieni una tua copia di tutto quello a cui tieni.

Protezione dalla copia. Disattiviamo il clic destro e la copia sul testo dei capitoli. Così copiare è più difficile, ma non impossibile: gli screenshot funzionano comunque.

## 5. Che cosa pubblichi

**In breve**

- Pubblica solo quello che hai scritto tu o che puoi condividere.
- Classifica ogni storia con onestà: Per tutti, Giovani adulti o Adulti.
- Segnala con un’etichetta fan fiction, parodia e aiuto dell’IA.
- Una classificazione non rende mai ammessi i contenuti vietati.

**Testo completo**

La responsabilità di tutto quello che pubblichi, commenti, carichi o invii è tua.

La tua opera. Pubblica solo opere scritte da te, o che hai il diritto di condividere. Le opere di pubblico dominio vanno bene, se lo dici. Vanno bene le citazioni brevi per recensione, critica, commento o parodia, se indichi l’autore e la fonte. Copiare il testo di qualcun altro e farlo passare per tuo è plagio, e lo rimuoviamo.

Fan fiction. Puoi pubblicare fan fiction, parodie e altre opere basate sul mondo di qualcun altro se rispetti queste regole:

- il testo è scritto da te;
- non è in vendita;
- non copia lunghi passaggi dell’originale;
- la segnali con un’etichetta quando pubblichi.

Se un titolare dei diritti ci dice che un’opera di fan viola i suoi diritti, seguiamo la sezione 7.

Persone reali. Puoi scrivere storie inventate su personaggi pubblici reali se indichi chiaramente che sono inventate. Non puoi:

- scrivere contenuti sessuali su nessuna persona reale;
- mettere in una storia informazioni private di persone reali;
- usare una storia inventata per molestare, minacciare o deridere una persona privata.

Classificazioni. Classifica ogni storia Per tutti, Giovani adulti o Adulti, in base alla sua parte più forte. La “i” accanto a ogni classificazione dice per chi è, e lo dicono anche le Regole della community. I lettori sotto l’età di una classificazione non possono trovare o aprire la storia, e chi scrive non può pubblicare con una classificazione superiore alla propria età. Quindi solo i membri dai 18 anni in su possono leggere o pubblicare storie Adulti. Se pensiamo che una classificazione sia troppo bassa, la alziamo e ti diciamo perché. Non abbassiamo mai una classificazione che hai scelto tu. Una classificazione non permette mai qualcosa che le Regole della community vietano.

Scrivere con l’IA. Quando pubblichi, scegli “Senza IA”, “IA per trovare idee o fare la scaletta” o “Scritta in parte con l’IA”. A volte più lettori segnalano che una storia è stata scritta dall’IA e che chi l’ha pubblicata non l’ha detto. Se i nostri moderatori lo confermano, la storia riceve l’etichetta “Scritta con l’IA, non dichiarato” e tu ricevi un avvertimento. Non decidiamo mai in base ai punteggi dei rilevatori di IA, perché spesso sbagliano.

Immagini. Puoi caricare qualsiasi immagine che non mostri nessuna persona reale e che non contenga mai nudità o contenuti sessuali. Vale anche per le storie Adulti. Possiamo controllare le immagini quando vengono caricate, e una persona guarda ogni immagine segnalata. Se un’immagine mostra in modo sessuale qualcuno con meno di 18 anni, la rimuoviamo subito e chiudiamo l’account. La segnaliamo anche alle autorità dove la legge lo richiede.

## 6. Che cosa nessuno può fare su {{productName}}

**In breve**

- Non violare la legge, le Regole della community o i diritti degli altri.
- Niente bot, raccolta automatica, account falsi, letture false o modi per aggirare i nostri limiti.
- Niente segnalazioni false.

**Testo completo**

Con o senza un account, non puoi:

- pubblicare o inviare qualcosa di illegale, o qualcosa che le Regole della community vietano;
- farti passare per qualcun altro, nemmeno per il nostro team;
- inviare spam o catene di messaggi, seguire account in massa o fare pubblicità fuori dagli spazi che lo permettono;
- gonfiare letture, mi piace, follower o livelli con bot, altri account o scambi;
- copiare, raccogliere, scansionare o scaricare contenuti da {{productName}} con mezzi automatici (i motori di ricerca possono scansionare quello che le nostre impostazioni permettono);
- usare contenuti di {{productName}} per creare un insieme di dati o addestrare l’IA;
- aggirare le nostre regole sull’età, le funzioni di sicurezza, i blocchi, i limiti di frequenza o una sospensione;
- aprire un nuovo account mentre dura una tua espulsione;
- danneggiare, sovraccaricare, sondare o attaccare {{productName}};
- cercare di raggiungere dati che non hai il permesso di vedere;
- fare segnalazioni che sai essere false, o segnalare più volte la stessa cosa per molestare qualcuno.

Se fai segnalazioni false o ripetute, possiamo smettere per un po’ di occuparci delle tue segnalazioni. Ti diciamo perché. Se trovi un problema di sicurezza, diccelo all’indirizzo di contatto.

## 7. Segnalazioni di diritto d’autore e plagio

**In breve**

- Se qualcuno ha pubblicato una tua opera senza permesso, diccelo con il modulo di segnalazione.
- Chi l’ha pubblicata può rispondere. Decidiamo in base ai fatti e lo diciamo a tutti e due.
- Tre violazioni confermate del diritto d’autore chiudono un account.

**Testo completo**

Se pensi che qualcosa su {{productName}} violi il tuo diritto d’autore o un altro diritto, usa il modulo di segnalazione. Scegli “Copiato da un’opera pubblicata” se il testo viene da un libro o da un articolo. Scegli “Diritto d’autore” per qualsiasi altra copia della tua opera, e “Altro” per qualsiasi altro diritto. Dicci:

- chi sei;
- quale opera è tua;
- dove si trova la copia su {{productName}};
- perché pensi che violi i tuoi diritti.

Possiamo chiederti una prova.

Diciamo a chi ha pubblicato il testo che cosa è stato segnalato, e può rispondere. Se la segnalazione è chiara e fondata, rimuoviamo o nascondiamo la copia. A chi l’ha pubblicata inviamo una motivazione, cioè un messaggio che dice che cosa abbiamo fatto e perché (sezione 8). Se dimostra che la segnalazione era sbagliata, rimettiamo l’opera al suo posto e lo diciamo a tutti e due.

Ogni violazione confermata del diritto d’autore è un’ammonizione. Un’ammonizione dura 12 mesi. Un account con tre ammonizioni attive viene chiuso. Un solo caso grave, come caricare un intero libro pubblicato, può chiudere subito un account. Un’ammonizione viene tolta se una contestazione o un reclamo viene accolto.

## 8. Come funziona la moderazione

**In breve**

- Una persona legge ogni segnalazione. Le più gravi vengono prima.
- Qualsiasi violazione può chiudere subito un account. Violare la legge o le regole di sicurezza lo fa sempre.
- Per le Regole della community di solito prima avvertiamo. Dopo tre ammonizioni, la violazione successiva chiude l’account.
- Non modifichiamo mai le tue parole, e sai sempre perché decidiamo qualcosa.

**Testo completo**

A moderare {{productName}} è il nostro team, in rumeno e in inglese. Non usiamo società di moderazione esterne. Non analizziamo i tuoi testi in modo automatico. Interveniamo in base alle segnalazioni. Se i nostri moderatori non sanno leggere la lingua di una segnalazione, una macchina può tradurla per loro. Decide sempre una persona. Chiunque può segnalare una storia, un capitolo, un commento, un profilo, uno spazio, una discussione, un post, un’immagine o un messaggio, con o senza un account. Ci occupiamo per prima cosa di tutto quello che può mettere in pericolo un minore.

Che cosa possiamo fare. Se qualcosa viola la legge, queste condizioni o le Regole della community, possiamo:

- nascondere una storia, un capitolo o un post, o limitare chi può vederlo;
- cambiare le sue impostazioni: dove si può leggere, se i commenti sono attivi, la sua classificazione (solo alzarla) e le sue etichette;
- correggere i suoi dettagli: categoria, tag o lingua;
- rimuovere una parte illecita, o i dati personali di qualcuno. Togliamo esattamente quel passaggio e lasciamo un segno visibile: “[Rimosso dal team di moderazione]”;
- nascondere una copertina (al suo posto compare una copertina automatica) o nascondere un titolo nelle pagine pubbliche finché non lo cambi;
- aggiungere una nota a una storia che abbiamo confermato essere copiata, o rimuoverla;
- darti un avvertimento, limitare per un po’ quello che puoi fare, sospendere il tuo account o chiuderlo.

Come scegliamo. Violare queste condizioni o le Regole della community può portare alla chiusura immediata del tuo account, senza un avvertimento prima. Quello che facciamo di solito dipende dal tipo di regola che hai violato.

Chiusura immediata. Alcune regole tengono {{productName}} legale e sicuro. Se violi la legge o una di quelle regole, chiudiamo subito l’account, senza avvertimento. Si tratta di:

- danni a un minore, o adescamento;
- contenuti terroristici;
- minacce reali di violenza;
- condividere immagini intime di qualcuno;
- indicare una data di nascita falsa;
- nascondere dove ti trovi quando ti iscrivi, per esempio con una VPN;
- aggirare una verifica dell’età, il consenso di un genitore o tutore o un’espulsione;
- usare l’account o l’identità di qualcun altro;
- comprare o vendere account.

Se prima dobbiamo controllare qualcosa, per esempio una traduzione, sospendiamo l’account finché non l’abbiamo controllata.

Possiamo anche informare la polizia.

Prima gli avvertimenti. Le Regole della community riguardano come ci trattiamo tra noi, classificazioni ed etichette, spam e correttezza. Se ne violi una, per prima cosa cerchiamo di capire che cosa è successo. Di solito procediamo per gradi. Ogni passo è un’ammonizione, e un’ammonizione resta sull’account per 12 mesi:

1. Prima ammonizione: un avvertimento, e spieghiamo che cosa cambiare.
1. Seconda ammonizione: un avvertimento e un limite per 7 giorni, per esempio niente commenti o messaggi.
1. Terza ammonizione: un avvertimento e una sospensione per 30 giorni.
1. Dopo tre ammonizioni, la violazione successiva chiude l’account.

Una violazione grave può saltare dei passaggi.

Che cosa non facciamo mai. Il nostro team non modifica mai le tue parole, nemmeno se lo chiedi. Non scriviamo mai un nuovo titolo al posto tuo.

Ti informiamo sempre. Registriamo ogni passo. Possiamo annullare ogni passo tranne uno: quando eliminiamo un’immagine che mostra abusi su un minore, è persa per sempre. Se rimuoviamo o limitiamo qualcosa, o limitiamo il tuo account, ricevi una motivazione. Ti dice:

- che cosa abbiamo fatto;
- i fatti;
- se è stato usato uno strumento automatico;
- la regola o la legge su cui ci siamo basati;
- come contestare la decisione.

Possiamo ritardare la comunicazione solo dove la legge lo richiede, per esempio durante un’indagine della polizia.

I messaggi privati non sono crittografati end-to-end, il che vuol dire che tecnicamente possiamo leggerli. Ci serve per controllare i messaggi segnalati. Il nostro team legge un messaggio privato solo quando fa parte di una segnalazione o quando la legge lo richiede.

Spazi. I responsabili degli spazi e i moderatori che scelgono si occupano del proprio spazio, e i docenti moderano i loro spazi classe. I nostri moderatori possono intervenire in qualsiasi spazio, e la loro decisione prevale.

Autorità. Eseguiamo entro un’ora un ordine di rimozione di contenuti terroristici. Se veniamo a sapere che la vita o la sicurezza di qualcuno è in pericolo, possiamo informare la polizia o i servizi di emergenza.

## 9. Contestare una decisione

**In breve**

- Puoi chiederci di riesaminare una decisione entro sei mesi.
- Se non sei ancora d’accordo, puoi rivolgerti a un organismo extragiudiziale certificato o a un tribunale.

**Testo completo**

Puoi presentare un reclamo interno contro qualsiasi decisione sui tuoi contenuti o sul tuo account. Anche chi ha segnalato qualcosa può contestare la nostra decisione sulla sua segnalazione. Hai sei mesi. Usa il link nel nostro messaggio, o le Impostazioni. Dove possibile, se ne occupa un moderatore che non ha preso la prima decisione. Ti diciamo il risultato e perché. Se abbiamo sbagliato, annulliamo il provvedimento.

Se ti trovi nell’UE, puoi anche portare la controversia davanti a un organismo di risoluzione extragiudiziale delle controversie certificato ai sensi del regolamento sui servizi digitali. Partecipiamo in buona fede. Puoi rivolgerti a un tribunale in qualsiasi momento.

## 10. Come ordiniamo e consigliamo

**In breve**

- Gli scaffali usano letture, mi piace, commenti, condivisioni e capitoli finiti di tutti.
- Uno scaffale, “Perché hai letto”, usa le storie che hai finito. Puoi disattivarlo.
- Gli sponsor non possono mai far salire una storia in un elenco.

**Testo completo**

La pagina Leggi mescola scaffali come Popolari, Novità, Concluse e Nuove voci, così i lettori trovano autori nuovi oltre a quelli popolari. Il posto di una storia in Popolari dipende da letture, mi piace, commenti, condivisioni e da quanti lettori ne finiscono i capitoli. L’attività recente conta di più. Non usiamo mai i voti contrari privati. In evidenza questa settimana lo sceglie il nostro team.

Solo uno scaffale si basa su quello che leggi. “Perché hai letto” suggerisce storie in base a quelle che hai finito. All’inizio è attivo per gli adulti e disattivato per chi ha meno di 18 anni. Puoi disattivarlo o attivarlo in Impostazioni › Privacy. “Storie simili a questa” usa solo i totali di quello che molti lettori hanno finito, senza nomi. Le categorie e i tag che scegli decidono quali scaffali vedi per primi, e puoi cambiarli nelle Impostazioni. Vedi solo storie classificate per la tua età. La pagina “Come funziona l’ordine” elenca ogni segnale in parole semplici.

## 11. Pubblicità e sponsor

**In breve**

- Oggi su {{productName}} non c’è pubblicità.
- Se la aggiungeremo, la segnaleremo come tale e non la personalizzeremo mai. Non comparirà mai dentro una storia. Prima aggiorneremo queste condizioni.

**Testo completo**

Oggi su {{productName}} non ci sono pubblicità né elementi sponsorizzati. Se aggiungiamo la pubblicità:

- la segnaliamo con la parola “Pubblicità”;
- la scegliamo solo in base alla pagina sullo schermo, mai in base a qualcosa che ti riguarda;
- non la mostriamo mai dentro il testo di una storia o negli spazi classe;
- non la mostriamo mai nelle pagine di iscrizione, sicurezza, informazioni legali e aiuto;
- aggiorniamo queste condizioni e te lo diciamo prima che inizi.

Gli sponsor non avranno mai voce in capitolo su quello che pubblichiamo, ordiniamo o rimuoviamo.

## 12. Piani e Pro gratis

**In breve**

- {{productName}} è gratis. Pro è gratis per un certo periodo per i primi membri.
- Pro gratis non diventa mai da solo un piano a pagamento.
- Non accettiamo ancora pagamenti.

**Testo completo**

Per quanto tempo hai Pro gratis dipende da come ti sei iscritto:

- se ti sei iscritto con un link di invito, 24 mesi dal giorno dell’iscrizione;
- se ti iscrivi entro il 31 gennaio 2027 (ora della Romania), 12 mesi;
- se valgono tutti e due i casi, il periodo più lungo.

Pro gratis non costa niente e non ti chiediamo mai la carta. Non diventa mai da solo un piano a pagamento. Quando finisce, il tuo account torna al piano gratuito, a meno che tu non scelga un piano a pagamento. Su {{productName}} mostriamo che cosa comprende Pro. Ti avvisiamo almeno 30 giorni prima che finisca il tuo Pro gratis.

Oggi non accettiamo pagamenti. Finché non lo faremo, ogni membro ha gratis tutte le funzioni di Premium. Premium vuol dire quello che {{productName}} descrive come Premium in quel momento. Prima di accettare pagamenti, aggiungeremo le condizioni per i piani a pagamento e te lo diremo in anticipo. Comprenderanno il tuo diritto di recesso entro 14 giorni, dove la legge lo prevede.

## 13. Altri servizi e link

I link nelle storie e nei post portano a siti che non controlliamo.

## 14. Quando queste condizioni cambiano

**In breve**

- Diamo almeno 30 giorni di preavviso per una modifica importante, e tu la accetti prima di pubblicare di nuovo.
- Una modifica non si applica mai al passato.

**Testo completo**

Cambiamo queste condizioni solo per un buon motivo:

- una modifica della legge, o l’ordine di un’autorità;
- una funzione nuova o tolta;
- un cambiamento nel modo in cui gestiamo {{productName}}, per esempio se subentra una società;
- un abuso o un rischio per la sicurezza che dobbiamo affrontare;
- rendere le condizioni più chiare.

Per una modifica importante, ti diciamo su {{productName}} e per email che cosa è cambiato e perché. Ti diamo almeno 30 giorni di preavviso, a meno che la legge o un rischio per la sicurezza non richieda di farlo prima. Puoi continuare a leggere, ma accetti la nuova versione prima di pubblicare di nuovo. Se non vuoi accettarla, puoi scaricare i tuoi dati ed eliminare l’account.

Una modifica non si applica mai a quello che è successo prima. La correzione di un refuso o una formulazione più chiara che non cambia il significato vale da quando la pubblichiamo.

Puoi leggere queste condizioni in ogni lingua che {{productName}} offre. Tutte le versioni hanno lo stesso valore. Se mai differissero, si applica quella più favorevole a te. Se una versione breve e il testo completo sembrano in contrasto, si applica il testo completo e noi correggiamo la versione breve.

## 15. Uscita, sospensione e chiusura

**In breve**

- Puoi eliminare l’account in qualsiasi momento, con 14 giorni per cambiare idea.
- Possiamo sospendere o chiudere un account che viola le regole (sezione 8), e ti diciamo perché.
- Gli account non usati si chiudono dopo 5 anni.

**Testo completo**

Uscita. Puoi eliminare l’account in qualsiasi momento dalle Impostazioni. Lo disattiviamo subito e lo eliminiamo definitivamente dopo 14 giorni. Prima di allora puoi cambiare idea. I backup che lo contengono ancora vengono sovrascritti entro i 30 giorni successivi. Insieme all’account eliminiamo le tue storie, i capitoli e i commenti. I tuoi post nei forum restano con il nome “Account eliminato”. Se vuoi i tuoi dati e le tue storie, scaricali prima.

Sospensione. Mentre il tuo account è sospeso puoi ancora accedere, leggere, presentare un reclamo e scaricare i tuoi dati. Non puoi pubblicare, commentare o mandare messaggi. Ti diciamo quanto dura.

Chiusura. Se chiudiamo il tuo account per violazione delle regole, resta chiuso. Non puoi aprirne un altro finché dura l’espulsione. Blocchiamo l’indirizzo email che hai usato. Possiamo chiudere qualsiasi nuovo account che riteniamo ragionevolmente tuo. Prima di chiudere un account te lo diciamo e ti diamo la possibilità di rispondere. Non lo facciamo quando il danno è grave o quando la legge ce lo impedisce.

Quanto dura un’espulsione. Un’espulsione dura 3 anni. I 3 anni partono dal giorno in cui chiudiamo l’account. Se presenti un reclamo, partono dal giorno in cui decidiamo il reclamo. Se abbiamo chiuso l’account a causa di un’immagine sessuale di un minore, non puoi mai più aprirne un altro. Se l’abbiamo chiuso solo perché non hai inviato una prova dell’età, l’espulsione dura 12 mesi. Se avevi meno di 18 anni quando ti abbiamo espulso, puoi chiederci di far finire prima l’espulsione. Decide una persona, e ti dice perché.

Una copia dei tuoi dati. Quando chiudiamo il tuo account, ti mandiamo per email un link a una copia dei tuoi dati, con dentro le tue storie. Non devi chiederla. Di quello che hai creato, lasciamo fuori solo ciò che è illegale condividere. Ti diciamo che cosa abbiamo lasciato fuori e perché. La copia non contiene nemmeno i dati su altre persone, le nostre note interne né alcuni dati di sicurezza e protezione. Mancano in ogni download dei dati. Se la legge o un caso di polizia ci fa aspettare, mandiamo la copia più tardi. Se non hai mai confermato il tuo indirizzo email, scrivici da quell’indirizzo e ti mandiamo il link. Il link funziona per un massimo di 7 giorni. Se non funziona più, chiedicene uno nuovo.

Che cosa eliminiamo. Eliminiamo le storie e tutto il resto dell’account chiuso 12 mesi dopo l’inizio dell’espulsione. Ti scriviamo per email 30 giorni prima. Le eliminiamo prima, 30 giorni dopo la chiusura dell’account, in due casi. O abbiamo buoni motivi per pensare che tu non abbia l’età per iscriverti nel tuo paese, o un genitore o tutore deve dare il consenso e non l’ha dato. Prima ti mandiamo la copia. Puoi chiederci di eliminarle prima. In quel caso ti mandiamo prima la copia e le eliminiamo entro un mese dalla tua richiesta. Finché è aperto un reclamo, un caso o l’ordine di un’autorità, aspettiamo con gli elementi che ne sono oggetto. Dopo che abbiamo eliminato qualcosa, non possiamo recuperarlo, nemmeno se il tuo reclamo viene accolto. L’Informativa sulla privacy dice che cosa conserviamo.

Account che nessuno usa. Se nessuno accede a un account per 5 anni, lo chiudiamo e lo eliminiamo. Prima mandiamo le email descritte nell’Informativa sulla privacy. Poi conserviamo le sue storie, i capitoli e lo Story Atlas (non le immagini) in un archivio privato per altri 5 anni. Nessuno legge l’archivio. Per riavere le storie, apri un nuovo account con lo stesso indirizzo email e dimostra che quello vecchio era tuo. Se elimini tu il tuo account, non archiviamo niente.

Se chiudiamo {{productName}}, te lo diciamo almeno 60 giorni prima, così puoi scaricare i tuoi dati e le tue storie.

Se un membro muore. Può scriverci un familiare o la persona che si occupa della sua eredità. Chiudiamo l’account e, dove la legge lo permette, diciamo come si possono conservare le storie.

Che cosa resta dopo la fine. Le sezioni 4 (per i post nei forum che restano pubblicati), 7, 9, 16 e 17 continuano ad applicarsi dopo la fine dell’accordo.

## 16. La nostra responsabilità

**In breve**

- Lavoriamo perché {{productName}} sia sicuro e funzioni, ma a volte può guastarsi.
- Siamo responsabili dei danni che causiamo, come dice la legge. I tuoi diritti di consumatore restano.
- Alcuni classici sono documenti storici che non approviamo. Li apri per tua scelta e rispondi di quello che ne fai.

**Testo completo**

Lavoriamo perché {{productName}} sia sicuro, riservato e funzionante e per rispettare queste condizioni. Non possiamo promettere che sia sempre disponibile o senza errori. Possiamo cambiare o togliere delle funzioni. Se ne togliamo una su cui conti, te lo diciamo con un buon anticipo.

La legge dà ai consumatori una garanzia legale per i servizi digitali, e tu la conservi. Se {{productName}} non funziona come descritto in queste condizioni, lo sistemiamo. Hai anche i rimedi previsti dalla legge.

Siamo responsabili dei danni prevedibili che causiamo violando queste condizioni o la legge. Niente in queste condizioni limita:

- la nostra responsabilità per morte o lesioni personali;
- la nostra responsabilità per danni causati con dolo o colpa grave;
- qualsiasi tuo diritto di consumatore che la legge non ci permette di limitare.

Non siamo responsabili di quello che pubblicano gli altri. Interveniamo però sulle segnalazioni, come spiegano queste condizioni.

Documenti storici nella biblioteca. Alcuni classici della biblioteca sono documenti storici che esprimono opinioni che rifiutiamo. Un esempio sono gli scritti politici estremisti di estrema destra o di estrema sinistra. Li ospitiamo solo perché le persone possano studiare e capire la storia. Ospitarli non vuol dire che siamo d’accordo o che li consigliamo.

- Classificazione Adulti: queste opere sono classificate Adulti.
- Conferma obbligatoria: devi confermare un avviso prima di leggerle.
- Limiti legali: sono nascoste nei paesi in cui la legge le vieta.
- La tua responsabilità: leggerle è una tua scelta, e rispondi di quello che fai con ciò che leggi. Nei limiti permessi dalla legge, non siamo responsabili delle opinioni, delle scelte o delle azioni di nessun lettore. Conserviamo ogni responsabilità che la legge non ci permette di limitare (vedi sopra).

## 17. Reclami, legge e tribunali

**In breve**

- Parlane prima con noi. Rispondiamo in rumeno o in inglese.
- Si applica la legge svedese, ma conservi la protezione dei consumatori del paese in cui vivi e puoi rivolgerti a un tribunale lì.

**Testo completo**

Se qualcosa va storto, prima diccelo tramite Contattaci o all’indirizzo di contatto. Per le decisioni su contenuti o account, usa la procedura di reclamo della sezione 9.

Se non ti soddisfa come abbiamo gestito un reclamo, puoi rivolgerti a:

- Allmänna reklamationsnämnden (ARN, l’organismo svedese per le controversie dei consumatori), o l’organismo per i consumatori del paese in cui vivi;
- Konsumentverket (l’autorità svedese per i consumatori), o l’autorità per i consumatori del paese in cui vivi, per esempio ANPC in Romania;
- PTS (che dal 1º gennaio 2027 si chiama Digitaliseringsmyndigheten), l’autorità svedese che vigila sulle piattaforme online, o il coordinatore dei servizi digitali del tuo paese dell’UE, per esempio ANCOM in Romania.

A queste condizioni si applica la legge svedese. Ovunque tu viva, nell’UE o altrove, conservi la protezione delle norme imperative sui consumatori del tuo paese. Puoi rivolgerti a un tribunale lì. Non chiediamo mai ai consumatori di rinunciare al diritto di andare in tribunale o di partecipare a un’azione collettiva.

Se un tribunale ritiene invalida una parte di queste condizioni, il resto continua ad applicarsi. Se non facciamo valere subito una condizione, possiamo comunque farla valere più tardi.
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
  legal_documents.id, '1.4', 'it', $legal_text$Informativa sulla privacy$legal_text$,
  $legal_text$## In breve

- Raccogliamo il meno possibile: email, nome utente, data di nascita e quello che scegli di pubblicare.
- Usiamo i tuoi dati per gestire il tuo account, proteggere le persone e rispettare la legge. Non li usiamo mai per scegliere la pubblicità e non ti tracciamo.
- Se non hai ancora l’età per dare il consenso nel tuo paese (16 anni in Romania), deve dire di sì anche un genitore o tutore.
- Ci aiutano poche società, per lo più nell’UE. Ognuna è indicata qui per nome.
- Puoi vedere, scaricare, correggere ed eliminare i tuoi dati. Puoi anche presentare un reclamo a IMY, l’autorità svedese per la protezione dei dati, o a quella del posto in cui vivi.

## 1. Chi si occupa dei tuoi dati

**In breve**

- {{operatorName}}, il fondatore che gestisce {{productName}}, è responsabile dei tuoi dati.
- Domande sui tuoi dati: {{privacyEmail}}.

**Testo completo**

{{productName}} è gestito dal suo fondatore, {{operatorName}}, come privato. Se in seguito una società subentra, te lo diremo prima che lo faccia. Il nostro indirizzo postale è nella pagina dei contatti. Siamo il “titolare del trattamento” dei tuoi dati personali. Vuol dire che decidiamo come e perché vengono usati, e che abbiamo la responsabilità di proteggerli.

Come contattarci per i tuoi dati: {{privacyEmail}}, o Contattaci nelle Impostazioni. Puoi scrivere in rumeno o in inglese.

Con le nostre dimensioni non siamo obbligati a nominare un responsabile della protezione dei dati. Le domande sui tuoi dati vanno a {{privacyEmail}}.

Spazi classe. In uno spazio classe, la scuola è responsabile delle informazioni che fornisce il docente, come materiali, voti e commenti. Gli studenti sono proprietari dei loro lavori, e noi siamo responsabili di tutto il resto su {{productName}}.

Questa informativa può cambiare. Se facciamo una modifica importante, te lo diciamo su {{productName}} prima che si applichi. Conserviamo ogni versione precedente con la sua data. Se vuoi leggerne una, chiedicela.

## 2. Che cosa raccogliamo

**In breve**

- Email, password, data di nascita, nome utente e pseudonimo, se ne aggiungi uno. Conserviamo la password in una forma che nessuno può leggere.
- Quello che scrivi, commenti e mandi nei messaggi, e le immagini che carichi.
- Nel Regno Unito, in Australia e in Brasile, il risultato della verifica dell’età con Didit: superata o no. Mai la foto.
- Il tuo paese, che ricaviamo dalla tua connessione quando crei l’account. Se ti sei iscritto entro il 12 dicembre 2026, forse lo hai scelto tu, con la tua provincia o il tuo stato. La sezione 3 dice per che cosa lo usiamo.
- Solo in Canada e negli Stati Uniti: la tua provincia o il tuo stato, se ha regole proprie sull’età. Lo ricaviamo dalla tua connessione quando crei l’account.

**Testo completo**

Raccogliamo il meno possibile. Ecco tutto.

Che cosa ci dai tu:

- Il tuo account: indirizzo email, password e data di nascita. Conserviamo la password in una forma illeggibile, che nessuno può leggere, nemmeno noi. Non ti chiediamo mai il nome anagrafico.
- Pro, se ce l’hai gratis: perché ce l’hai e la data in cui finisce. Il motivo è un link di invito o l’iscrizione entro il 31 gennaio 2027. Nessun altro su {{productName}} lo vede.
- Il tuo profilo: nome utente, e pseudonimo e bio se li aggiungi. L’avatar disegnato che crei lo conserviamo come elenco delle scelte che hai fatto. Non è mai una foto, e non viene caricato niente.
- Le tue impostazioni: la lingua dell’interfaccia e come vedi il sito (tema, chiaro o notte, temi stagionali attivi o no). Conserviamo anche le categorie e i tag che ti piacciono, e la tua provincia o regione se ne scegli una.
- Il mese del tuo compleanno, se lo aggiungi: solo il mese, mai il giorno o l’anno. Lo vedi solo tu, e lo usiamo solo per farti gli auguri nel mese del tuo compleanno. Puoi toglierlo dalle Impostazioni in qualsiasi momento.
- Quello che crei: storie, capitoli, bozze, commenti, post nei forum, messaggi privati, immagini e disegni. Anche le classificazioni e le etichette che dai alle tue storie.
- Quello che fai: mi piace, account che segui, la tua biblioteca e il punto in cui sei in una storia, e i voti contrari privati (li può vedere solo il nostro team). Le letture si contano come totali al giorno, non come elenco di chi ha letto che cosa. C’è un’eccezione. In una classe che usa i punti, annotiamo quali capitoli dei tuoi compagni hai aperto, perché puoi dare punti solo a un capitolo che hai aperto. Il docente e i compagni non possono vedere quella nota.
- I tuoi giorni di scrittura: quante parole aggiungi ai tuoi capitoli ogni giorno. Conserviamo solo il numero, mai le parole. Nessun altro membro può vederlo.
- Quando ci contatti: messaggi di assistenza, segnalazioni che fai, reclami e richieste sui dati.
- Badge Docente, se ne chiedi uno: il tuo indirizzo email della scuola o la prova che invii. Eliminiamo la prova dopo averla controllata.
- Prova dell’età, solo se te la chiediamo: un documento come un passaporto, una carta d’identità o un certificato di nascita. Una persona del nostro team lo usa per controllare la tua età e per nient’altro. Lo eliminiamo appena decidiamo, al più tardi entro 30 giorni. Se non hai documenti, può aiutarti un genitore o tutore. In quel caso abbiamo il suo indirizzo email, il suo documento d’identità e il tuo certificato di nascita.

Che cosa riceviamo da altri:

- Didit: il risultato della tua verifica dell’età, che è “13 anni o più”, “18 anni o più” o non superata. Riceviamo anche la data e come è stata fatta la verifica (stima da selfie o controllo di una persona). Didit non ci manda mai la foto. Il nostro server legge l’età stimata una volta, per confrontarla con la tua data di nascita, e non la conserva mai.
- Il tuo genitore o tutore, se non hai ancora l’età per dare il consenso nel tuo paese: il suo indirizzo email e la sua risposta. Conserviamo anche la data e la versione di questa informativa che ha visto.
- Google, Microsoft o Discord, se accedi con uno di loro: il tuo indirizzo email. Se lo permetti, riceviamo anche il tuo nome (da Discord, il tuo nome utente). Non ci dicono la tua età.
- Il tuo paese: quando ti iscrivi, lo leggiamo dalla tua connessione a internet e conserviamo solo il codice del paese. In Canada e negli Stati Uniti leggiamo anche la tua provincia o il tuo stato. Ne conserviamo il codice solo se quel posto ha regole proprie sull’età.
- Il tuo fuso orario, per esempio Europe/Stockholm: lo leggiamo dal tuo dispositivo quando usi {{productName}}. Conserviamo solo l’ultimo. Nessun altro membro può vederlo, e le pagine del nostro team non lo mostrano.
- Il tuo indirizzo IP (il numero che identifica la tua connessione a internet): quando crei un account, conserviamo l’indirizzo in una forma illeggibile, per 30 giorni, per la sicurezza. Anche Supabase, che gestisce il nostro accesso, conserva l’indirizzo completo di ogni accesso finché non esci da quel dispositivo. Non usiamo l’indirizzo completo e non lo mostriamo a nessuno, con un’eccezione. Se il nostro team conferma una sospetta immagine sessuale di un minore, conserviamo per la polizia gli indirizzi IP che abbiamo per quell’account. Se un account espulso ha usato lo stesso indirizzo illeggibile negli ultimi 30 giorni, un moderatore guarda il nuovo account. Non blocchiamo nessuno per questo, perché scuole e famiglie condividono le connessioni.
- Come funziona l’app per te: conserviamo una nota ogni volta che l’app chiede qualcosa ai nostri server. Dice che tipo di richiesta era, se è andata a buon fine, il codice di errore e quanto tempo ha richiesto. Dice anche in quale pagina eri, la versione dell’app e, se hai effettuato l’accesso, l’ID del tuo account. Non dice mai che cosa hai inviato o che cosa hai visto. Possono guardarla solo il proprietario e gli amministratori, e registriamo ogni volta che qualcuno guarda le richieste di una persona. Eliminiamo le note dopo 30 giorni.
- Altre persone: segnalazioni su di te o sui tuoi contenuti e, in uno spazio classe, quello che aggiunge il docente.
- Autorità: ordini e richieste che ci mandano.
- Il nostro team: brevi note che i suoi membri si lasciano a vicenda sul tuo account. Per esempio che cosa hai chiesto all’assistenza o che cosa ha controllato un moderatore. Le note contengono fatti e non sono mai pubbliche. Puoi chiedere di vederle.

Il tuo ID utente. Ogni account riceve un ID casuale e permanente che collega tutto quello che crei su {{productName}}. Nessun altro membro lo vede mai. Il nostro team può vederlo, per trovare l’account giusto. Lo trovi nei file dei dati che scarichi.

Che cosa non raccogliamo mai:

- il tuo nome anagrafico;
- la tua posizione esatta;
- i tuoi contatti;
- nessun selfie.

Gli attestati mostrano il tuo pseudonimo o nome utente. Un docente può stampare gli attestati della classe con i nomi veri. Il docente scrive quei nomi al momento della stampa, e noi non li conserviamo.

Gli unici documenti d’identità che abbiamo mai sono prove dell’età, inviate a noi per il controllo di una persona. Li eliminiamo appena decidiamo (vedi “Prova dell’età” più sotto).

Che cosa devi darci. Per creare un account ci servono il tuo indirizzo email, una password o un link di accesso e la tua data di nascita. Se non hai ancora l’età per dare il consenso nel tuo paese, ci serve anche il consenso del tuo genitore o tutore. Senza queste cose non possiamo aprirti un account. Tutto il resto dipende da te.

Verifica dell’età nel Regno Unito, in Australia e in Brasile. Se ti iscrivi da uno di questi paesi, ti serve anche una verifica dell’età con Didit.

## 3. Perché usiamo i tuoi dati

**In breve**

- Per gestire il tuo account e mostrare le tue opere ai lettori.
- Per proteggere le persone, con le verifiche dell’età, il consenso dei genitori e la moderazione, che può comprendere il controllo delle immagini.
- Usiamo i tuoi dati per darti il servizio a cui ti sei iscritto, perché la legge lo richiede, o per tenere {{productName}} sicuro. Alcune funzioni facoltative richiedono il tuo consenso. Ogni uso e il suo motivo sono elencati qui sotto.

**Testo completo**

La legge dice che ci serve un motivo valido, chiamato “base giuridica”, per ogni modo in cui usiamo i tuoi dati. Questi sono i motivi che usiamo:

- Contratto: i dati ci servono per darti quello a cui ti sei iscritto.
- Obbligo legale: una legge ci impone di usare i dati.
- Consenso: tu, o il tuo genitore o tutore, avete detto di sì.
- Legittimo interesse: abbiamo un buon motivo per usare i dati, e i tuoi diritti non prevalgono su di esso. Puoi opporti.
- Interessi vitali: dobbiamo proteggere la vita o la sicurezza di qualcuno.

Ecco ogni uso e il suo motivo.

Gestire il tuo account e mostrare le tue opere. Questo comprende:

- creare il tuo account, e darti Pro gratis se ne hai diritto;
- mostrare le tue storie, i commenti e i post ai lettori ammessi dalle tue impostazioni;
- messaggi, notifiche, la tua biblioteca e le tue impostazioni.

Base giuridica: il contratto tra noi. Sono le cose a cui ti sei iscritto quando hai accettato le Condizioni d’uso (GDPR art. 6, par. 1, lett. b)). Se non hai ancora l’età per dare il consenso nel tuo paese, deve essere d’accordo anche il tuo genitore o tutore.

La tua data di nascita. La usiamo per applicare le regole sull’età nel giorno giusto. Queste regole decidono quali storie puoi vedere e quando si applicano le protezioni per chi ha meno di 18 anni. Dove il tuo paese lo richiede, decidono anche se deve dare il consenso un genitore o tutore. Chiediamo la data completa perché l’anno da solo non ci dice il giorno esatto in cui compi 13, 16 o 18 anni.

Base giuridica: il contratto con te (GDPR art. 6, par. 1, lett. b)) e i nostri obblighi legali di proteggere i minori (GDPR art. 6, par. 1, lett. c); regolamento sui servizi digitali, art. 28).

Verificare la tua età. La legge richiede una vera verifica dell’età nel Regno Unito, in Australia e in Brasile. Se ti iscrivi da uno di questi paesi, Didit verifica la tua età. Conserviamo il risultato, come è stata fatta la verifica e quando. Negli altri paesi non c’è nessun selfie. Usiamo la data di nascita che indichi. Se abbiamo buoni motivi per pensare che sia falsa, ti chiediamo una prova dell’età (Condizioni d’uso, sezione 2).

Base giuridica: il nostro obbligo legale in quei paesi. Per la stima da selfie, è il tuo consenso esplicito sulla schermata di Didit (GDPR art. 9, par. 2, lett. a)).

Prova dell’età. A volte dobbiamo controllare la tua età a mano. Per esempio, una verifica dell’età può non corrispondere alla data di nascita che hai indicato. Oppure possiamo avere buoni motivi per pensare che una data di nascita sia falsa. Allora apriamo una richiesta di assistenza e ti chiediamo una prova dell’età. Finché non decidiamo, puoi solo leggere.

Ti chiediamo una prova dell’età anche se ci dici che la tua data di nascita è sbagliata, se secondo la data del tuo account hai meno di 18 anni e se con quella giusta risulti più grande. Mentre la controlliamo, puoi usare l’account come prima.

Puoi inviare un passaporto, una carta d’identità o un certificato di nascita. Va bene qualsiasi documento ufficiale che mostri la tua data di nascita, perché non tutti alla tua età hanno una carta d’identità. Invia il documento intero, senza parti coperte o tagliate, così possiamo capire se è autentico.

Se non hai documenti, può aiutarti un genitore o tutore. Tu ci dai il suo indirizzo email e noi gli mandiamo un link privato. Lui o lei invia il proprio documento d’identità e il tuo certificato di nascita. Usiamo tutti e due solo per confermare la tua età e che è il tuo genitore o tutore. Le regole di eliminazione qui sotto valgono anche per i suoi file.

Li controlla una persona del nostro team. Guardiamo solo la tua data di nascita e se il documento è autentico. Non copiamo nient’altro dal documento, e lo usiamo solo per confermare la tua età. Eliminiamo il file appena decidiamo, al più tardi entro 30 giorni. Conserviamo solo il risultato, la data e chi ha deciso.

Se correggiamo la tua data di nascita, salviamo la nuova data nel tuo account. Il registro del nostro team conserva la vecchia e la nuova data per 3 anni.

Base giuridica: il nostro obbligo legale di proteggere i minori (GDPR art. 6, par. 1, lett. c); regolamento sui servizi digitali, art. 28) e il contratto con te (GDPR art. 6, par. 1, lett. b)).

Membri iscritti prima del 12 dicembre 2026. Al prossimo accesso ti chiediamo la data di nascita completa. Ti chiediamo anche di confermare l’indirizzo email, se non l’hai fatto. Accanto alla data completa conserviamo l’anno e il mese, perché alcune delle nostre regole sull’età leggono solo quelli.

Consenso di un genitore o tutore sotto l’età per dare il consenso nel tuo paese. Chiederlo, registrarlo e confrontare con esso la richiesta di un genitore. Base giuridica: la legge ci impone di ottenerlo e di poter dimostrare che l’abbiamo ottenuto.

Suggerire autori ad altri lettori. Mostriamo il tuo nome utente o pseudonimo, l’avatar e le storie pubblicate in elenchi come Nuove voci tra gli autori e Autori da seguire. Lo facciamo solo finché “Suggerite me e le mie storie agli altri” è attivo in Impostazioni › Privacy. All’inizio è attivo per gli adulti e disattivato per chi ha meno di 18 anni.

Se non hai ancora l’età per dare il consenso nel tuo paese, deve dire di sì anche il tuo genitore o tutore. È un consenso separato da quello per l’account, e può revocarlo in qualsiasi momento.

Base giuridica: per gli adulti, il nostro legittimo interesse ad aiutare i lettori a trovare autori. Puoi disattivarlo in qualsiasi momento. Per i membri con meno di 18 anni, il tuo consenso, perché lo attivi tu. Sotto l’età per dare il consenso nel tuo paese, anche il consenso del tuo genitore o tutore.

Proteggere le persone. Leggiamo le segnalazioni, moderiamo, avvertiamo, sospendiamo, inviamo motivazioni e gestiamo i reclami. Controlliamo anche le immagini quando vengono caricate, finché quel controllo è attivo. Base giuridica: i nostri obblighi legali secondo il diritto dell’UE sulle piattaforme. È anche il nostro legittimo interesse a tenere {{productName}} sicuro, soprattutto per i giovani.

Proteggere chi è in pericolo. Se la vita o la sicurezza di qualcuno è a rischio, possiamo condividere quello che serve con la polizia o i servizi di emergenza. Base giuridica: il nostro obbligo legale di segnalare le minacce alla vita o alla sicurezza, e la protezione degli interessi vitali di qualcuno.

Indirizzi IP per la polizia. Se il nostro team conferma una sospetta immagine sessuale di un minore, conserviamo gli indirizzi IP che abbiamo per quell’account, perché la polizia possa trovare chi li ha usati. Base giuridica: il nostro legittimo interesse a proteggere i minori.

Account chiusi con un’espulsione. Nascondiamo l’account e tutto quello che contiene a tutti tranne che al nostro team. Lo conserviamo come prova per 12 mesi, per poter rispondere a un reclamo. Conserviamo anche una forma illeggibile dell’indirizzo email, perché non si possa usare per iscriversi di nuovo finché dura l’espulsione.

Quando chiudiamo il tuo account, ti mandiamo per email un link a una copia dei tuoi dati, con dentro le tue storie. Non devi chiederla. Di quello che hai creato, lasciamo fuori solo ciò che è illegale condividere. Ti diciamo che cosa abbiamo lasciato fuori e perché. La copia non contiene nemmeno i dati su altre persone, le nostre note interne né alcuni dati di sicurezza e protezione. Mancano in ogni download dei dati. Se la legge o un caso di polizia ci fa aspettare, mandiamo la copia più tardi. Se non hai mai confermato il tuo indirizzo email, scrivici da quell’indirizzo e ti mandiamo il link. Il link funziona per un massimo di 7 giorni. Se non funziona più, chiedicene uno nuovo. Base giuridica per la copia: il nostro contratto con te, le Condizioni d’uso.

Eliminiamo le tue storie, i commenti, i post nei forum, i messaggi e il profilo 12 mesi dopo l’inizio dell’espulsione. Ti scriviamo per email 30 giorni prima. La sezione 5 indica due casi in cui li eliminiamo dopo 30 giorni. Se ci chiedi di eliminarli prima, ti mandiamo prima la copia e li eliminiamo entro un mese dalla tua richiesta. Dopo averli eliminati non possiamo recuperarli, nemmeno se il tuo reclamo viene accolto. Conserviamo più a lungo l’espulsione, il caso che la riguarda e l’indirizzo email illeggibile. Conserviamo anche i dati che la sezione 5 elenca con un termine proprio. Se la legge ci impone di conservare qualcosa più a lungo, conserviamo solo quello.

Se togliamo l’espulsione, eliminiamo l’indirizzo illeggibile e tu puoi eliminare l’account. Puoi opporti a quello che conserviamo. In quel caso una persona esamina i tuoi motivi e ti risponde. Base giuridica per quello che conserviamo: il nostro legittimo interesse a tenere fuori le persone espulse e a mostrare perché abbiamo chiuso l’account.

Ordini delle autorità. Eseguire gli ordini di rimozione e altri ordini, e conservare i contenuti rimossi come la legge richiede. Base giuridica: obbligo legale.

Sicurezza e lotta allo spam. Indirizzi IP illeggibili, l’indirizzo IP di ogni accesso, limiti agli accessi e limiti contro lo spam. Base giuridica: il nostro legittimo interesse a tenere sicuri gli account e {{productName}}.

Tenere l’app in funzione. Il registro delle richieste dell’app (vedi sopra), per trovare e correggere i guasti e per ricostruire un problema che ci segnali. Base giuridica: il nostro legittimo interesse ad avere un’app che funziona.

Il tuo paese. Non te lo chiediamo. Lo leggiamo dalla tua connessione quando crei l’account, e non leggiamo mai la tua posizione esatta. Stabilisce le età che valgono per te: l’età per iscriverti, e l’età sotto la quale deve dare il consenso un genitore o tutore. Lo usiamo anche per nascondere le storie che non sono disponibili dove ti trovi. E contiamo letture, mi piace, commenti e membri per paese, come totali.

Base giuridica: il nostro obbligo legale di applicare le regole sull’età del posto in cui vivi. Per gli altri usi, è il nostro legittimo interesse a rispettare il diritto d’autore e a mostrare che cosa è popolare in ogni paese.

La tua provincia o il tuo stato, solo in Canada e negli Stati Uniti. Alcune province e alcuni stati hanno regole proprie sull’età (vedi “Età per paese”). Quando crei l’account lì, leggiamo la tua provincia o il tuo stato dalla tua connessione, così si applicano le età giuste. Non leggiamo mai la tua posizione esatta. Conserviamo questo dato solo se quel posto ha regole proprie sull’età, e non lo usiamo per nient’altro.

A volte non riusciamo a capire in quale provincia o stato ti trovi. Allora si applicano le età più severe di quel paese:

- in Canada, deve dare il consenso un genitore o tutore se hai meno di 14 anni;
- negli Stati Uniti, non puoi iscriverti se hai meno di 14 anni. Deve dare il consenso un genitore o tutore se hai meno di 18 anni.

Se abbiamo sbagliato, scrivici e lo correggiamo. Base giuridica: il nostro legittimo interesse a rispettare le leggi sull’età del posto in cui vivi e a proteggere i minori.

Risponderti. Rispondiamo alle richieste di assistenza e alle richieste sui dati. Base giuridica per l’assistenza: il contratto tra noi (GDPR art. 6, par. 1, lett. b)). Base giuridica per le richieste sui dati: il nostro obbligo legale di rispondere alle richieste sui tuoi dati.

Badge Docente e attestati. Controllare che insegni, e stampare attestati con il tuo pseudonimo o nome utente. Base giuridica: il tuo consenso per il badge Docente; il contratto con te per gli attestati (GDPR art. 6, par. 1, lett. b)).

Conservare i post nei forum dopo l’eliminazione di un account. Perché le conversazioni si capiscano ancora, i post restano con il nome “Account eliminato”. Base giuridica: il nostro legittimo interesse a mantenere leggibili le discussioni. Puoi chiederci di togliere le informazioni personali che contengono.

Conservare documentazione in caso di controversia. Conservare segnalazioni e decisioni per un tempo limitato dopo la loro chiusura. Base giuridica: il nostro legittimo interesse a poter mostrare che cosa è successo se una decisione viene contestata.

Contare che cosa funziona. Contiamo queste cose come totali, senza cookie e senza tracciare nessuno:

- opere, capitoli e commenti pubblicati;
- letture e capitoli finiti;
- iscrizioni, membri attivi e lettori che tornano;
- persone che aggiungono parole ai loro capitoli, e quante parole aggiungono in tutto;
- minuti passati nell’app e a leggere.

Per contare i membri attivi conserviamo una data per ogni membro: l’ultimo giorno in cui hai usato l’app. Ogni nuovo giorno sostituisce quello vecchio, quindi questa data non diventa mai un elenco di giorni o di pagine. Eliminiamo la data 35 giorni dopo la tua ultima visita.

Per contare chi scrive e le parole usiamo i giorni di scrittura di tutti i membri. Conserviamo solo i totali, e i totali non mostrano mai chi ha scritto. Possiamo mostrare i totali di un mese sulle nostre pagine, ma solo se in quel mese hanno scritto almeno cinque membri.

Contiamo anche quanti membri ha ogni paese. Possiamo mostrare quel totale nelle nostre pagine, solo per i paesi con cinque membri o più. Il totale comprende membri di ogni età e non mostra mai il nome o l’età di nessuno.

Base giuridica: il nostro legittimo interesse a sapere come va {{productName}} e a mostrarlo.

Eliminare gli account che nessuno usa. Per questo conserviamo una seconda data, separata da quella qui sopra: l’ultimo giorno in cui hai effettuato l’accesso o usato l’app. Ogni nuovo giorno sostituisce quello vecchio. Conserviamo questa data finché hai un account. Se nessuno usa un account, succede questo:

- mandiamo per email un promemoria una volta all’anno, e ogni 3 mesi nel quinto anno;
- dopo 5 anni, ti scriviamo per email che l’account si chiude entro 30 giorni;
- il giorno in cui si chiude, mandiamo per email un link per scaricare una copia dei tuoi dati. Il link funziona per 14 giorni da quel giorno, e devi accedere per usarlo;
- poi eliminiamo l’account e tutto quello che contiene, nello stesso modo di quando lo elimini tu.

Per conservare l’account, accedi e usa il sito in qualsiasi momento prima di allora. Scaricare la copia da solo non basta a conservarlo. Base giuridica: conserviamo i dati personali solo finché servono (GDPR art. 5, par. 1, lett. e)).

L’archivio delle storie. Quando eliminiamo un account non usato, conserviamo le sue storie, i capitoli e lo Story Atlas (non le immagini) in un archivio privato per altri 5 anni. Lo facciamo perché chi le ha scritte possa riaverle. Nessuno legge l’archivio, nemmeno il nostro team. Quando elimini tu il tuo account, non archiviamo niente.

Insieme alle storie conserviamo quello che ci permette di riconoscere chi le ha scritte: l’anno di nascita, lo pseudonimo e il nome utente. Conserviamo anche una forma illeggibile dell’indirizzo email (un hash), mai l’indirizzo stesso.

Per riavere le storie, apri un nuovo account con lo stesso indirizzo email e confermalo. Poi indica l’anno di nascita, più lo pseudonimo, il nome utente o il titolo di una storia. Tre tentativi sbagliati bloccano il modulo per un giorno.

Eliminiamo l’archivio dopo 5 anni. Lo eliminiamo prima se le storie vengono recuperate, se ce lo chiedi o se {{productName}} chiude. Base giuridica per l’archivio: il legittimo interesse nostro, e di chi ha scritto le storie, a non perdere la sua opera (GDPR art. 6, par. 1, lett. f)). Puoi opporti in qualsiasi momento.

Suggerimenti in base alla lettura. Quando finisci una storia, può contare per “Storie simili a questa”. Questo elenco mostra storie che almeno 5 degli stessi lettori hanno finito. Usa totali senza nomi. La pagina Leggi mostra anche “Perché hai letto”, in base alle storie che hai finito. È attivo per gli adulti e disattivato per chi ha meno di 18 anni. Puoi disattivarlo o attivarlo in Impostazioni › Privacy. Base giuridica: il nostro legittimo interesse. Per i membri con meno di 18 anni, è una loro scelta attivarlo.

Il tuo fuso orario e i tuoi giorni di lettura. Usiamo il tuo fuso orario per le ore di silenzio, i promemoria, gli orari nelle email e il tuo grafico di lettura. Non lo usiamo per nient’altro. Se non lo conosciamo, usiamo il fuso orario principale del tuo paese. Se ci chiedi di contare i tuoi giorni di lettura, consecutivi o no, conserviamo anche i minuti che leggi ogni giorno, il tuo obiettivo giornaliero e l’ora del tuo promemoria. Nessun altro membro può vederli. Base giuridica: il contratto con te. Per le ore di silenzio che proteggono i membri con meno di 18 anni, è il nostro legittimo interesse a lasciarli riposare di notte.

I tuoi giorni di scrittura. Ti mostriamo i giorni in cui hai scritto e a che punto sei nel tuo mese di scrittura. Base giuridica: il contratto con te.

Chi scrive in questo momento. Il tuo avatar può comparire nella riga “Chi scrive in questo momento” della home page se:

- hai 18 anni o più;
- il tuo profilo è aperto a tutti;
- hai salvato o pubblicato un capitolo negli ultimi 7 giorni.

Ogni volto porta a un profilo. La riga non mostra mai che cosa sta scrivendo qualcuno, e il numero accanto è un totale. Quando nessuno ha scritto, la riga non compare. Le persone che hai bloccato non ti vedono mai lì. Non mostriamo mai nessuno con meno di 18 anni.

È attivo per gli adulti. Puoi disattivarlo in qualsiasi momento in Impostazioni › Privacy (“Mostrami in Chi scrive in questo momento”). Per questo non conserviamo niente di nuovo, a parte quella scelta. Base giuridica: il nostro legittimo interesse a mostrare che qui scrivono persone reali. Puoi opporti disattivandolo.

Passkey. Una passkey ti permette di accedere con l’impronta, il volto o il blocco schermo invece che con una password. Se ne aggiungi una, conserviamo solo la sua chiave pubblica e un nome per riconoscerla. La chiave pubblica è un codice che ci permette di controllare che sei tu, e non si può usare per accedere. Il nome ti serve per distinguere le tue passkey. L’impronta, il volto o il blocco schermo non lasciano mai il tuo dispositivo.

Link e codici di accesso. Se accedi con un link o un codice, lo mandiamo per email all’indirizzo del tuo account tramite Brevo. Funziona una volta sola e scade dopo un’ora.

Dove ci basiamo sul legittimo interesse, puoi opporti, come spiega “I tuoi diritti”.

Revocare il consenso. Ci basiamo sul tuo consenso solo per funzioni facoltative. Puoi revocarlo in qualsiasi momento scrivendo a {{privacyEmail}} o tramite Contattaci. Quello che abbiamo fatto prima della revoca resta lecito. Perché smettiamo di usare i tuoi dati per gestire il tuo account, elimina l’account.

Sotto l’età per dare il consenso nel tuo paese. Il posto in cui vivi stabilisce da quale età puoi dare da solo il consenso all’uso dei tuoi dati. È di 16 anni in Romania. “Età per paese” elenca gli altri paesi. Sotto quell’età deve dare il consenso anche un genitore o tutore. Gli mandiamo un link per email. Finché non dà il consenso, puoi solo leggere. Un genitore o tutore può revocare il consenso in qualsiasi momento. Da allora puoi solo leggere, e diciamo a tutti e due che cosa succede dopo.

Protezioni per chi ha meno di 18 anni. Se hai meno di 18 anni, le tue impostazioni partono dalle scelte più riservate. Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni. Se hai 16 o 17 anni, i messaggi degli adulti sono disattivati a meno che tu non li attivi, e puoi farlo solo tu. Niente su {{productName}} dice a un adulto quanti anni hai. Non ricevi email di marketing, e per le notifiche valgono ore di silenzio.

Decisioni automatiche. Non lasciamo mai che sia solo un computer a prendere su di te una decisione con effetti giuridici o altrettanto seri. Alcune cose sono in parte automatiche, e c’è sempre una persona a disposizione:

- La verifica dell’età. La stima da selfie di Didit decide in quale fascia d’età sei. Se il risultato è sbagliato, puoi chiedere a qualcuno del nostro team di controllare la tua età. Può chiederti una prova dell’età.

Che cosa non facciamo mai. Non vendiamo i tuoi dati. Non li usiamo per scegliere la pubblicità, per nessuno. Solo “Perché hai letto” ti dà suggerimenti in base alle storie che hai finito. “Storie simili a questa” usa solo totali senza nomi. Un solo interruttore impedisce a tutti e due di usare le storie che finisci (vedi “Suggerimenti in base alla lettura”).

## 4. Chi altro vede i tuoi dati

**In breve**

- Didit, per la verifica dell’età.
- Le società che ospitano {{productName}} e mandano le nostre email, ognuna con un contratto con noi. La maggior parte è nell’UE.
- Non usiamo i tuoi dati per scegliere la pubblicità.

**Testo completo**

Altre persone su {{productName}}. I lettori ammessi dalle tue impostazioni e dalle classificazioni vedono quello che pubblichi, con il tuo pseudonimo o nome utente. Le persone a cui scrivi vedono i tuoi messaggi. I membri di uno spazio o di una classe vedono quello che pubblichi lì, e il docente vede quello che condividi con la classe. Se sei una persona adulta e non l’hai disattivato, chi visita il sito può vedere che stai scrivendo in questo momento (sezione 3). Lì non vede mai che cosa scrivi.

Chi scrive vede i propri lettori solo come totali. Sotto i cinque lettori vede “meno di 5”. Nessun altro vede il tuo indirizzo email, la tua età, la tua data di nascita o il risultato della verifica dell’età.

Motori di ricerca e strumenti di IA. I motori di ricerca e gli strumenti di IA, come la ricerca con IA, possono aprire due cose, così le persone possono trovarle:

- le pagine di presentazione delle storie pubblicate (titolo, pseudonimo, trama e tag);
- i profili dei membri dai 18 anni in su.

Quelle società conservano e usano quello che leggono secondo le proprie regole. Non possono aprire il testo dei tuoi capitoli, i profili dei membri con meno di 18 anni, i tuoi messaggi o le tue liste di lettura. Non diamo mai i tuoi testi a nessuno per addestrare l’IA. Base giuridica: il nostro legittimo interesse ad aiutare i lettori a trovare storie e autori (GDPR art. 6, par. 1, lett. f)).

Il nostro team. Può vedere i tuoi dati solo chi nel team ne ha bisogno per il proprio lavoro. Registriamo quando qualcuno apre qualcosa di delicato, come il tuo indirizzo email completo, un messaggio segnalato, un’immagine trattenuta o la tua prova dell’età. Il team legge i messaggi privati solo quando fanno parte di una segnalazione o quando la legge lo richiede. Quando una persona controlla la tua età, vede la tua data di nascita e l’eventuale prova dell’età che invii. Nessun altro nel nostro team le vede.

Società che lavorano per noi. Queste società trattano i dati secondo le nostre istruzioni, con un contratto che li protegge (un accordo sul trattamento dei dati). Solo Didit usa alcuni dati anche per uno scopo proprio, e la sua riga qui sotto dice quale:

- Didit (verifica dell’età). Il nostro contratto è con Didit Identity, Inc., una società degli Stati Uniti. La verifica avviene nell’UE (Irlanda) e viene conservata lì. Didit tratta il selfie per verificare la tua età e conserva solo quello che il nostro contratto permette. Didit usa anche alcuni dati delle verifiche per prevenire le frodi, in una forma che nasconde chi sei. Di quell’uso è responsabile Didit, non noi.
- Supabase (il nostro database, l’accesso e l’archiviazione dei file), nell’UE (Irlanda).
- Cloudflare (hosting del sito, tramite Cloudflare Pages), una società statunitense che aderisce al Data Privacy Framework UE-USA.
- Brevo (invio delle nostre email), nell’UE.
- Google Workspace (la nostra casella di posta). Google riceve le email che ci mandi. Aderisce al Data Privacy Framework UE-USA.

- Cloudflare Workers AI (ricerca intelligente). Quando cerchi, Cloudflare trasforma in numeri le parole che cerchi. Fa lo stesso con i titoli, le trame e i tag pubblici delle storie. Questo ci permette di trovare storie che dicono la stessa cosa, anche quando le parole sono diverse o scritte male. Cloudflare lo fa solo per noi, non conserva niente e non usa mai questi dati per l’addestramento. Per la ricerca non mandiamo mai il testo dei capitoli, i messaggi privati o qualcosa che ti riguarda. Cloudflare aderisce al Data Privacy Framework UE-USA.
- Cloudflare Workers AI (traduzione delle segnalazioni). Quando i nostri moderatori non sanno leggere la lingua di una segnalazione, possono far tradurre il testo da una macchina. Cloudflare riceve il testo segnalato, le note di chi lo ha segnalato e l’eventuale reclamo. Se viene segnalato un messaggio privato, riceve anche fino a cinque messaggi precedenti. Non aggiungiamo nomi utente, ma il testo può contenere nomi scritti dalle persone. Cloudflare lo fa solo per noi e non usa mai questi testi per l’addestramento. Non conserva il testo, a meno che la legge o le sue stesse condizioni lo richiedano. La decisione la prende sempre una persona. Cloudflare aderisce al Data Privacy Framework UE-USA.

Servizi che scegli di usare. Quando accedi con Google, Microsoft o Discord, quella società riceve dati secondo le proprie regole sulla privacy. Non si carica niente da loro finché non premi il loro pulsante.

Scuole. Se sei in uno spazio classe, la scuola riceve le informazioni che il docente gestisce per la classe, come voti e commenti.

Il tuo genitore o tutore. Se non hai ancora l’età per dare il consenso nel tuo paese, riceve la richiesta di consenso e può chiedere i tuoi dati per tuo conto.

Autorità. Condividiamo dati con le autorità solo quando la legge lo richiede, o quando la vita o la sicurezza di qualcuno è a rischio. Possono essere la polizia, le procure, i tribunali, PTS (che dal 1º gennaio 2027 si chiama Digitaliseringsmyndigheten), IMY o altre.

Consulenti. I nostri avvocati e commercialisti, quando ne hanno bisogno per consigliarci, con un obbligo di riservatezza.

Dati fuori dall’UE. La maggior parte dei tuoi dati resta nell’UE. Cloudflare aderisce al Data Privacy Framework UE-USA, un insieme di regole sulla protezione dei dati a cui le società statunitensi si impegnano. Mandiamo dati fuori dall’UE solo in due casi:

- la Commissione europea ha deciso che il paese protegge i dati in modo adeguato;
- la società ha firmato le clausole contrattuali tipo della Commissione, che sono regole fisse per proteggere i dati.

Puoi chiederci una copia di queste garanzie a {{privacyEmail}}.

Verifiche dell’età fuori dall’UE. Didit è una società degli Stati Uniti, ma esegue la verifica dell’età nell’UE (Irlanda). Alcuni fornitori di Didit, per esempio per le email e le segnalazioni di errori, sono negli Stati Uniti. Quando trattano dati personali, Didit usa il Data Privacy Framework UE-USA o le clausole contrattuali tipo della Commissione.

Pubblicità. Non usiamo i tuoi dati per scegliere la pubblicità, per nessuno.

## 5. Per quanto tempo conserviamo i dati

**In breve**

- Ogni tipo di dato ha il proprio termine, elencato qui sotto. Le segnalazioni si conservano per 3 anni dopo la chiusura.
- Quando elimini l’account, eliminiamo i tuoi dati e le tue storie, tranne quello che la legge ci impone di conservare. I tuoi post nei forum restano, con il nome “Account eliminato”.
- Se nessuno usa un account per 5 anni, ti scriviamo per email e lo chiudiamo 30 giorni dopo. Lo eliminiamo nello stesso modo 14 giorni dopo la chiusura. Le sue storie restano in un archivio privato per altri 5 anni.

**Testo completo**

Conserviamo i dati solo finché ci servono. Poi i nostri sistemi li eliminano in automatico.

Il tuo account

- Dati dell’account e del profilo: finché hai un account. Quando elimini l’account, lo disattiviamo subito e lo eliminiamo definitivamente dopo 14 giorni, a meno che tu non cambi idea.
- I contenuti e il profilo di un account chiuso con un’espulsione: 12 mesi dopo l’inizio dell’espulsione (30 giorni nei due casi qui sotto), o entro un mese se ci chiedi di eliminarli. Finché è aperto un reclamo, un caso o l’ordine di un’autorità, aspettiamo con gli elementi che ne sono oggetto. Se l’espulsione è precedente a questa versione dell’informativa, i 12 mesi partono dal giorno in cui questa versione viene pubblicata.
- L’espulsione, il caso che la riguarda e l’indirizzo email illeggibile: 3 anni dopo l’inizio dell’espulsione, o dopo che abbiamo deciso il tuo reclamo se è successivo. Se abbiamo confermato un’immagine sessuale di un minore, 5 anni. Se abbiamo chiuso l’account solo perché non hai inviato una prova dell’età, 12 mesi. Poi li eliminiamo.
- La registrazione che hai accettato le Condizioni d’uso e questa informativa, con la versione e la data: la conserviamo dopo l’eliminazione del tuo account, come prova. La eliminiamo quando nessuno può più far valere pretese legali al riguardo.
- Il tuo ID utente non viene mai dato a nessun altro, nemmeno dopo l’eliminazione del tuo account.
- Iscrizioni mai completate: se non confermi la tua email, te lo ricordiamo dopo 7 giorni. Dopo 30 giorni eliminiamo l’account e tutto quello che contiene.
- In un paese dove la legge richiede la verifica dell’età, eliminiamo l’account e tutto quello che contiene se nessuna verifica viene superata entro 14 giorni e non hai inviato una prova dell’età. Se hai scritto qualcosa su {{productName}}, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Negli altri paesi, se ti chiediamo una prova dell’età perché pensiamo che la tua data di nascita sia falsa e non la invii entro 14 giorni, chiudiamo l’account. Eliminiamo l’account, l’espulsione e l’indirizzo email illeggibile dopo 12 mesi. Eliminiamo l’account e tutto quello che contiene anche se un genitore o tutore non dà il consenso entro 14 giorni. Anche qui, se hai scritto qualcosa, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Se un genitore o tutore dice di no, lo eliminiamo subito.
- Per un account che abbiamo chiuso noi, eliminiamo i contenuti e il profilo dopo 30 giorni in due casi. Non si tratta dei nuovi account che aspettano la risposta di un genitore o tutore: per quelli valgono i 14 giorni di cui sopra. O abbiamo buoni motivi per pensare che tu non abbia l’età per iscriverti nel tuo paese, o un genitore o tutore deve dare il consenso e non l’ha dato. Prima ti mandiamo la copia.
- I 14 giorni per la verifica dell’età partono da quando ti iscrivi. Ripartono se ti trasferisci in un paese dove la legge richiede la verifica, o quando ti chiediamo una prova dell’età. Se la prova la invia un genitore o tutore, aspettiamo la scadenza del suo link.
- Se non hai l’età per iscriverti nel tuo paese, non conserviamo niente di quello che hai scritto.

Verifica dell’età

- Il risultato, il metodo e la data: finché hai un account.
- Il collegamento temporaneo tra il tuo account e la tua sessione Didit: eliminato appena arriva il risultato.
- Presso Didit: eliminiamo la verifica, con la foto, appena abbiamo il risultato. Didit elimina quello che resta al più tardi dopo 30 giorni.

Consenso di un genitore o tutore

- La registrazione del consenso: finché esiste l’account. Dice chi ha dato il consenso, quando, a quale email è stata mandata la richiesta e quale versione di questa informativa ha visto.

Quello che crei

- Storie, capitoli, commenti e immagini: finché non li elimini, o finché non viene eliminato il tuo account. Quello che elimini viene tolto dai nostri sistemi entro 30 giorni.
- Post nei forum: restano dopo l’eliminazione del tuo account, con il nome “Account eliminato”, finché non li rimuove un moderatore o lo spazio.
- Punti di classe, e la nota di quali capitoli hai aperto lì: eliminati 30 giorni dopo che la classe è stata archiviata, o quando lasci la classe.
- Messaggi privati: eliminati quando tutte e due le persone hanno eliminato la conversazione.
- Copie nei backup: sovrascritte entro 30 giorni.

Protezione

- Segnalazioni, compresi il nome e l’email di chi ha segnalato: 3 anni dopo la chiusura della segnalazione, poi eliminate.
- Decisioni di moderazione, motivazioni e reclami: 3 anni dopo la chiusura del caso, poi eliminati.
- Messaggi privati segnalati, con un massimo di 20 messaggi prima di ognuno: 3 anni dopo la nostra decisione, poi eliminati.
- Contenuti rimossi dopo un ordine di rimuovere contenuti terroristici: conservati per 6 mesi, come la legge richiede, a meno che un’autorità non chieda un periodo più lungo.
- Contenuti oggetto di una causa aperta: conservati finché la causa non finisce.
- Prove conservate per la polizia in un caso di protezione di un minore: finché servono per il caso alla polizia o a un tribunale. Poi le eliminiamo.
- Note che il nostro team lascia sul tuo account: 3 anni da quando è stata scritta ogni nota. Conserviamo per lo stesso tempo il registro di quello che ha fatto il nostro team.
- Una sospetta immagine sessuale di un minore: eliminiamo subito l’immagine e non la conserviamo mai. Conserviamo le prove per 5 anni. Le prove sono il caso, l’account e quando l’immagine è stata caricata e trovata. Comprendono anche l’impronta del file (un hash SHA-256, un codice calcolato dal file) e una breve descrizione scritta da un moderatore per la polizia. Le conserviamo più a lungo solo se la polizia le chiede entro quel tempo. Gli indirizzi IP hanno un termine proprio, sotto “Sicurezza” più avanti. Se in seguito scopriamo che l’immagine non mostrava questo, eliminiamo subito le prove, insieme agli indirizzi IP. Le conserviamo solo se la polizia le ha chieste. Se abbiamo già informato la polizia, le diciamo anche che la nostra decisione era sbagliata.

Sicurezza

- Il registro delle richieste dell’app: 30 giorni.
- L’indirizzo IP completo che Supabase conserva per un accesso: finché non esci da quel dispositivo. Una sospetta immagine sessuale di un minore è l’eccezione (qui sotto).
- Indirizzi IP illeggibili: eliminati dopo 30 giorni. Una sospetta immagine sessuale di un minore è l’eccezione (qui sotto).
- Indirizzi IP conservati per la polizia, quando il nostro team conferma una sospetta immagine sessuale di un minore: conserviamo questi indirizzi IP, completi e illeggibili, per 12 mesi. Li conserviamo più a lungo solo se la polizia li chiede entro quel tempo. Può vederli solo chi nel team si occupa della protezione dei minori.
- L’elenco dei dispositivi da cui hai effettuato l’accesso: un dispositivo ci resta finché non esci da lì o non esci da tutti. L’elenco sparisce quando elimini l’account.

Richieste e assistenza

- I file per scaricare i tuoi dati: eliminati 7 giorni dopo che sono pronti.
- Registrazioni delle richieste sui dati: 3 anni dopo la chiusura della richiesta. Dicono che cosa è stato chiesto, quando, come abbiamo controllato chi lo chiedeva e che cosa abbiamo mandato. Non comprendono i file.
- Richieste di assistenza: 2 anni dopo la chiusura della richiesta.

Funzioni facoltative

- Prova per il badge Docente: eliminata appena l’abbiamo controllata. Conserviamo solo come hai fatto la richiesta, la nostra decisione, la data e chi ha deciso.
- Prova dell’età: eliminata appena abbiamo deciso, al più tardi entro 30 giorni. Conserviamo solo il risultato, la data e chi ha deciso. Se ti ha aiutato un genitore o tutore, eliminiamo il suo indirizzo email e il link entro 30 giorni da quando il link è stato usato o è scaduto.
- Il tuo fuso orario: solo l’ultimo, finché non viene eliminato il tuo account.
- I tuoi giorni di lettura: i minuti di ogni giorno vengono eliminati dopo 14 giorni. Se disattivi il conteggio, eliminiamo subito i minuti, l’obiettivo e l’ora del promemoria.
- I tuoi giorni di scrittura: 400 giorni. Se il tuo account viene eliminato prima, li eliminiamo insieme all’account.
- Attestati: eliminati quando viene eliminato il tuo account. Il codice dell’attestato mostra allora “non più disponibile”.

Documenti che la legge ci impone di conservare

- Fatture e documenti contabili, se sponsor o scuole ci pagano: 7 anni dopo la fine dell’anno a cui si riferiscono. Lo richiede la legge svedese sulla contabilità.

## 6. I tuoi diritti

**In breve**

- Vedi i tuoi dati e scarica una copia completa dalle Impostazioni. Puoi aprirla in altre app. Ricevi anche le tue storie come file Word.
- Correggili, eliminali o opponiti a come li usiamo.
- Presenta un reclamo a IMY, l’autorità svedese per la protezione dei dati, o a quella del posto in cui vivi.

**Testo completo**

Hai questi diritti sui tuoi dati. Esercitarli è gratis.

- Vedere i tuoi dati e averne una copia. Nelle Impostazioni puoi scaricare tutto quello che hai messo su {{productName}}, più i dati del tuo account e il tuo ID utente. Altre app possono leggere il file. Puoi anche scaricare le tue storie come file Word, uno per storia o tutte insieme.
- Portare i tuoi dati altrove. Lo stesso download ti dà i tuoi dati in una forma che puoi trasferire a un altro servizio.
- Correggerli. Puoi cambiare da te la maggior parte delle cose nelle Impostazioni. Per tutto il resto, chiedi a noi.
- Eliminarli. Puoi eliminare l’account e i suoi dati dalle Impostazioni, su qualsiasi dispositivo o sul sito. Puoi anche eliminare singole storie, commenti e post in qualsiasi momento.
- Limitare come li usiamo, per esempio mentre controlliamo un tuo reclamo.
- Opporti a come li usiamo, dove ci basiamo sul nostro legittimo interesse. Smetteremo, a meno che non abbiamo motivi forti che la legge accetta.
- Revocare il consenso in qualsiasi momento. Vedi “Perché usiamo i tuoi dati”.
- Chiedere che una persona riesamini qualsiasi decisione presa con uno strumento automatico.

Come chiedere. Usa le Impostazioni, Contattaci o {{privacyEmail}}. Rispondiamo entro un mese. Se una richiesta è complessa, possono servirci fino a due mesi in più. Te lo diremo entro il primo mese.

Se fai la richiesta da fuori del tuo account, prima controlliamo che tu sia chi dici di essere. Mandiamo un link all’indirizzo email del tuo account o ti chiediamo di accedere. Non mandiamo mai i tuoi dati a nessun altro indirizzo.

Se non hai ancora l’età per dare il consenso nel tuo paese. Puoi scaricare i tuoi dati dal tuo account. Anche un genitore o tutore può chiederli per tuo conto; prima controlliamo che corrisponda alla registrazione del consenso.

Reclami. Se pensi che abbiamo sbagliato qualcosa, dillo prima a noi, se puoi. Puoi sempre presentare un reclamo a Integritetsskyddsmyndigheten (IMY), l’autorità svedese per la protezione dei dati (imy.se). Puoi anche presentarlo all’autorità del posto in cui vivi o lavori, per esempio ANSPDCP in Romania (dataprotection.ro).

## 7. Cookie e memoria del dispositivo

**In breve**

- Nessun cookie di tracciamento.
- Conserviamo sul tuo dispositivo solo quello che serve all’app per funzionare, per esempio per non farti uscire dall’account. Per questo non c’è un banner dei cookie.

**Testo completo**

Non usiamo cookie di tracciamento, e non permettiamo a nessun altro di tracciarti attraverso {{productName}}.

Che cosa conserviamo sul tuo dispositivo. Solo quello che serve a {{productName}} per funzionare, perché hai chiesto di usarlo. Niente di tutto questo è un cookie. Il tuo accesso e le risposte che dai prima di aprire alcune storie vanno ai nostri server con ogni richiesta, così sappiamo che cosa mostrarti. Il resto rimane sul tuo dispositivo finché non lo invii, o finché non lo salviamo nel tuo account:

- auth-session: mantiene attivo il tuo accesso. Finché non esci.
- interface-language: la lingua che hai scelto. Finché non la cambi.
- theme-preference, theme-look-choice e theme-shown-look: modalità chiara o notte e l’aspetto che hai scelto, così la pagina si apre già così. Finché non li cambi.
- high-contrast e less-motion: le tue scelte di visualizzazione. Finché non le cambi.
- tmc-reading-settings: le tue impostazioni di lettura, come dimensione del testo e carattere. Finché non le cambi.
- story-reading-language: l’edizione linguistica che hai scelto per una storia. Finché non cancelli la memoria del browser.
- remembered-… (un elemento per ogni tipo di punto): dove eri in una storia o nel suo Story Atlas, così si riapre lì. Conserviamo al massimo 200 punti per ogni tipo. Finché non cancelli la memoria del browser.
- recent-searches: le tue ultime ricerche, che vedi solo tu. Finché non le cancelli.
- story-list-sort: come hai ordinato un elenco di storie. Eliminato quando chiudi la scheda.
- path-after-sign-up: la pagina a cui riportarti dopo l’iscrizione. Eliminato quando ci torni.
- visitor-said-adult: che hai detto di avere 18 anni o più prima di aprire una storia 18+ senza aver effettuato l’accesso. Finché non cancelli la memoria del browser.
- forum-thread-draft:… e writing-drafts: una discussione del forum o un capitolo che non hai finito di inviare. Se cade la connessione, non si perde niente. Eliminati quando ci arrivano.
- tmc-atlas-visits, atlas-storyline-view e atlas-tree-swipe-seen: quali suggerimenti dello Story Atlas hai visto e la vista che hai scelto. Finché non cancelli la memoria del browser.
- website-content:…: l’ultima copia di una pagina del sito che hai aperto, mostrata se la pagina non riesce a caricarsi. Finché non la sostituisce una copia più recente.
- reader-counted-chapters, forum-counted-threads e tmc-atlas-visit-counted: che questa visita ha già contato un capitolo, una discussione o una visita allo Story Atlas. Così non contiamo niente due volte. Eliminati quando chiudi la scheda.
- closed-notices: gli avvisi che hai chiuso in cima alla pagina. Eliminato quando chiudi la scheda.
- offer-banner-hidden: l’offerta che hai chiuso in cima alla pagina. Finché non cancelli la memoria del browser.
- joinPrompt.visit e joinPrompt.notNow: se ti abbiamo già chiesto di iscriverti, e che hai risposto “Non adesso”. Così non te lo chiediamo troppo spesso. Il primo viene eliminato quando chiudi la scheda. Il secondo resta finché non cancelli la memoria del browser.
- kept-sketch: quello che hai scritto nel piccolo editor della home page, così diventa una bozza nel tuo nuovo account. Eliminato quando ti iscrivi. Non lo usiamo dopo 30 giorni.
- reading-place-before-sign-in: dove eri in una storia prima di accedere, così arriva nella tua biblioteca. Eliminato quando accedi. Non lo usiamo dopo un giorno.
- social-sign-up-answers: le risposte che hai dato all’iscrizione, compresa la data di nascita, mentre sei su Google, Microsoft o Discord. Eliminato quando torni o chiudi la scheda.
- visitor-said-mature e visitor-said-historical: che hai accettato di aprire una storia con contenuti per adulti o un documento storico senza aver effettuato l’accesso. Eliminati quando chiudi la scheda.
- finish-account-shown-…: che in questa visita ti abbiamo mostrato la pagina per completare l’account. Eliminato quando chiudi la scheda.
- recipe-ticks:… e cook-view:…: gli ingredienti che hai spuntato in una ricetta e il passaggio a cui sei. I segni di spunta restano finché non li cancelli. Il passaggio lo dimentichiamo dopo 12 ore.
- canva-trip: per quale storia stai creando una copertina, mentre sei su Canva. Eliminato quando chiudi la scheda.
- staleBuildReloadAt: quando la pagina si è ricaricata l’ultima volta per avere una versione più recente di {{productName}}. Eliminato quando chiudi la scheda.
- staff-…: come il nostro team ha organizzato le proprie pagine. Li ha solo il team.

Che cosa non conserviamo. Nessun cookie pubblicitario, nessun cookie di analisi e niente che ti segua su altri siti. Contiamo le visite senza cookie.

Tutto quello che conserviamo è necessario perché {{productName}} funzioni, quindi la legge non ci impone di chiedertelo prima. Per questo non c’è un banner dei cookie.

Ogni nuovo script o elemento conservato viene controllato prima di andare online, così questo elenco resta vero.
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
  legal_documents.id, '1.1', 'it', $legal_text$Regole della community$legal_text$,
  $legal_text$## In breve

- Scrivi in libertà e tratta le persone con rispetto.
- Una storia può mostrare tutto quello che serve a una buona storia. Non si può usare per fare del male a persone reali.
- Proteggi tutti, soprattutto chi ha meno di 18 anni.
- Pubblica opere tue, classificale con onestà e segnala con un’etichetta fan fiction, parodia e aiuto dell’IA.
- Segnala quello che non va. Una persona legge ogni segnalazione.

## Perché abbiamo delle regole

{{productName}} è un posto per scrivere, e sono benvenute anche le storie cupe, strane e dolorose. Le persone pubblicano e dicono quello che pensano solo quando si sentono al sicuro. Per questo queste regole danno alle tue storie molta libertà e ti chiedono di trattare gli altri con rispetto.

Valgono ovunque: storie, capitoli, commenti, forum, spazi, profili, nomi utente, immagini e messaggi privati. Valgono allo stesso modo per tutto quello che hai fatto tu e per tutto quello che è fatto con l’IA. Valgono anche per gli account del team.

## 1. Le storie sono libere, le persone sono reali

**In breve**

- Le storie possono esplorare violenza, crudeltà, lutto, abusi e crimini.
- Una storia non può sessualizzare i minori, insegnare a fare del male davvero o prendere di mira persone reali.

**Testo completo**

I personaggi possono odiare, e chi narra può fare cose terribili. Una poesia può parlare di disperazione senza offrire conforto. Tutto questo è benvenuto qui, se lo classifichi e lo etichetti con onestà.

Sono benvenute anche idee politiche di ogni tipo. Puoi discuterle, criticarle o mostrarle in una storia, anche attraverso personaggi che ci credono. La stessa regola vale per ogni parte. Non puoi usare una storia, una poesia o un post per diffondere odio o spingere le persone verso l’odio.

Dei contenuti cupi ci chiediamo una cosa sola. Servono a raccontare una storia o a fare del male? Un contenuto non è ammesso, qualunque sia la sua classificazione, quando:

- sessualizza chi ha meno di 18 anni, in qualsiasi modo (sezione 3);
- dà istruzioni reali e utilizzabili per fare gravi danni. Per esempio costruire armi o esplosivi, metodi di suicidio o autolesionismo, o come nascondere abusi;
- elogia gruppi terroristici o di estremismo violento o attentati reali, o recluta per loro;
- promuove l’estremismo fine a sé stesso, da qualsiasi parte venga;
- incoraggia odio, discriminazione o violenza contro le persone per quello che sono, compresi i crimini d’odio;
- attacca, minaccia o sessualizza una persona reale, o ne condivide le informazioni private;
- esiste solo per scioccare o degradare, senza una storia intorno.

## 2. Tratta le persone con gentilezza

**In breve**

- Parla del testo, non di chi l’ha scritto.
- Niente molestie, minacce o odio.

**Testo completo**

Un parere onesto aiuta chi scrive a crescere. Di’ che cosa ha funzionato e che cosa no, e fallo in modo preciso. Non attaccare la persona.

Non sono ammessi:

- bullismo, molestie, insulti o spingere altri a prendersela in massa con qualcuno;
- minacce di qualsiasi tipo, compresi gli “scherzi” che suonano come minacce;
- odio, cioè attaccare o umiliare le persone per colore della pelle o origine etnica, nazionalità, religione, disabilità, sesso, identità di genere, orientamento sessuale, età o caratteristiche simili;
- seguire qualcuno in giro per {{productName}} dopo che ti ha bloccato, o usare un altro account per raggiungerlo;
- nomi utente, pseudonimi o avatar che esprimono odio, sono sessuali o si fanno passare per il nostro team o per {{productName}}.

## 3. Proteggi le persone

**In breve**

- Nessun contenuto sessuale che coinvolga chi ha meno di 18 anni, reale o inventato.
- Nessun adescamento. Gli adulti non mandano mai messaggi a chi ha meno di 16 anni.
- Nessuna informazione privata di altri senza il loro permesso.

**Testo completo**

{{productName}} ha lettori e autori giovani oltre che adulti. Proteggere i giovani viene prima di tutto. Non ammettiamo mai le cose qui sotto, e le segnaliamo alle autorità dove la legge lo prevede:

- Contenuti sessuali che coinvolgono chi ha meno di 18 anni, reale o inventato, a parole o in immagini. Le storie possono raccontare abusi e coercizione e che cosa fanno alle persone. I personaggi di 16 o 17 anni possono vivere una storia d’amore, provare sentimenti e baciarsi. La storia può dire che tra loro è successo qualcosa. Ma nessuna storia può descrivere un atto sessuale che coinvolga chi ha meno di 18 anni, nemmeno in modo attenuato. Nessuna storia può mostrare in modo erotico chi ha meno di 18 anni. Questo vale anche per le storie sugli abusi: di’ che è successo, ma non descrivere l’atto. Classifica una storia Giovani adulti o Adulti se parla di abusi o coercizione, o se dice che è successo qualcosa di sessuale. Aggiungi anche una nota sul contenuto.
- Adescamento: un adulto che cerca di costruire una relazione privata con chi ha meno di 18 anni. Per esempio, l’adulto chiede immagini, dati personali o segretezza, o chiede di spostarsi su un’altra app.
- Condividere o minacciare di condividere immagini intime di qualcuno.
- Minacce reali di fare del male a qualcuno, o progetti di farlo.

Immagini. Puoi caricare qualsiasi immagine che non mostri nessuna persona reale e che non contenga mai nudità o contenuti sessuali. Vale anche per le storie Adulti e per i disegni.

Informazioni private. Non condividere l’indirizzo, il numero di telefono, l’email, la scuola, il nome vero o le foto di nessuno senza il suo permesso. Se hai meno di 18 anni, non mettere i tuoi nel profilo e nei post pubblici.

Messaggi. Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni. Se hai 16 o 17 anni, i messaggi degli adulti sono disattivati a meno che tu non li attivi. Nessuno su {{productName}} può vedere quanti anni hai.

Spazi. Gli spazi creati da chi ha meno di 16 anni sono solo per chi ha meno di 16 anni. Gli spazi creati da chi ha 16 anni o più sono solo per chi ha 16 anni o più. Negli spazi classe si entra su invito, e ci sono insieme il docente e gli studenti.

Autolesionismo e suicidio. Le storie possono parlarne con cura e con la classificazione giusta. Niente può incoraggiarli o mostrare come si fa. Se qualcuno ti dice che è in pericolo, segnalalo e ti aiuteremo. Se è urgente, chiama il numero di emergenza locale (112 in tutta l’UE).

Truffe e merci illegali. Non cercare di ottenere soldi, password o dati personali dalle persone. Non vendere o promuovere niente di illegale, come droghe o armi.

## 4. Opere tue, etichettate con onestà

**In breve**

- Non copiare i testi degli altri.
- Fan fiction, parodia e storie inventate su persone reali hanno regole proprie.
- Classifica in base alla parte più forte. Una classificazione non rende mai ammessi i contenuti vietati.

**Testo completo**

Pubblica opere tue. Non copiare testi o immagini di altri facendoli passare per tuoi. Le citazioni brevi vanno bene, se indichi l’autore e la fonte. Se una storia copia un’opera pubblicata, i lettori possono segnalarla come “Copiato da un’opera pubblicata”. Se lo confermiamo, aggiungiamo una nota o rimuoviamo la storia.

Fan fiction e parodia sono benvenute quando sono scritte da te, non sono in vendita e non copiano lunghi passaggi dell’originale. Segnalale con un’etichetta e non farle passare per ufficiali.

Le storie inventate su personaggi pubblici reali sono ammesse se è indicato chiaramente che sono inventate. Non possono mai essere sessuali, condividere informazioni private o prendere di mira persone private.

IA. Di’ se l’IA ha aiutato: “Senza IA”, “IA per trovare idee o fare la scaletta” o “Scritta in parte con l’IA”.

Classificazioni. Classifica ogni storia in base alla sua parte più forte. Se hai dubbi, scegli la classificazione più alta. Se una classificazione è troppo bassa, possiamo alzarla, e ti diciamo perché. Non abbassiamo mai la tua.

- **Per tutti.** Chi può leggerla: chiunque abbia l’età per iscriversi, e va bene in classe. Può contenere: violenza e pericolo lievi, qualche parolaccia, amore senza dettagli sessuali, temi tristi o paurosi.
- **Giovani adulti.** Chi può leggerla e pubblicarla: chi ha 16 anni o più. Può contenere: linguaggio forte, violenza più intensa, sesso nominato ma non descritto, droghe e alcol. Può contenere anche autolesionismo trattato con cura, con una nota sul contenuto dove serve.
- **Adulti.** Chi può leggerla e pubblicarla: chi ha 18 anni o più. Può contenere: sesso esplicito tra adulti, violenza molto esplicita, il genere Erotica (che imposta sempre Adulti).
- **Mai, con nessuna classificazione:** contenuti sessuali che coinvolgono chi ha meno di 18 anni, istruzioni reali per fare del male, odio o molestie verso persone reali, immagini di nudo o sessuali.

## 5. Gioca pulito

Non fingere popolarità e non barare. Non ammettiamo:

- bot o account aggiuntivi;
- scambi di letture, mi piace o follower;
- comprare o vendere letture, follower o account;
- spam, catene di messaggi o seguire account in massa;
- pubblicare la stessa storia tante volte;
- tag che non c’entrano con la storia;
- storie o post fatti solo per mandare le persone su un altro sito.

## 6. Se vedi qualcosa che non va

**In breve**

- Usa Segnala. Una persona legge ogni segnalazione.
- Blocca chiunque, in qualsiasi momento.

**Testo completo**

Ogni storia, capitolo, commento, profilo, spazio, discussione, post, immagine e messaggio ha un pulsante Segnala. Non hai un account? Usa il modulo di segnalazione pubblico. Accetta ogni tipo di segnalazione, anche sul diritto d’autore e sulla sicurezza di un minore. Confermiamo di aver ricevuto la segnalazione e ti diciamo che cosa abbiamo deciso.

Puoi bloccare chiunque dal suo profilo o da una conversazione. Non potrà mandarti messaggi, menzionarti o seguirti. Non glielo diciamo.

Non diciamo mai alla persona che segnali chi l’ha segnalata. Puoi segnalare un problema di sicurezza di un minore senza dare il tuo nome.

Se pensi che qualcuno abbia violato le regole, segnalalo. Non farne il nome, non metterlo alla gogna e non spingere altri a prendersela con lui. Segnala con onestà. Anche segnalare più volte la stessa persona senza motivo viola le regole, e possiamo sospendere per un po’ la tua possibilità di segnalare.

## 7. Se violi le regole

**In breve**

- Violare le regole può chiudere subito un account, senza un avvertimento.
- Violare la legge o le regole di sicurezza lo fa sempre.
- Per tutto il resto di solito prima avvertiamo. Dopo tre ammonizioni, la violazione successiva chiude l’account.
- Ti diciamo sempre perché, e puoi presentare un reclamo.

**Testo completo**

Chiusura immediata. Queste cose chiudono subito l’account, senza avvertimento:

- contenuti sessuali che coinvolgono un minore, o adescamento;
- contenuti terroristici;
- minacce reali;
- condividere immagini intime;
- una data di nascita falsa;
- nascondere dove ti trovi quando ti iscrivi, per esempio con una VPN;
- aggirare una verifica dell’età, il consenso di un genitore o tutore o un’espulsione;
- usare l’account o l’identità di qualcun altro;
- comprare o vendere account.

Se prima dobbiamo controllare qualcosa, per esempio una traduzione, sospendiamo l’account finché non l’abbiamo controllata.

Possiamo informare la polizia.

Prima gli avvertimenti. Per il resto di queste regole cerchiamo prima di capire che cosa è successo. Guardiamo quanto è grave, se è già successo, il danno che ha causato e se sembra voluto. Se il contenuto va bene, non facciamo niente.

Se viola le regole, possiamo aggiungere un’etichetta o una nota, alzare la classificazione o limitare chi lo vede. Possiamo anche rimuoverlo, o rimuovere la parte esatta che viola le regole. Ogni violazione è anche un’ammonizione, e un’ammonizione resta sull’account per 12 mesi:

1. Prima ammonizione: un avvertimento, e spieghiamo che cosa cambiare.
1. Seconda ammonizione: un avvertimento e un limite per 7 giorni, per esempio niente commenti o messaggi.
1. Terza ammonizione: un avvertimento e una sospensione per 30 giorni. Puoi ancora accedere, leggere, presentare un reclamo e scaricare i tuoi dati, ma non puoi pubblicare, commentare o mandare messaggi.
1. Dopo tre ammonizioni, la violazione successiva chiude l’account. Non puoi aprirne un altro finché dura l’espulsione. La sezione 15 delle Condizioni d’uso dice quanto dura.

Una violazione grave può saltare dei passaggi.

Ti diciamo sempre che cosa abbiamo fatto, perché, e se è stato usato uno strumento automatico. Puoi chiederci di riesaminare la decisione entro sei mesi. Dove possibile, decide un altro moderatore. Le sezioni 8 e 9 delle Condizioni d’uso contengono ogni dettaglio.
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
  legal_documents.id, '1.2', 'it', $legal_text$Contatti e informazioni legali$legal_text$,
  $legal_text$## In breve

- Utenti: {{contactEmail}} o Contattaci nelle Impostazioni.
- Autorità: un unico punto di contatto, per email o tramite il modulo di segnalazione.
- Ordini di rimozione di contenuti terroristici: tramite il modulo di segnalazione; agiamo entro un’ora.
- I tuoi dati: {{privacyEmail}}.
- Chiunque può segnalare contenuti illegali, con o senza un account.

## 1. Per gli utenti

**In breve**

- Scrivi a {{contactEmail}} per una domanda, un problema o un reclamo. Una persona risponde entro un mese.
- Hai effettuato l’accesso? Puoi anche usare Contattaci nelle Impostazioni, nell’Aiuto o a fondo pagina.
- Lingue: rumeno e inglese.

**Testo completo**

Chiunque usi {{productName}} può contattarci qui.

Domande, problemi o reclami: scrivi a {{contactEmail}}. Non serve un account.

Hai effettuato l’accesso? Usa Contattaci nelle Impostazioni, nell’Aiuto o a fondo pagina. Ti mandiamo un’email per confermare che abbiamo ricevuto il messaggio, con un numero di riferimento. Conserva il numero, nel caso tu debba scrivere di nuovo per la stessa cosa.

Risponde una persona. Il nostro team legge i messaggi e risponde, non solo un sistema automatico. Rispondiamo entro un mese, di solito molto prima.

Vuoi segnalare un contenuto? Usa il pulsante Segnala o il modulo di segnalazione pubblico, perché arrivano subito ai nostri moderatori.

Lingue: rumeno e inglese.

## 2. Per le autorità

**In breve**

- Punto di contatto per le autorità nazionali, la Commissione europea e il comitato europeo per i servizi digitali: {{authoritiesEmail}}.
- Lingue: rumeno, inglese e svedese.

**Testo completo**

Questo è il nostro punto di contatto unico per le autorità ai sensi del regolamento sui servizi digitali (regolamento (UE) 2022/2065, articolo 11). È per le autorità dei paesi dell’UE (Stati membri), la Commissione europea e il comitato europeo per i servizi digitali.

Email: {{authoritiesEmail}}. Potete anche usare il nostro modulo di segnalazione e scegliere “Ordine di rimozione di un’autorità” per inviare un ordine di rimozione.

Potete inviare due tipi di ordini allo stesso indirizzo:

- ordini di contrastare contenuti illegali (articolo 9);
- ordini di fornire informazioni (articolo 10).

Confermiamo la ricezione e vi diciamo che cosa abbiamo fatto e quando.

Lingue: rumeno, inglese e svedese.

Chi gestisce {{productName}} e il nostro indirizzo postale sono indicati in questa pagina sotto “Chi gestisce {{productName}}”.

## 3. Ordini di rimozione di contenuti terroristici

**In breve**

- Inviate gli ordini di rimozione tramite il nostro modulo di segnalazione. Scegliete “Ordine di rimozione di un’autorità”.
- Eseguiamo un ordine di rimozione entro un’ora dalla ricezione.
- Lingue: rumeno, inglese e svedese.

**Testo completo**

Questo è il nostro punto di contatto per gli ordini di rimozione ai sensi del regolamento (UE) 2021/784, articolo 15. Quel regolamento riguarda il contrasto della diffusione di contenuti terroristici online.

Come inviare un ordine: usate il nostro modulo di segnalazione e scegliete “Ordine di rimozione di un’autorità”. Non serve un account. Il modulo conferma subito la ricezione, con l’ora in cui abbiamo ricevuto l’ordine. Se il modulo non è disponibile, scrivete a {{authoritiesEmail}}.

Entro un’ora. Rimuoviamo il contenuto entro un’ora dalla ricezione di un ordine di rimozione, o disabilitiamo l’accesso al contenuto in ogni paese dell’UE. Per questo una persona del nostro team è sempre di turno.

Dopo la rimozione, conserviamo il contenuto rimosso e i dati collegati per sei mesi, come il regolamento richiede. Informiamo chi l’ha pubblicato, a meno che non ci chiediate di non farlo.

Lingue: rumeno, inglese e svedese.

## 4. I tuoi dati personali

**In breve**

- Per tutto quello che riguarda i tuoi dati: {{privacyEmail}}.

**Testo completo**

Scrivi a {{privacyEmail}} per qualsiasi cosa riguardi i tuoi dati personali. Puoi chiedere di vederli, scaricarli, correggerli o eliminarli.

Puoi anche fare da te la maggior parte di queste cose nelle Impostazioni, o usare Contattaci. Rispondiamo entro un mese.

Con le nostre dimensioni non siamo obbligati a nominare un responsabile della protezione dei dati. Le domande sui tuoi dati vanno a {{privacyEmail}}.

Trovi di più nella nostra Informativa sulla privacy.

## 5. Segnalare contenuti illegali

**In breve**

- Chiunque può segnalare contenuti con il modulo di segnalazione pubblico. Non serve un account.

**Testo completo**

Usa il modulo di segnalazione pubblico se pensi che un contenuto sia illegale o violi le nostre regole. Non serve un account. Hai effettuato l’accesso? Usa il pulsante Segnala accanto al contenuto.

Per una segnalazione di contenuti illegali, il modulo chiede:

- il link esatto;
- perché pensi che sia illegale;
- il tuo nome e la tua email;
- una dichiarazione che segnali in buona fede, cioè che credi onestamente che la segnalazione sia vera.

Non serve dare il tuo nome per segnalare abusi sessuali su minori.

Confermiamo di aver ricevuto la segnalazione. Una persona la legge e ti diciamo che cosa abbiamo deciso.

Se qualcuno è in pericolo in questo momento, chiama prima il numero di emergenza locale (112 in Romania e in tutta l’UE). Il modulo di segnalazione mostra i numeri di emergenza e di ascolto del tuo paese.

Le sezioni 7, 8 e 9 delle Condizioni d’uso spiegano come gestiamo le segnalazioni.

## 6. Chi gestisce {{productName}}

**In breve**

- {{operatorName}}, fondatore, come privato.

**Testo completo**

- Gestito da: {{operatorName}}, fondatore, come privato.
- Indirizzo: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Svezia.
- Email: {{contactEmail}}, o Contattaci.

Oggi nessuna società gestisce {{productName}}. Se in seguito una subentra, te lo diremo prima che lo faccia. Il suo nome, il numero di registrazione, l’indirizzo e la partita IVA saranno allora indicati qui.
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
  legal_documents.id, '1.1', 'it', $legal_text$Dichiarazione di accessibilità$legal_text$,
  $legal_text$## In breve

- Il nostro obiettivo è rispettare le WCAG 2.2 al livello AA, le regole internazionali per siti che tutti possono usare.
- Nessuno di esterno ci ha ancora controllato. A ogni modifica vengono eseguiti controlli automatici di accessibilità.
- Dicci se qualcosa è difficile da usare, e ti risponderà una persona.
- Nessun cookie di tracciamento e nessuno script di tracciamento esterno.

## 1. Il nostro obiettivo

**In breve**

- Il nostro obiettivo è rispettare ora le WCAG 2.2 al livello AA sul sito e nell’app web. Le app avranno lo stesso obiettivo quando arriveranno.

**Testo completo**

Vogliamo che tutti possano leggere e scrivere su {{productName}}. Anche chi usa uno screen reader, la tastiera, lo zoom, il controllo vocale o altre tecnologie assistive.

Il nostro obiettivo sono le Web Content Accessibility Guidelines (WCAG) 2.2 al livello AA. Questa dichiarazione riguarda il sito e l’app web di {{productName}} su {{siteUrl}}. Le app di {{productName}} non sono ancora uscite. Avranno come obiettivo lo stesso livello, e questa dichiarazione riguarderà anche loro.

Che cosa facciamo per arrivarci:

- ogni schermata funziona con la sola tastiera, con il focus visibile;
- ogni pulsante e campo ha un nome che gli screen reader possono leggere;
- ogni immagine ha un testo alternativo (una breve descrizione a parole), che chi scrive deve aggiungere quando ne carica una;
- testi e pulsanti rispettano il contrasto dei colori delle WCAG, in modalità chiara e notte;
- il testo è testo vero, mai un’immagine di testo, compresi i titoli sulle copertine delle storie;
- ogni modifica viene controllata con test automatici di accessibilità prima di andare online.

La legge. L’atto europeo sull’accessibilità è la direttiva (UE) 2019/882. In Romania è la legge 232/2022. In Svezia è la lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Si applica dal 28 giugno 2025 ad alcuni servizi venduti ai consumatori, come i negozi online e gli ebook.

Le microimprese (imprese molto piccole) che forniscono servizi sono esenti. Oggi {{productName}} è gestito da una sola persona, quindi le regole della direttiva sui servizi non si applicano ancora a noi. Il nostro obiettivo resta comunque WCAG 2.2 AA. Molti dei nostri lettori e autori sono giovani, e tutti devono poter partecipare.

Abbiamo preparato questa dichiarazione il 31 ottobre 2026 e l’abbiamo rivista l’ultima volta il 22 dicembre 2026.

## 2. Che cosa abbiamo testato

**In breve**

- Nessuno di esterno ci ha ancora controllato. A ogni modifica vengono eseguiti controlli automatici di accessibilità.

**Testo completo**

Non abbiamo ancora avuto una verifica indipendente dell’accessibilità. È un controllo completo fatto da qualcuno esterno al nostro team. Pubblicheremo qui i risultati quando li avremo.

Test automatici di accessibilità (axe) controllano ogni modifica prima che vada online. Controllano le pagine principali con le larghezze di telefono, tablet e computer, in modalità chiara e notte, in rumeno e in inglese.

## 3. Problemi noti

**In breve**

- Non abbiamo ancora un elenco completo. Se qualcosa è difficile da usare, diccelo e lo aggiungeremo qui.

**Testo completo**

Non abbiamo ancora un elenco completo. Se trovi una barriera, diccelo. La aggiungeremo qui con una data prevista per la correzione.

Parti che non controlliamo del tutto. Alcune parti di {{productName}} vengono da altre società, per esempio l’accesso con Google, Microsoft o Discord. Scegliamo servizi che prendono sul serio l’accessibilità. Inoltriamo ogni problema che ci segnali.

Anche la pagina di verifica dell’età di Didit, usata solo dove la verifica dell’età si applica, viene da un’altra società.

## 4. Segnalaci una barriera

**In breve**

- Scrivi a {{contactEmail}} o usa il modulo di contatto nelle Impostazioni.
- Rispondiamo entro 10 giorni lavorativi.

**Testo completo**

Se qualcosa su {{productName}} è per te difficile o impossibile da usare, diccelo.

Come contattarci:

- scrivi a {{contactEmail}};
- o usa Contattaci nelle Impostazioni, nell’Aiuto o a fondo pagina.

Dicci quale pagina o quale attività, e che cosa è successo. Se vuoi, dicci quale dispositivo e quale tecnologia assistiva usi. Una persona legge ogni messaggio. Rispondiamo entro 10 giorni lavorativi e ti diciamo che cosa faremo e quando. Se non possiamo risolverlo in fretta, ti aiuteremo ad avere il contenuto o a svolgere l’attività in un altro modo.

Se la nostra risposta non ti soddisfa, puoi presentare un reclamo all’autorità del posto in cui vivi. In Svezia è PTS (che dal 1º gennaio 2027 si chiama Digitaliseringsmyndigheten), che controlla l’accessibilità dei servizi online. In Romania è ANPC, l’autorità per i consumatori. Negli altri paesi, chiedi all’autorità per i consumatori.

## 5. Nessun tracciamento

**In breve**

- Non usiamo cookie di tracciamento né script di tracciamento esterni.
- Ogni nuovo script o elemento conservato viene controllato prima di andare online.

**Testo completo**

Non usiamo cookie di tracciamento né script di tracciamento esterni. Aiuta anche l’accessibilità. Meno script vuol dire pagine più veloci e meno finestre che intralciano screen reader e tastiere.

Non c’è un banner dei cookie, perché conserviamo solo quello che serve a {{productName}} per funzionare, per esempio per mantenere attivo il tuo accesso.

Ogni nuovo script, cookie o elemento conservato viene controllato in automatico prima di andare online. Se non è nel nostro elenco approvato, non va online. I dettagli sono nella nostra Informativa sulla privacy, sotto “Cookie e memoria del dispositivo”.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
