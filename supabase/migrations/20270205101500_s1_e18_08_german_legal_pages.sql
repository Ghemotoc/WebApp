/*
 * Migration: the five legal pages in German: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-08).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until German opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages de, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/673-german-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'de', $legal_text$Nutzungsbedingungen$legal_text$,
  $legal_text$## Kurz gesagt

- Das ist der Vertrag zwischen dir und {{operatorName}}, dem Gründer, der {{productName}} betreibt.
- Gib dein richtiges Geburtsdatum an, wenn du Mitglied wirst. Stellt sich heraus, dass es falsch ist, schließen wir das Konto.
- Was du schreibst, bleibt deins. Du gibst uns eine eng begrenzte, kostenlose Erlaubnis, es zu zeigen, und sie endet, wenn du es löschst. Wir trainieren damit nie eine KI.
- Gib deinen Geschichten eine ehrliche Altersfreigabe und halte dich an die Community-Richtlinien.
- Ein Mensch liest jede Meldung. Wir können Inhalte ausblenden oder einschränken oder einen rechtswidrigen Teil entfernen, aber wir ändern nie deine Worte, und wir sagen dir immer, warum.
- Du kannst gegen jede Entscheidung Beschwerde einlegen, und du behältst alle Rechte, die dir das Gesetz als Verbraucherin oder Verbraucher gibt.

## Woran wir glauben

Wer etwas schreibt, dem gehört es. Auf {{productName}} können alle schreiben, gelesen werden und über Geschichten reden. Niemand muss dafür sein Werk hergeben, sich verfolgen lassen oder sich unsicher fühlen. Diese Bedingungen sagen, was wir tun, was wir nie tun und worum wir dich bitten.

## 1. Dieser Vertrag

**Kurz gesagt**

- Diese Bedingungen, die Datenschutzerklärung und die Community-Richtlinien sind ein einziger Vertrag.
- Du nimmst sie an, wenn du ein Konto erstellst. Wer nur zu Besuch ist und liest, nimmt die Teile über die Nutzung der Website an.

**Vollständiger Text**

Diese Bedingungen sind der Vertrag zwischen dir und {{operatorName}} („wir“, „uns“), der {{productName}} als Privatperson betreibt. Wenn später ein Unternehmen {{productName}} übernimmt, sagen wir es dir vorher. Der Vertrag geht dann zu denselben Bedingungen auf das Unternehmen über. Unsere Kontaktdaten stehen auf der Seite Kontakt.

Die Datenschutzerklärung und die Community-Richtlinien sind Teil dieses Vertrags. Manche Funktionen haben eigene Regeln, zum Beispiel ein Wettbewerb oder ein Klassenraum. Wir zeigen dir diese Regeln, bevor du die Funktion nutzt. Sie ergänzen diese Bedingungen. Sie nehmen dir nie ein Recht, das dir diese Bedingungen geben.

Wenn du {{productName}} ohne Konto liest, gelten die Abschnitte 6, 7, 8 und 16 auch für dich.

## 2. Wer Mitglied werden kann

**Kurz gesagt**

- Das Mindestalter hängt von dem Land ab, in dem du lebst. Die Liste „Altersgrenzen nach Land“ unter diesen Bedingungen zeigt es.
- Wir fragen nach deinem vollständigen Geburtsdatum. Es muss stimmen. Niemand sonst auf {{productName}} sieht es.
- Im Vereinigten Königreich, in Australien und Brasilien prüft außerdem Didit dein Alter, wenn du Mitglied wirst. Wir behalten nur das Ergebnis.
- Stellt sich heraus, dass dein Geburtsdatum falsch ist, schließen wir das Konto.
- Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst (16 in Rumänien), muss auch ein Elternteil oder eine sorgeberechtigte Person Ja sagen.

**Vollständiger Text**

Alter. Das Mindestalter hängt von dem Land ab, in dem du lebst. „Altersgrenzen nach Land“, unter diesen Bedingungen, führt jede Regel auf, die wir anwenden. Wenn du unter dem Mindestalter bist, kannst du dich nicht registrieren, und wir speichern nichts von dem, was du eingegeben hast. Du kannst es noch einmal versuchen, sobald du alt genug bist.

Dein Land. Wir fragen nicht, in welchem Land du lebst. Wir lesen es aus deiner Verbindung ab, wenn du dein Konto erstellst. Dann wenden wir die Regeln dieses Landes auf dein Konto an. Wenn du umziehst oder wir dein Land falsch erkannt haben, sag es uns über Kontakt.

Verbirg nicht, wo du bist, wenn du dein Konto erstellst, zum Beispiel mit einem VPN. Wenn du es doch tust, wenden wir vielleicht die Regeln des falschen Landes an. Dafür bist du verantwortlich, nicht wir. Du musst dich trotzdem an die Altersregeln des Landes halten, in dem du lebst. Wir können dein Konto schließen, wenn wir feststellen, dass du verborgen hast, wo du warst, mit einem VPN oder auf andere Weise.

Außerhalb des Vereinigten Königreichs, Australien und Brasilien kennen wir dein Alter durch dein Geburtsdatum. Der Schutz für Mitglieder unter 18 in diesen Bedingungen und in den Community-Richtlinien richtet sich nach dem Datum, das du angibst.

Dein Geburtsdatum. Wenn du Mitglied wirst, fragen wir nach deinem vollständigen Geburtsdatum. Wir nutzen es, um die Altersregeln am richtigen Tag anzuwenden. Diese Regeln entscheiden:

- welche Geschichten du sehen kannst;
- wann der Schutz für Mitglieder unter 18 gilt;
- ob ein Elternteil oder eine sorgeberechtigte Person zustimmen muss, wo dein Land das verlangt.

Niemand sonst auf {{productName}} kann dein Geburtsdatum, dein Alter oder das Ergebnis einer Prüfung sehen. Du kannst dein Geburtsdatum nicht selbst ändern. Wenn du dich vertan hast, schreib uns. Wir korrigieren es, sobald wir überzeugt sind, dass das neue Datum stimmt.

Dein Geburtsdatum muss stimmen. Ein falsches Geburtsdatum verstößt gegen diese Bedingungen. Manchmal haben wir gute Gründe anzunehmen, dass ein Datum falsch ist, zum Beispiel wegen:

- einer Meldung;
- etwas, das du gepostet hast;
- etwas, das du uns gesagt hast.

Dann können wir dich um einen Altersnachweis bitten, und ein Mensch aus unserem Team prüft ihn. Während wir prüfen, kannst du nur lesen. Wir schließen das Konto, wenn das Datum falsch war oder wenn du nicht innerhalb von 14 Tagen einen Altersnachweis sendest. Dann gelten die Regeln zur Schließung in Abschnitt 15. Wenn du später einen Nachweis sendest und er zeigt, dass das Datum stimmte, öffnen wir das Konto wieder.

Bist du ein Elternteil oder eine sorgeberechtigte Person? Wenn du glaubst, dass dein Kind mit einem falschen Geburtsdatum Mitglied geworden ist, schreib uns, und wir kümmern uns darum.

Die Altersprüfung im Vereinigten Königreich, Australien und Brasilien. Das Gesetz in diesen Ländern verlangt von Plattformen, das Alter richtig zu prüfen. Wenn du also von dort aus Mitglied wirst, prüft Didit dein Alter bei der Registrierung. Du machst auf der Seite von Didit ein kurzes Selfie. Didit schätzt daraus dein Alter.

Wir behalten nur das Ergebnis (zum Beispiel „18 oder älter“), wie die Prüfung gemacht wurde und wann. Das Foto bekommen wir nie. Bis eine Prüfung bestanden ist, kannst du nur lesen.

Manchmal passt die Schätzung nicht zu dem Geburtsdatum, das du angegeben hast. Wir schließen nie ein Konto allein wegen der Schätzung. Wir öffnen eine Supportanfrage und bitten dich um einen Altersnachweis. Sende das ganze Dokument, keine abgedeckte oder zugeschnittene Kopie. Ein Mensch aus unserem Team prüft es. Die Datenschutzerklärung erklärt das unter „Altersnachweis“.

Wir löschen das Konto, wenn innerhalb von 14 Tagen keine Prüfung bestanden wird und du keinen Altersnachweis gesendet hast. Wenn du auf {{productName}} etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. Wir können die Prüfung in weiteren Ländern einführen, wenn deren Gesetz sie verlangt. Den Mitgliedern dort sagen wir es vorher.

Die 14 Tage für die Altersprüfung beginnen, wenn du Mitglied wirst. Sie beginnen neu, wenn du in ein Land ziehst, dessen Gesetz die Prüfung verlangt, oder wenn wir dich um einen Altersnachweis bitten. Wenn ein Elternteil oder eine sorgeberechtigte Person den Nachweis sendet, warten wir, bis der Link für diese Person abläuft.

Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst. In jedem Land gibt es ein Alter, unter dem auch ein Elternteil oder eine sorgeberechtigte Person Ja sagen muss. Es liegt bei 16 in Rumänien, 13 im Vereinigten Königreich und 14 in Quebec. In jedem Land, das nicht in unserer Tabelle steht, liegt es bei 16.

Du gibst uns die E-Mail-Adresse deines Elternteils oder der sorgeberechtigten Person, und wir senden dieser Person einen Link. Bis sie zustimmt, kannst du nur lesen. Wenn sie Nein sagt oder nicht innerhalb von 14 Tagen antwortet, löschen wir das Konto und seine Daten und sagen es dir. Wenn sie nicht antwortet und du auf {{productName}} etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. Dein Elternteil oder die sorgeberechtigte Person stimmt diesen Bedingungen gemeinsam mit dir zu.

Wer vor dem 12. Dezember 2026 Mitglied geworden ist. Wenn du dich das nächste Mal einloggst, fragen wir nach deinem vollständigen Geburtsdatum. Wir bitten dich auch, deine E-Mail-Adresse zu bestätigen, falls du das noch nicht getan hast. Bis beides erledigt ist, kannst du lesen, aber nicht posten, kommentieren oder Nachrichten schreiben.

Einloggen mit Google, Microsoft oder Discord. Diese Dienste sagen uns nicht, wie alt du bist, deshalb gelten das Geburtsdatum und, wo sie vorgesehen ist, die Altersprüfung trotzdem.

Lehrkräfte. Erwachsene können ein Lehrkraft-Abzeichen beantragen, indem sie eine E-Mail-Adresse einer Schule bestätigen oder einen Nachweis senden, dass sie unterrichten. Unser Team prüft den Nachweis und löscht ihn danach. Mit dem Abzeichen kannst du Klassenräume eröffnen. Es ist keine Überprüfung der Person.

## 3. Dein Konto

**Kurz gesagt**

- Eine Person, ein Konto. Behalte dein Passwort für dich.
- Sag uns sofort Bescheid, wenn jemand anderes hineinkommt.
- Konten unseres Teams sind getrennt und können nicht als Mitgliedskonten genutzt werden.

**Vollständiger Text**

Dein Konto ist nur für dich. Teile es nicht, verkaufe es nicht und lass niemand anderen es nutzen. Nutze eine E-Mail-Adresse, auf die du Zugriff hast, denn damit schützen wir dein Konto. Wenn du den Zugriff auf diese Adresse verlierst, können wir dir das Konto vielleicht nicht zurückgeben.

Schütze dein Passwort und nutze ein anderes als bei deinen übrigen Konten. Wenn du glaubst, dass jemand anderes hineingekommen ist, ändere dein Passwort, logge dich in den Einstellungen überall aus und sag uns Bescheid. Wir machen dich nicht für das verantwortlich, was jemand getan hat, nachdem du uns davon erzählt hast.

Du wählst einen Benutzernamen und kannst ein Pseudonym hinzufügen. Beide müssen den Community-Richtlinien folgen und dürfen nicht vorgeben, jemand anderes zu sein, auch nicht unser Team. Benutzernamen, die auf _{{productName}} enden, gehören unserem Team. Dein Pseudonym kannst du einmal in 30 Tagen ändern.

Du darfst ein Konto haben. Wenn wir ein Konto von dir wegen eines Regelverstoßes geschlossen haben, darfst du kein anderes eröffnen, solange der Ausschluss dauert, außer wir stimmen schriftlich zu. Abschnitt 15 sagt, wie lange ein Ausschluss dauert.

## 4. Was du schreibst, bleibt deins

**Kurz gesagt**

- Du behältst alle Rechte an dem, was du schreibst.
- Du gibst uns eine eng begrenzte, kostenlose Erlaubnis, es zu speichern und den Lesenden zu zeigen, die deine Einstellungen zulassen. Sie endet, wenn du das Werk löschst.
- Wir verkaufen oder bearbeiten dein Werk nie. Wir trainieren damit nie eine KI, und wir lassen es auch niemand anderen tun.

**Vollständiger Text**

Dir gehört, was du schreibst. Du behältst das Urheberrecht an deinen Geschichten, Gedichten, Theaterstücken, Essays, Kommentaren, Beiträgen und Bildern. Du behältst auch deine Urheberpersönlichkeitsrechte an deinem Werk. Du bestimmst, welchen Namen dein Werk trägt, und dein Werk bleibt ganz.

Die Erlaubnis, die du uns gibst. Wenn du auf {{productName}} etwas speicherst oder veröffentlichst, gibst du uns eine Lizenz zu diesen Bedingungen:

- Was sie umfasst. Wir dürfen dein Werk speichern und den Lesenden zeigen, die deine Einstellungen zulassen. Wir dürfen es auf der Website von {{productName}} zeigen und, sobald es sie gibt, in den Apps von {{productName}}. Wir dürfen es nur so weit kopieren, wie der Betrieb von {{productName}} es erfordert. Das heißt: unsere Datenbank, unsere Sicherungskopien und kurzlebige Caches (vorübergehende Kopien, mit denen Seiten schneller laden).
- Die technischen Fassungen, die dafür nötig sind. Wir dürfen die Größe von Bildern ändern und Text an verschiedene Bildschirme anpassen. Wir dürfen die Karte deiner Geschichte (Cover, Titel, Klappentext und Pseudonym) in Regalen, in Listen und in Linkvorschauen zeigen. Wir dürfen Suchmaschinen sehen lassen, was deine Einstellungen und dein Alter erlauben. Wir dürfen dein Werk in die Exportdateien aufnehmen, die du anforderst.
- Was sie nie umfasst. Wir dürfen dein Werk nicht verkaufen, nicht drucken und kein E-Book daraus machen. Wir dürfen es nicht übersetzen, bearbeiten oder redigieren. Es gibt eine Ausnahme. Wenn dein Werk gemeldet wird und unser Moderationsteam die Sprache nicht lesen kann, darf eine Maschine es für das Team übersetzen, nur damit es über die Meldung entscheiden kann. Wir dürfen es nicht für Werbung außerhalb von {{productName}} nutzen. Wir dürfen es niemandem für eigene Zwecke geben. Wir dürfen damit keine KI trainieren oder verbessern und es auch niemand anderem erlauben. Wenn wir je etwas davon möchten, fragen wir dich vorher, gesondert und schriftlich.
- Nicht ausschließlich, weltweit und kostenlos. Nicht ausschließlich heißt, dass du dein Werk überall sonst veröffentlichen kannst. Weltweit heißt, dass Lesende es überall sehen können, wo {{productName}} geöffnet ist. Kostenlos heißt, dass keine Seite der anderen etwas für die Lizenz zahlt.
- Unternehmen, die uns helfen. Einige Unternehmen hosten und betreiben {{productName}} für uns, und die Datenschutzerklärung führt sie auf. Sie dürfen mit deinem Werk nur umgehen, um diese Aufgabe für uns zu erledigen.
- Wie lange sie dauert. Sie endet, wenn du das Werk löschst oder wenn das Werk mit deinem Konto gelöscht wird. Kopien können bis zu 7 Tage in Caches und bis zu 30 Tage in Sicherungskopien bleiben. Nur in zwei Fällen behalten wir eine Kopie länger. Entweder verlangt es das Gesetz, oder wir brauchen sie für eine offene Meldung, ein Gerichtsverfahren oder die Anordnung einer Behörde. Dann behalten wir sie nur, solange das dauert.
- Wer sie hält: der auf der Seite Kontakt genannte Betreiber. Wenn später ein Unternehmen {{productName}} übernimmt, geht die Lizenz zu denselben Bedingungen auf dieses Unternehmen über.

KI und automatisches Auslesen. Wir behalten uns die Rechte an den Texten der Mitglieder gegenüber Text- und Data-Mining vor. Text- und Data-Mining heißt, große Mengen Text mit Software auszuwerten. Wir erklären das in der maschinenlesbaren Form, die das EU-Recht anerkennt, damit auch Software es lesen kann.

Der Text der Geschichten von Mitgliedern (ihre Kapitel) ist für jeden KI-Crawler gesperrt, den wir kennen. Er wird nie zum Training von KI genutzt. Jedes Unternehmen, das für uns mit deinem Werk umgeht, ist vertraglich verpflichtet, damit keine KI zu trainieren.

Suchmaschinen und KI-Tools können die Titelseite einer Geschichte und die Profile erwachsener Mitglieder öffnen, damit man sie finden kann. Die Titelseite zeigt den Titel, das Pseudonym der Person, die schreibt, den Klappentext und die Schlagwörter. Suchmaschinen und KI-Suchdienste können auch den Text der meisten gemeinfreien Klassiker lesen.

Beiträge in Foren. Wenn du dein Konto löschst, bleiben deine Beiträge in den Foren, damit Gespräche verständlich bleiben. Sie stehen dann unter „Gelöschtes Konto“. Die Lizenz für diese Beiträge gilt, solange sie stehen bleiben. Lösche einen Beitrag, bevor du gehst, wenn er verschwinden soll, oder bitte uns, deine persönlichen Angaben daraus zu entfernen.

Deine Kopie. Du kannst deine Geschichten jederzeit in den Einstellungen als Word-Dateien herunterladen. Behalte eine eigene Kopie von allem, was dir wichtig ist.

Kopierschutz. Wir schalten bei Kapiteltexten den Rechtsklick und das Kopieren aus. Das macht das Kopieren schwerer, kann es aber nicht verhindern: Screenshots gehen trotzdem.

## 5. Was du postest

**Kurz gesagt**

- Poste nur, was du selbst geschrieben hast oder teilen darfst.
- Gib jeder Geschichte eine ehrliche Altersfreigabe: „Für alle“, „Junge Erwachsene“ oder „Erwachsene“.
- Kennzeichne Fanfiction, Parodie und Hilfe durch KI.
- Eine Altersfreigabe macht verbotene Inhalte nie erlaubt.

**Vollständiger Text**

Du bist für alles verantwortlich, was du veröffentlichst, postest, kommentierst, hochlädst oder sendest.

Dein eigenes Werk. Poste nur Werke, die du geschrieben hast oder die du teilen darfst. Gemeinfreie Werke sind in Ordnung, wenn du es dazuschreibst. Kurze Zitate sind für Rezension, Kritik, Kommentar oder Parodie in Ordnung, wenn du die Autorin oder den Autor und die Quelle nennst. Texte von anderen zu kopieren und als eigene auszugeben ist Plagiat, und wir entfernen es.

Fanfiction. Du kannst Fanfiction, Parodien und andere Werke posten, die auf der Welt einer anderen Person aufbauen, wenn du dich an diese Regeln hältst:

- du hast den Text selbst geschrieben;
- er wird nicht verkauft;
- er kopiert keine langen Passagen aus dem Original;
- du kennzeichnest ihn beim Veröffentlichen.

Wenn uns jemand, dem die Rechte gehören, sagt, dass ein Fanwerk diese Rechte verletzt, gehen wir nach Abschnitt 7 vor.

Reale Menschen. Du darfst Fiktion über reale Personen des öffentlichen Lebens schreiben, wenn du sie deutlich als Fiktion kennzeichnest. Du darfst nicht:

- sexuelle Inhalte über irgendeine reale Person schreiben;
- private Angaben über reale Menschen in eine Geschichte setzen;
- Fiktion nutzen, um eine Privatperson zu belästigen, zu bedrohen oder zu verspotten.

Altersfreigaben. Gib jeder Geschichte die Freigabe „Für alle“, „Junge Erwachsene“ oder „Erwachsene“, nach ihrer stärksten Stelle. Das „i“ neben jeder Freigabe sagt, für wen sie ist, und die Community-Richtlinien sagen es auch. Wer zum Lesen zu jung für eine Freigabe ist, kann die Geschichte weder finden noch öffnen, und wer zum Schreiben zu jung dafür ist, kann nicht mit ihr veröffentlichen. Deshalb können nur Mitglieder ab 18 Geschichten mit der Freigabe Erwachsene lesen oder veröffentlichen. Wenn wir eine Freigabe für zu niedrig halten, setzen wir sie herauf und sagen dir, warum. Wir setzen nie eine Freigabe herab, die du gewählt hast. Eine Freigabe erlaubt nie etwas, das die Community-Richtlinien verbieten.

Schreiben mit KI. Wähle beim Veröffentlichen „Keine KI“, „KI für Ideen oder die Gliederung“ oder „Teilweise von KI geschrieben“. Manchmal melden mehrere Lesende, dass eine KI eine Geschichte geschrieben hat und das nicht angegeben ist. Wenn unser Moderationsteam das bestätigt, bekommt die Geschichte die Kennzeichnung „Von KI geschrieben, nicht angegeben“ und du bekommst eine Warnung. Wir entscheiden nie nach den Werten von KI-Detektoren, weil sie oft falsch liegen.

Bilder. Du kannst jedes Bild hochladen, das keine reale Person und nie Nacktheit oder etwas Sexuelles zeigt. Das gilt auch für Geschichten mit der Freigabe Erwachsene. Wir können Bilder beim Hochladen prüfen, und ein Mensch sieht sich jedes gemeldete Bild an. Wenn ein Bild einen Menschen unter 18 auf sexuelle Weise zeigt, entfernen wir es sofort und schließen das Konto. Wir melden es außerdem, wo das Gesetz es verlangt.

## 6. Was auf {{productName}} niemand tun darf

**Kurz gesagt**

- Kein Verstoß gegen das Gesetz, die Community-Richtlinien oder die Rechte anderer.
- Keine Bots, kein automatisches Auslesen, keine falschen Konten, keine falschen Aufrufe und kein Umgehen unserer Grenzen.
- Keine falschen Meldungen.

**Vollständiger Text**

Ob mit oder ohne Konto, du darfst nicht:

- etwas Rechtswidriges posten oder senden, oder etwas, das die Community-Richtlinien verbieten;
- vorgeben, jemand anderes zu sein, auch nicht unser Team;
- Spam oder Kettennachrichten senden, massenhaft anderen folgen oder außerhalb der Stellen werben, an denen wir es erlauben;
- Aufrufe, Likes, Follower oder Ränge mit Bots, zusätzlichen Konten oder Tauschgeschäften hochtreiben;
- Inhalte von {{productName}} automatisiert kopieren, auslesen, durchsuchen oder herunterladen (Suchmaschinen dürfen durchsuchen, was unsere Einstellungen erlauben);
- Inhalte von {{productName}} nutzen, um einen Datensatz aufzubauen oder eine KI zu trainieren;
- unsere Altersregeln, Schutzfunktionen, Blockierungen, Mengengrenzen oder eine vorübergehende Kontosperrung umgehen;
- ein neues Konto eröffnen, solange ein Ausschluss gegen dich dauert;
- {{productName}} beschädigen, überlasten, ausforschen oder angreifen;
- versuchen, an Daten zu kommen, die du nicht sehen darfst;
- Meldungen machen, von denen du weißt, dass sie falsch sind, oder dieselbe Sache immer wieder melden, um jemanden zu belästigen.

Wenn du falsche oder wiederholte Meldungen machst, können wir deine Meldungen eine Zeit lang nicht mehr bearbeiten. Wir sagen dir, warum. Wenn du eine Sicherheitslücke findest, sag es uns über die Kontaktadresse.

## 7. Hinweise zu Urheberrecht und Plagiat

**Kurz gesagt**

- Wenn jemand dein Werk ohne Erlaubnis gepostet hat, sag es uns über das Meldeformular.
- Die Person, die es gepostet hat, kann antworten. Wir entscheiden nach den Tatsachen und sagen es euch beiden.
- Drei bestätigte Urheberrechtsverstöße führen dazu, dass ein Konto geschlossen wird.

**Vollständiger Text**

Wenn du glaubst, dass etwas auf {{productName}} dein Urheberrecht oder ein anderes Recht verletzt, nutze das Meldeformular. Wähle „Aus einem veröffentlichten Werk kopiert“, wenn der Text aus einem Buch oder Artikel stammt. Wähle „Urheberrecht“ für jede andere Kopie deines Werks und „Anderer Grund“ für jedes andere Recht. Sag uns:

- wer du bist;
- welches Werk deins ist;
- wo die Kopie auf {{productName}} steht;
- warum du glaubst, dass sie deine Rechte verletzt.

Wir können dich um einen Nachweis bitten.

Wir sagen der Person, die den Text gepostet hat, was gemeldet wurde, und sie kann antworten. Wenn der Hinweis klar und gut begründet ist, entfernen wir die Kopie oder blenden sie aus. Wir senden dieser Person eine Begründung. Das ist eine Nachricht, die sagt, was wir getan haben und warum (Abschnitt 8). Wenn sie zeigt, dass der Hinweis falsch war, stellen wir das Werk wieder her und sagen es euch beiden.

Jeder bestätigte Urheberrechtsverstoß ist eine Verwarnung. Eine Verwarnung gilt 12 Monate. Ein Konto mit drei gültigen Verwarnungen wird geschlossen. Ein einzelner schwerer Fall, zum Beispiel das Hochladen eines ganzen veröffentlichten Buchs, kann sofort zur Schließung führen. Eine Verwarnung wird gestrichen, wenn deine Antwort auf die Meldung oder deine Beschwerde Erfolg hat.

## 8. Wie die Moderation funktioniert

**Kurz gesagt**

- Ein Mensch liest jede Meldung. Die schwersten kommen zuerst.
- Jeder Verstoß kann sofort zur Schließung eines Kontos führen. Ein Verstoß gegen das Gesetz oder die Sicherheitsregeln führt immer dazu.
- Bei den Community-Richtlinien warnen wir normalerweise zuerst. Nach drei Verwarnungen schließt der nächste Verstoß das Konto.
- Wir bearbeiten nie deine Worte, und du erfährst immer, warum.

**Vollständiger Text**

Unser eigenes Team moderiert {{productName}}, auf Rumänisch und Englisch. Wir nutzen keine externen Moderationsfirmen. Wir durchsuchen deine Texte nicht automatisch. Wir handeln auf Meldungen hin. Wenn unser Moderationsteam die Sprache einer Meldung nicht lesen kann, darf eine Maschine sie für das Team übersetzen. Es entscheidet immer ein Mensch. Alle können eine Geschichte, ein Kapitel, einen Kommentar, ein Profil, einen Raum, einen Thread, einen Beitrag, ein Bild oder eine Nachricht melden, mit oder ohne Konto. Zuerst kümmern wir uns um alles, was ein Kind gefährden könnte.

Was wir tun können. Wenn etwas gegen das Gesetz, diese Bedingungen oder die Community-Richtlinien verstößt, können wir:

- eine Geschichte, ein Kapitel oder einen Beitrag ausblenden oder einschränken, wer sie sehen kann;
- die Einstellungen ändern: wo sie gelesen werden kann, ob Kommentare an sind, ihre Altersfreigabe (nur heraufsetzen) und ihre Kennzeichnungen;
- ihre Angaben korrigieren: Kategorie, Schlagwörter oder Sprache;
- einen rechtswidrigen Teil oder persönliche Angaben über jemanden entfernen. Wir schneiden genau diese Stelle heraus und lassen eine sichtbare Markierung „[Vom Moderationsteam entfernt]“ stehen;
- ein Cover ausblenden (stattdessen erscheint ein automatisches Cover) oder einen Titel auf öffentlichen Seiten ausblenden, bis du ihn änderst;
- einer Geschichte, bei der wir das Kopieren bestätigt haben, einen Hinweis hinzufügen oder sie entfernen;
- dich warnen, eine Zeit lang einschränken, was du tun kannst, dein Konto vorübergehend sperren oder schließen.

Wie wir auswählen. Ein Verstoß gegen diese Bedingungen oder die Community-Richtlinien kann dazu führen, dass dein Konto sofort geschlossen wird, ohne Warnung vorher. Was wir normalerweise tun, hängt davon ab, gegen welche Art von Regel du verstoßen hast.

Sofort geschlossen. Einige Regeln sorgen dafür, dass {{productName}} rechtmäßig und sicher bleibt. Wenn du gegen das Gesetz oder eine dieser Regeln verstößt, schließen wir das Konto sofort, ohne Warnung. Das betrifft:

- Schaden an einem Kind oder Grooming;
- terroristische Inhalte;
- echte Androhungen von Gewalt;
- das Teilen intimer Bilder einer Person;
- die Angabe eines falschen Geburtsdatums;
- das Verbergen, wo du bist, wenn du Mitglied wirst, zum Beispiel mit einem VPN;
- das Umgehen einer Altersprüfung, der Einwilligung eines Elternteils oder einer sorgeberechtigten Person oder eines Ausschlusses;
- das Nutzen des Kontos oder der Identität einer anderen Person;
- das Kaufen oder Verkaufen von Konten.

Wenn wir vorher etwas prüfen müssen, zum Beispiel eine Übersetzung, sperren wir das Konto vorübergehend, bis wir es geprüft haben.

Wir können auch die Polizei informieren.

Erst Warnungen. In den Community-Richtlinien geht es darum, wie wir miteinander umgehen, um Altersfreigaben und Kennzeichnungen, um Spam und um Fairness. Wenn du gegen eine dieser Regeln verstößt, versuchen wir zuerst zu verstehen, was passiert ist. Normalerweise gehen wir Schritt für Schritt vor. Jeder Schritt ist eine Verwarnung, und eine Verwarnung bleibt 12 Monate beim Konto:

1. Erste Verwarnung: Wir warnen dich und erklären, was du ändern sollst.
1. Zweite Verwarnung: Wir warnen dich und schränken dein Konto für 7 Tage ein. Du kannst dann zum Beispiel keine Kommentare oder Nachrichten schreiben.
1. Dritte Verwarnung: Wir warnen dich und sperren dein Konto vorübergehend für 30 Tage.
1. Nach drei Verwarnungen schließt der nächste Verstoß das Konto.

Ein schwerer Verstoß kann Schritte überspringen.

Was wir nie tun. Unser Team bearbeitet nie deine Worte, auch nicht, wenn du darum bittest. Wir schreiben nie einen neuen Titel für dich.

Du hörst immer von uns. Wir halten jeden Schritt fest. Wir können jeden Schritt rückgängig machen, außer einem: Wenn wir ein Bild löschen, das sexuellen Missbrauch von Kindern zeigt, ist es für immer weg. Wenn wir etwas entfernen oder einschränken oder dein Konto einschränken, bekommst du eine Begründung. Sie sagt dir:

- was wir getan haben;
- die Tatsachen;
- ob ein automatisches Werkzeug beteiligt war;
- auf welche Regel oder welches Gesetz wir uns gestützt haben;
- wie du die Entscheidung anfechten kannst.

Wir dürfen es dir nur dann später sagen, wenn das Gesetz es verlangt, zum Beispiel während einer polizeilichen Ermittlung.

Private Nachrichten sind nicht Ende-zu-Ende-verschlüsselt, das heißt, wir können sie technisch lesen. Wir brauchen das, um gemeldete Nachrichten zu prüfen. Unser Team liest eine private Nachricht nur, wenn sie Teil einer Meldung ist oder das Gesetz es verlangt.

Räume. Wer einen Raum leitet, kümmert sich um diesen Raum, zusammen mit den Moderatorinnen und Moderatoren, die diese Person auswählt, und Lehrkräfte moderieren ihre Klassenräume. Unser Moderationsteam kann in jedem Raum handeln, und seine Entscheidung geht vor.

Behörden. Eine Anordnung, terroristische Inhalte zu entfernen, führen wir innerhalb einer Stunde aus. Wenn wir erfahren, dass das Leben oder die Sicherheit eines Menschen in Gefahr ist, können wir die Polizei oder die Rettungsdienste informieren.

## 9. Beschwerden

**Kurz gesagt**

- Du kannst uns innerhalb von sechs Monaten bitten, es noch einmal anzusehen.
- Wenn du dann immer noch anderer Meinung bist, kannst du zu einer zertifizierten Stelle für außergerichtliche Streitbeilegung oder vor Gericht gehen.

**Vollständiger Text**

Du kannst gegen jede Entscheidung über deine Inhalte oder dein Konto Beschwerde einlegen. Wer etwas gemeldet hat, kann auch gegen unsere Entscheidung über diese Meldung Beschwerde einlegen. Du hast sechs Monate Zeit. Nutze den Link in unserer Nachricht oder die Einstellungen. Wo es möglich ist, sieht sich jemand aus dem Moderationsteam die Sache an, der die erste Entscheidung nicht getroffen hat. Wir sagen dir das Ergebnis und den Grund. Wenn wir falsch lagen, machen wir den Schritt rückgängig.

Wenn du in der EU bist, kannst du den Streit auch vor eine Stelle für außergerichtliche Streitbeilegung bringen, die nach dem Gesetz über digitale Dienste zertifiziert ist. Wir wirken nach Treu und Glauben mit. Du kannst jederzeit vor Gericht gehen.

## 10. Wie wir ordnen und empfehlen

**Kurz gesagt**

- Regale nutzen die Aufrufe, Likes, Kommentare, geteilten Links und beendeten Kapitel aller.
- Ein Regal, „Weil du gelesen hast“, nutzt die Geschichten, die du beendet hast. Du kannst es ausschalten.
- Sponsoren können nie eine Geschichte in einer Liste nach oben bringen.

**Vollständiger Text**

Die Seite Lesen mischt Regale wie Beliebt, Neu, Abgeschlossen und Neu und im Kommen, damit man neue Schreibende genauso findet wie beliebte. Der Platz einer Geschichte unter Beliebt ergibt sich aus Aufrufen, Likes, Kommentaren, geteilten Links und daraus, wie viele Lesende ihre Kapitel beenden. Was vor Kurzem passiert ist, zählt mehr. Private Negativstimmen nutzen wir nie. Unser Team wählt „Diese Woche empfohlen“ aus.

Nur ein Regal beruht darauf, was du liest. „Weil du gelesen hast“ schlägt Geschichten vor, die auf den von dir beendeten beruhen. Es ist am Anfang für Erwachsene an und für alle unter 18 aus. Du kannst es unter Einstellungen › Privatsphäre aus- oder einschalten. „Ähnliche Geschichten“ nutzt nur Summen dessen, was viele Lesende beendet haben, ohne Namen. Die Kategorien und Schlagwörter, die du auswählst, bestimmen, welche Regale du zuerst siehst, und du kannst sie in den Einstellungen ändern. Du siehst nur Geschichten, die für dein Alter freigegeben sind. Die Seite „So entsteht die Reihenfolge“ führt jedes Signal in einfachen Worten auf.

## 11. Anzeigen und Sponsoren

**Kurz gesagt**

- Auf {{productName}} gibt es heute keine Anzeigen.
- Wenn wir welche einführen, kennzeichnen wir sie und personalisieren sie nie. Sie stehen nie in einer Geschichte. Vorher aktualisieren wir diese Bedingungen.

**Vollständiger Text**

Auf {{productName}} gibt es heute keine Anzeigen und keine gesponserten Inhalte. Wenn wir Anzeigen einführen:

- kennzeichnen wir sie mit „Anzeige“;
- wählen wir sie nur nach der Seite auf dem Bildschirm aus, nie nach irgendetwas über dich;
- zeigen wir sie nie im Text einer Geschichte oder in Klassenräumen;
- zeigen wir sie nie auf Seiten zu Registrierung, Sicherheit, Recht und Hilfe;
- aktualisieren wir diese Bedingungen und sagen es dir, bevor es losgeht.

Sponsoren werden nie mitbestimmen, was wir veröffentlichen, wie wir es ordnen oder was wir entfernen.

## 12. Tarife und kostenloses Pro

**Kurz gesagt**

- {{productName}} ist kostenlos. Pro ist für frühe Mitglieder eine Zeit lang kostenlos.
- Aus kostenlosem Pro wird nie von selbst ein bezahlter Tarif.
- Wir nehmen noch keine Zahlungen an.

**Vollständiger Text**

Wie lange du Pro kostenlos bekommst, hängt davon ab, wie du Mitglied geworden bist:

- wenn du über einen Einladungslink Mitglied geworden bist: 24 Monate ab dem Tag, an dem du Mitglied geworden bist;
- wenn du bis zum 31. Januar 2027 (rumänische Zeit) Mitglied wirst: 12 Monate;
- wenn beides zutrifft: der längere Zeitraum.

Kostenloses Pro kostet nichts, und wir fragen nie nach deiner Karte. Es wird nie von selbst zu einem bezahlten Tarif. Wenn es endet, geht dein Konto zum kostenlosen Tarif zurück, außer du wählst selbst einen bezahlten Tarif. Wir zeigen auf {{productName}}, was Pro enthält. Wir sagen es dir mindestens 30 Tage, bevor dein kostenloses Pro endet.

Heute nehmen wir keine Zahlungen an. Bis es so weit ist, bekommt jedes Mitglied jede Premium-Funktion kostenlos. Premium ist das, was {{productName}} zu der jeweiligen Zeit als Premium beschreibt. Bevor wir Zahlungen annehmen, fügen wir die Bedingungen für bezahlte Tarife hinzu und sagen es dir vorher. Sie werden dein Recht enthalten, innerhalb von 14 Tagen zu widerrufen, wo das Gesetz es dir gibt.

## 13. Andere Dienste und Links

Links in Geschichten und Beiträgen führen zu Seiten, über die wir keine Kontrolle haben.

## 14. Wenn sich diese Bedingungen ändern

**Kurz gesagt**

- Eine wichtige Änderung kündigen wir mindestens 30 Tage vorher an, und du nimmst sie an, bevor du wieder postest.
- Eine Änderung gilt nie für die Vergangenheit.

**Vollständiger Text**

Wir ändern diese Bedingungen nur aus gutem Grund:

- eine Änderung des Gesetzes oder eine Anordnung einer Behörde;
- eine neue oder entfernte Funktion;
- eine Änderung daran, wie wir {{productName}} betreiben, zum Beispiel wenn ein Unternehmen es übernimmt;
- Missbrauch oder ein Sicherheitsrisiko, mit dem wir umgehen müssen;
- um die Bedingungen klarer zu machen.

Bei einer wichtigen Änderung sagen wir dir auf {{productName}} und per E-Mail, was sich geändert hat und warum. Wir kündigen sie mindestens 30 Tage vorher an, außer das Gesetz oder ein Sicherheitsrisiko verlangt es früher. Du kannst weiter lesen, aber du nimmst die neue Fassung an, bevor du wieder postest. Wenn du sie nicht annehmen möchtest, kannst du deine Daten herunterladen und dein Konto löschen.

Eine Änderung gilt nie für Dinge, die vor ihr passiert sind. Ein korrigierter Tippfehler oder eine klarere Formulierung, die nichts an der Bedeutung ändert, gilt ab dem Tag, an dem wir sie veröffentlichen.

Du kannst diese Bedingungen in jeder Sprache lesen, die {{productName}} anbietet. Alle Fassungen sind gleich gültig. Wenn sie sich je unterscheiden, gilt die für dich günstigere. Wenn eine Kurzfassung und der vollständige Text einander zu widersprechen scheinen, gilt der vollständige Text, und wir korrigieren die Kurzfassung.

## 15. Gehen, vorübergehende Sperrung und Schließung

**Kurz gesagt**

- Du kannst dein Konto jederzeit löschen und hast 14 Tage, um es dir anders zu überlegen.
- Wir können ein Konto, das gegen die Regeln verstößt (Abschnitt 8), vorübergehend sperren oder schließen, und wir sagen dir, warum.
- Ungenutzte Konten werden nach 5 Jahren geschlossen.

**Vollständiger Text**

Gehen. Du kannst dein Konto jederzeit in den Einstellungen löschen. Wir schalten es sofort ab und löschen es nach 14 Tagen endgültig. Bis dahin kannst du es dir anders überlegen. Sicherungskopien, die es noch enthalten, werden innerhalb von 30 Tagen danach überschrieben. Deine Geschichten, Kapitel und Kommentare löschen wir mit dem Konto. Deine Beiträge in den Foren bleiben unter „Gelöschtes Konto“ stehen. Lade vorher deine Daten und Geschichten herunter, wenn du sie behalten möchtest.

Vorübergehende Sperrung. Während dein Konto vorübergehend gesperrt ist, kannst du dich weiter einloggen, lesen, Beschwerde einlegen und deine Daten herunterladen. Du kannst nicht posten, kommentieren oder Nachrichten schreiben. Wir sagen dir, wie lange das dauert.

Schließung. Wenn wir dein Konto wegen eines Regelverstoßes schließen, bleibt es geschlossen. Du darfst kein anderes eröffnen, solange der Ausschluss dauert. Wir sperren die E-Mail-Adresse, die du genutzt hast. Wir können jedes neue Konto schließen, von dem wir vernünftigerweise annehmen, dass es deins ist. Bevor wir ein Konto schließen, sagen wir es dir und geben dir die Möglichkeit zu antworten. Das tun wir nicht, wenn der Schaden schwer ist oder das Gesetz es uns nicht erlaubt.

Wie lange ein Ausschluss dauert. Ein Ausschluss dauert 3 Jahre. Die 3 Jahre beginnen an dem Tag, an dem wir das Konto schließen. Wenn du Beschwerde einlegst, beginnen sie an dem Tag, an dem wir über die Beschwerde entscheiden. Wenn wir das Konto wegen eines sexuellen Bildes von einem Kind geschlossen haben, darfst du nie wieder eins eröffnen. Wenn wir es nur geschlossen haben, weil du keinen Altersnachweis gesendet hast, dauert der Ausschluss 12 Monate. Wenn du unter 18 warst, als wir dich ausgeschlossen haben, kannst du uns bitten, den Ausschluss früher zu beenden. Ein Mensch entscheidet und sagt dir, warum.

Eine Kopie deiner Daten. Wenn wir dein Konto schließen, senden wir dir per E-Mail einen Link zu einer Kopie deiner Daten, mit deinen Geschichten darin. Du musst nicht darum bitten. Von dem, was du erstellt hast, lassen wir nur weg, was rechtswidrig wäre weiterzugeben. Wir sagen dir, was wir weggelassen haben und warum. In der Kopie fehlen auch Angaben über andere Personen, unsere internen Notizen und einige Daten zu Sicherheit und Schutz. Sie fehlen in jedem Datendownload. Wenn das Gesetz oder eine polizeiliche Ermittlung uns warten lässt, senden wir die Kopie später. Wenn du deine E-Mail-Adresse nie bestätigt hast, schreib uns von dieser Adresse, und wir senden dir den Link. Der Link funktioniert bis zu 7 Tage. Wenn er nicht mehr funktioniert, bitte uns um einen neuen.

Was wir löschen. Wir löschen die Geschichten und alles andere im geschlossenen Konto 12 Monate nach Beginn des Ausschlusses. 30 Tage vorher senden wir dir eine E-Mail. In zwei Fällen löschen wir früher, nämlich 30 Tage, nachdem wir das Konto geschlossen haben. Entweder haben wir gute Gründe anzunehmen, dass du unter dem Mindestalter deines Landes bist, oder ein Elternteil oder eine sorgeberechtigte Person muss zustimmen und hat es nicht getan. Wir senden dir die Kopie vorher. Du kannst uns bitten, früher zu löschen. Dann senden wir dir zuerst die Kopie und löschen innerhalb eines Monats nach deiner Bitte. Solange eine Beschwerde, ein Fall oder die Anordnung einer Behörde offen ist, warten wir mit den Inhalten, um die es dabei geht. Was wir gelöscht haben, können wir nicht zurückholen, auch wenn deine Beschwerde Erfolg hat. Die Datenschutzerklärung sagt, was wir behalten.

Konten, die niemand nutzt. Wenn sich 5 Jahre lang niemand in ein Konto einloggt, schließen wir es und löschen es. Vorher senden wir die E-Mails, die in der Datenschutzerklärung beschrieben sind. Danach bewahren wir seine Geschichten, Kapitel und den Story Atlas (keine Bilder) 5 weitere Jahre in einem privaten Archiv auf. Niemand liest das Archiv. Um die Geschichten zurückzubekommen, eröffne ein neues Konto mit derselben E-Mail-Adresse und weise nach, dass das alte deins war. Wenn du dein Konto selbst löschst, archivieren wir nichts.

Wenn wir {{productName}} schließen, sagen wir es dir mindestens 60 Tage vorher, damit du deine Daten und Geschichten herunterladen kannst.

Wenn ein Mitglied stirbt. Ein Familienmitglied oder die Person, die den Nachlass regelt, kann uns schreiben. Wir schließen das Konto und sagen, wo das Gesetz es erlaubt, wie die Geschichten erhalten werden können.

Was nach dem Ende bleibt. Die Abschnitte 4 (für Beiträge in Foren, die stehen bleiben), 7, 9, 16 und 17 gelten nach dem Ende des Vertrags weiter.

## 16. Unsere Verantwortung

**Kurz gesagt**

- Wir arbeiten daran, dass {{productName}} sicher ist und läuft, aber manchmal kann etwas ausfallen.
- Wir sind für Schäden verantwortlich, die wir verursachen, so wie es das Gesetz sagt. Deine Rechte als Verbraucherin oder Verbraucher bleiben.
- Einige Klassiker sind historische Dokumente, die wir nicht gutheißen. Du öffnest sie aus eigener Entscheidung und bist dafür verantwortlich, was du damit tust.

**Vollständiger Text**

Wir arbeiten daran, dass {{productName}} sicher und privat ist und läuft, und halten uns an diese Bedingungen. Wir können nicht versprechen, dass es immer erreichbar oder fehlerfrei ist. Wir können Funktionen ändern oder entfernen. Wenn wir eine entfernen, auf die du dich verlässt, sagen wir es dir rechtzeitig.

Das Gesetz gibt Verbraucherinnen und Verbrauchern eine gesetzliche Gewährleistung für digitale Dienstleistungen, und du behältst sie. Wenn {{productName}} nicht so funktioniert, wie diese Bedingungen es beschreiben, beheben wir das. Du hast außerdem die Rechte, die das Gesetz für diesen Fall vorsieht.

Wir sind für vorhersehbare Schäden verantwortlich, die wir verursachen, wenn wir gegen diese Bedingungen oder das Gesetz verstoßen. Nichts in diesen Bedingungen beschränkt:

- unsere Verantwortung für den Tod oder die Verletzung eines Menschen;
- unsere Verantwortung für Schäden, die vorsätzlich oder grob fahrlässig verursacht wurden;
- irgendein Recht, das du als Verbraucherin oder Verbraucher hast und das wir nach dem Gesetz nicht beschränken dürfen.

Wir sind nicht für das verantwortlich, was andere posten. Wir handeln aber auf Meldungen hin, wie diese Bedingungen es erklären.

Historische Dokumente in der Bibliothek. Einige Klassiker in der Bibliothek sind historische Dokumente, die Ansichten ausdrücken, die wir ablehnen. Ein Beispiel sind extremistische politische Schriften von ganz rechts oder ganz links. Wir stellen sie nur bereit, damit Menschen Geschichte erforschen und verstehen können. Dass wir sie bereitstellen, heißt nicht, dass wir ihnen zustimmen oder sie empfehlen.

- Freigabe Erwachsene: Diese Werke haben die Altersfreigabe Erwachsene.
- Bestätigung nötig: Du musst einen Hinweis bestätigen, bevor du sie liest.
- Rechtliche Grenzen: Sie sind in Ländern ausgeblendet, in denen das Gesetz sie verbietet.
- Deine Verantwortung: Sie zu lesen ist deine Entscheidung, und du bist dafür verantwortlich, was du mit dem Gelesenen tust. Soweit das Gesetz es erlaubt, sind wir nicht für die Ansichten, Entscheidungen oder Handlungen von Lesenden verantwortlich. Wir behalten jede Verantwortung, die wir nach dem Gesetz nicht beschränken dürfen (siehe oben).

## 17. Probleme, das Recht und Gerichte

**Kurz gesagt**

- Sag es zuerst uns. Wir antworten auf Rumänisch oder Englisch.
- Es gilt schwedisches Recht, aber du behältst den Verbraucherschutz des Landes, in dem du lebst, und kannst dort vor Gericht gehen.

**Vollständiger Text**

Wenn etwas schiefgeht, sag es zuerst uns, über Kontakt oder die Kontaktadresse. Bei Entscheidungen über Inhalte oder Konten nutze die Beschwerdewege in Abschnitt 9.

Wenn du nicht zufrieden damit bist, wie wir mit einem Problem umgegangen sind, kannst du dich wenden an:

- die Allmänna reklamationsnämnden (ARN, die schwedische Stelle für Verbraucherstreitigkeiten) oder die Verbraucherstelle, wo du lebst;
- Konsumentverket (die schwedische Verbraucherbehörde) oder die Verbraucherbehörde, wo du lebst, zum Beispiel ANPC in Rumänien;
- PTS (ab dem 1. Januar 2027 Digitaliseringsmyndigheten), die schwedische Behörde, die Online-Plattformen beaufsichtigt, oder den Koordinator für digitale Dienste in deinem eigenen EU-Land, zum Beispiel ANCOM in Rumänien.

Für diese Bedingungen gilt schwedisches Recht. Wo auch immer du lebst, in der EU oder anderswo, behältst du den Schutz der zwingenden Verbrauchergesetze deines Landes. Du kannst dort vor Gericht gehen. Wir verlangen von Verbraucherinnen und Verbrauchern nie, auf das Recht zu verzichten, vor Gericht zu gehen oder sich einer Sammelklage anzuschließen.

Wenn ein Gericht einen Teil dieser Bedingungen für ungültig hält, gilt der Rest weiter. Wenn wir eine Bedingung nicht sofort durchsetzen, können wir es trotzdem später tun.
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
  legal_documents.id, '1.4', 'de', $legal_text$Datenschutzerklärung$legal_text$,
  $legal_text$## Kurz gesagt

- Wir erheben so wenig wie möglich: deine E-Mail-Adresse, deinen Benutzernamen, dein Geburtsdatum und was du selbst posten möchtest.
- Wir nutzen das, um dein Konto zu führen, Menschen zu schützen und das Gesetz einzuhalten. Wir wählen damit nie Anzeigen aus, und wir verfolgen dich nicht.
- Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst (16 in Rumänien), muss auch ein Elternteil oder eine sorgeberechtigte Person zustimmen.
- Einige wenige Unternehmen helfen uns, die meisten in der EU. Jedes davon ist hier genannt.
- Du kannst deine Daten sehen, herunterladen, berichtigen und löschen. Du kannst dich auch bei IMY beschweren, der schwedischen Datenschutzbehörde, oder bei der Behörde, wo du lebst.

## 1. Wer sich um deine Daten kümmert

**Kurz gesagt**

- {{operatorName}}, der Gründer, der {{productName}} betreibt, ist für deine Daten verantwortlich.
- Fragen zu deinen Daten: {{privacyEmail}}.

**Vollständiger Text**

{{productName}} wird von seinem Gründer, {{operatorName}}, als Privatperson betrieben. Wenn später ein Unternehmen übernimmt, sagen wir es dir vorher. Unsere Postanschrift steht auf der Seite Kontakt. Wir sind der „Verantwortliche“ für deine personenbezogenen Daten. Das heißt, wir entscheiden, wie und warum sie genutzt werden, und wir sind dafür verantwortlich, sie zu schützen.

So erreichst du uns zu deinen Daten: {{privacyEmail}} oder Kontakt in den Einstellungen. Du kannst auf Rumänisch oder Englisch schreiben.

Bei unserer Größe müssen wir keine Datenschutzbeauftragte und keinen Datenschutzbeauftragten benennen. Fragen zu deinen Daten gehen an {{privacyEmail}}.

Klassenräume. In einem Klassenraum ist die Schule für die Angaben verantwortlich, die von der Lehrkraft kommen, zum Beispiel Unterrichtsmaterial, Noten und Rückmeldungen. Den Lernenden gehört, was sie schreiben, und für alles andere auf {{productName}} sind wir verantwortlich.

Diese Erklärung kann sich ändern. Bei einer wichtigen Änderung sagen wir es dir auf {{productName}}, bevor sie gilt. Wir bewahren jede frühere Fassung mit ihrem Datum auf. Wenn du eine lesen möchtest, frag uns.

## 2. Was wir erheben

**Kurz gesagt**

- Deine E-Mail-Adresse, dein Passwort, dein Geburtsdatum, deinen Benutzernamen und dein Pseudonym, falls du eins hinzufügst. Dein Passwort speichern wir in einer Form, die niemand lesen kann.
- Was du schreibst, kommentierst und in Nachrichten sendest, und die Bilder, die du hochlädst.
- Im Vereinigten Königreich, in Australien und Brasilien das Ergebnis deiner Altersprüfung bei Didit: bestanden oder nicht. Nie das Foto.
- Dein Land, das wir deiner Verbindung entnehmen, wenn du dein Konto erstellst. Wenn du bis zum 12. Dezember 2026 Mitglied geworden bist, hast du es vielleicht selbst ausgewählt, zusammen mit deiner Provinz oder deinem Bundesstaat. Abschnitt 3 sagt, wofür wir es nutzen.
- Nur in Kanada und den Vereinigten Staaten: deine Provinz oder deinen Bundesstaat, wenn dort eigene Altersregeln gelten. Wir entnehmen das deiner Verbindung, wenn du dein Konto erstellst.

**Vollständiger Text**

Wir erheben so wenig wie möglich. Hier steht alles.

Was du uns gibst:

- Dein Konto: deine E-Mail-Adresse, dein Passwort und dein Geburtsdatum. Das Passwort speichern wir in umgewandelter Form, die niemand lesen kann, auch wir nicht. Nach deinem amtlichen Namen fragen wir nie.
- Pro, wenn du es kostenlos hast: warum du es bekommen hast und wann es endet. Der Grund ist entweder ein Einladungslink oder dass du bis zum 31. Januar 2027 Mitglied geworden bist. Niemand sonst auf {{productName}} sieht das.
- Dein Profil: dein Benutzername, dazu dein Pseudonym und deine Biografie, falls du sie hinzufügst. Den gezeichneten Avatar, den du zusammenstellst, speichern wir als Liste der Dinge, die du ausgewählt hast. Er ist nie ein Foto, und es wird nichts hochgeladen.
- Deine Einstellungen: die Sprache der Oberfläche und wie die Website für dich aussieht (Design, hell oder Nacht, saisonale Designs an oder aus). Wir speichern auch die Kategorien und Schlagwörter, die du magst, und deine Region, falls du eine auswählst.
- Deinen Geburtstagsmonat, falls du einen hinzufügst: nur den Monat, nie den Tag oder das Jahr. Nur du siehst ihn, und wir nutzen ihn nur, um dir einen schönen Geburtstagsmonat zu wünschen. Du kannst ihn jederzeit in den Einstellungen entfernen.
- Was du machst: Geschichten, Kapitel, Entwürfe, Kommentare, Beiträge in Foren, private Nachrichten, Bilder und Zeichnungen. Außerdem die Altersfreigaben und Kennzeichnungen, die du deinen Geschichten gibst.
- Was du tust: Likes, wem du folgst, deine Bibliothek und wo du in einer Geschichte bist, und private Stimmen dagegen (nur unser Team kann diese sehen). Aufrufe zählen wir pro Tag als Summen, nicht als Liste, wer was gelesen hat. Es gibt eine Ausnahme. In einer Klasse, die Punkte nutzt, halten wir fest, welche Kapitel deiner Mitschülerinnen und Mitschüler du geöffnet hast, weil du nur einem Kapitel Punkte geben kannst, das du geöffnet hast. Deine Lehrkraft und die Klasse können diesen Vermerk nicht sehen.
- Deine Schreibtage: wie viele Wörter du deinen Kapiteln an jedem Tag hinzufügst. Wir speichern nur die Anzahl, nie die Wörter selbst. Kein anderes Mitglied kann sie sehen.
- Wenn du uns kontaktierst: Nachrichten an den Support, Meldungen, die du machst, Beschwerden und Datenanfragen.
- Lehrkraft-Abzeichen, falls du eins beantragst: die E-Mail-Adresse deiner Schule oder den Nachweis, den du sendest. Den Nachweis löschen wir, sobald wir ihn geprüft haben.
- Altersnachweis, nur wenn wir dich darum bitten: ein Dokument wie ein Reisepass, ein Personalausweis oder eine Geburtsurkunde. Ein Mensch aus unserem Team nutzt es, um dein Alter zu prüfen, und für nichts anderes. Wir löschen es, sobald wir entscheiden, spätestens innerhalb von 30 Tagen. Wenn du kein Dokument hast, kann ein Elternteil oder eine sorgeberechtigte Person helfen. Dann haben wir die E-Mail-Adresse und den Ausweis dieser Person und deine Geburtsurkunde.

Was wir von anderen bekommen:

- Didit: das Ergebnis deiner Altersprüfung, also „13 oder älter“, „18 oder älter“ oder nicht bestanden. Wir bekommen auch das Datum und die Art der Prüfung (Schätzung anhand eines Selfies oder Prüfung durch einen Menschen). Didit sendet uns nie das Foto. Unser Server liest das geschätzte Alter einmal, um es mit deinem Geburtsdatum zu vergleichen, und speichert es nie.
- Dein Elternteil oder die sorgeberechtigte Person, wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst: die E-Mail-Adresse und die Antwort dieser Person. Wir speichern auch das Datum und die Fassung dieser Erklärung, die sie gesehen hat.
- Google, Microsoft oder Discord, wenn du dich damit einloggst: deine E-Mail-Adresse. Wenn du es erlaubst, bekommen wir auch deinen Namen (von Discord deinen Benutzernamen). Dein Alter sagen sie uns nicht.
- Dein Land: Bei der Registrierung lesen wir es aus deiner Internetverbindung ab und speichern nur den Ländercode. In Kanada und den Vereinigten Staaten lesen wir auch deine Provinz oder deinen Bundesstaat ab. Diesen Code speichern wir nur, wenn dort eigene Altersregeln gelten.
- Deine Zeitzone, zum Beispiel Europe/Stockholm: Wir lesen sie von deinem Gerät ab, wenn du {{productName}} nutzt. Wir speichern nur die letzte. Kein anderes Mitglied kann sie sehen, und die Seiten unseres Teams zeigen sie nicht.
- Deine IP-Adresse (die Nummer, die deine Internetverbindung kennzeichnet): Wenn du ein Konto erstellst, speichern wir die Adresse in umgewandelter Form (als Hash) für 30 Tage, zur Sicherheit. Supabase, das unser Einloggen betreibt, speichert außerdem die vollständige Adresse bei jedem Einloggen, bis du dich auf diesem Gerät ausloggst. Wir nutzen die vollständige Adresse nicht und zeigen sie niemandem, mit einer Ausnahme. Wenn unser Team den Verdacht auf ein sexuelles Bild eines Kindes bestätigt, bewahren wir die IP-Adressen, die wir zu diesem Konto haben, für die Polizei auf. Wenn ein Konto mit einem Ausschluss in den letzten 30 Tagen dieselbe umgewandelte Adresse genutzt hat, sieht sich jemand aus dem Moderationsteam das neue Konto an. Wir sperren deswegen niemanden, weil Schulen und Familien sich Verbindungen teilen.
- Wie die App bei dir funktioniert: Jedes Mal, wenn die App etwas von unseren Servern anfragt, speichern wir einen Vermerk. Er sagt, was für eine Anfrage es war, ob sie funktioniert hat, ihren Fehlercode und wie lange sie gedauert hat. Er sagt auch, auf welcher Seite du warst, die Version der App und, wenn du eingeloggt bist, die ID deines Kontos. Er sagt nie, was du gesendet oder gesehen hast. Nur der Inhaber und die Administration können das einsehen, und wir protokollieren jeden Blick auf die Anfragen einer Person. Wir löschen die Vermerke nach 30 Tagen.
- Andere Menschen: Meldungen über dich oder deine Inhalte und, in einem Klassenraum, was deine Lehrkraft hinzufügt.
- Behörden: Anordnungen und Anfragen, die sie uns senden.
- Unser Team: kurze Notizen, die Teammitglieder füreinander bei deinem Konto hinterlassen. Beispiele sind, was du den Support gefragt hast oder was jemand aus dem Moderationsteam geprüft hat. Notizen enthalten Tatsachen und sind nie öffentlich. Du kannst verlangen, sie zu sehen.

Deine Benutzer-ID. Jedes Konto bekommt eine zufällige, dauerhafte ID, die alles verbindet, was du auf {{productName}} machst. Kein anderes Mitglied sieht sie je. Unser Team kann sie sehen, um das richtige Konto zu finden. Du findest sie in deinen eigenen heruntergeladenen Daten.

Was wir nie erheben:

- deinen amtlichen Namen;
- deinen genauen Standort;
- deine Kontakte;
- irgendein Selfie.

Urkunden zeigen dein Pseudonym oder deinen Benutzernamen. Eine Lehrkraft kann Urkunden der Klasse mit echten Namen drucken. Die Lehrkraft tippt diese Namen beim Drucken ein, und wir speichern sie nicht.

Die einzigen Ausweisdokumente, die wir je haben, sind Altersnachweise, die uns für eine Prüfung durch einen Menschen gesendet werden. Wir löschen sie, sobald wir entscheiden (siehe „Altersnachweis“ weiter unten).

Was du uns geben musst. Um ein Konto zu erstellen, brauchen wir deine E-Mail-Adresse, ein Passwort oder einen Login-Link und dein Geburtsdatum. Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, brauchen wir auch die Zustimmung eines Elternteils oder einer sorgeberechtigten Person. Ohne diese Angaben können wir kein Konto für dich eröffnen. Alles andere entscheidest du.

Altersprüfung im Vereinigten Königreich, Australien und Brasilien. Wenn du aus einem dieser Länder Mitglied wirst, brauchst du auch eine Altersprüfung bei Didit.

## 3. Warum wir sie nutzen

**Kurz gesagt**

- Um dein Konto zu führen und Lesenden zu zeigen, was du machst.
- Um Menschen zu schützen, durch Altersprüfungen, elterliche Einwilligung und Moderation, zu der auch die Prüfung von Bildern gehören kann.
- Wir nutzen deine Daten, um dir den Dienst zu geben, für den du dich registriert hast, weil das Gesetz es verlangt oder um {{productName}} zu schützen. Für einige wenige optionale Extras brauchen wir deine Einwilligung. Jede Nutzung und ihr Grund stehen unten.

**Vollständiger Text**

Das Gesetz sagt, dass wir für jede Art, deine Daten zu nutzen, einen gültigen Grund brauchen, eine „Rechtsgrundlage“. Diese Gründe nutzen wir:

- Vertrag: Wir brauchen die Daten, um dir zu geben, wofür du dich registriert hast.
- Rechtliche Verpflichtung: Ein Gesetz verlangt, dass wir die Daten nutzen.
- Einwilligung: Du, dein Elternteil oder die sorgeberechtigte Person hat Ja gesagt.
- Berechtigtes Interesse: Wir haben einen guten Grund, die Daten zu nutzen, und deine Rechte wiegen nicht schwerer. Du kannst widersprechen.
- Lebenswichtige Interessen: Wir müssen das Leben oder die Sicherheit eines Menschen schützen.

Hier stehen jede Nutzung und ihr Grund.

Dein Konto führen und zeigen, was du machst. Dazu gehört:

- dein Konto zu erstellen und dir kostenloses Pro zu geben, falls du es hast;
- deine Geschichten, Kommentare und Beiträge den Lesenden zu zeigen, die deine Einstellungen zulassen;
- Nachrichten, Benachrichtigungen, deine Bibliothek und deine Einstellungen.

Rechtsgrundlage: der Vertrag zwischen uns. Das sind die Dinge, für die du dich registriert hast, als du die Nutzungsbedingungen angenommen hast (DSGVO Art. 6 Abs. 1 Buchst. b). Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, muss auch ein Elternteil oder eine sorgeberechtigte Person zustimmen.

Dein Geburtsdatum. Wir nutzen es, um die Altersregeln am richtigen Tag anzuwenden. Diese Regeln entscheiden, welche Geschichten du sehen kannst und wann der Schutz für Mitglieder unter 18 gilt. Wo dein Land es verlangt, entscheiden sie auch, ob ein Elternteil oder eine sorgeberechtigte Person zustimmen muss. Wir fragen nach dem ganzen Datum, weil ein Jahr allein uns nicht den genauen Tag sagt, an dem du 13, 16 oder 18 wirst.

Rechtsgrundlage: der Vertrag mit dir (DSGVO Art. 6 Abs. 1 Buchst. b) und unsere rechtlichen Verpflichtungen, Minderjährige zu schützen (DSGVO Art. 6 Abs. 1 Buchst. c; Gesetz über digitale Dienste Art. 28).

Dein Alter prüfen. Das Gesetz verlangt im Vereinigten Königreich, Australien und Brasilien eine richtige Altersprüfung. Wenn du aus einem dieser Länder Mitglied wirst, prüft Didit dein Alter. Wir speichern das Ergebnis, wie die Prüfung gemacht wurde und wann. In anderen Ländern gibt es kein Selfie. Wir nutzen das Geburtsdatum, das du angibst. Wenn wir gute Gründe haben anzunehmen, dass es falsch ist, bitten wir dich um einen Altersnachweis (Nutzungsbedingungen, Abschnitt 2).

Rechtsgrundlage: unsere rechtliche Verpflichtung in diesen Ländern. Für die Schätzung anhand des Selfies ist es deine ausdrückliche Einwilligung auf dem Bildschirm von Didit (DSGVO Art. 9 Abs. 2 Buchst. a).

Altersnachweis. Manchmal müssen wir dein Alter von Hand prüfen. Zum Beispiel passt eine Altersprüfung vielleicht nicht zu dem Geburtsdatum, das du angegeben hast. Oder wir haben gute Gründe anzunehmen, dass ein Geburtsdatum falsch ist. Dann öffnen wir eine Supportanfrage und bitten dich um einen Altersnachweis. Bis wir entscheiden, kannst du nur lesen.

Wir bitten auch um einen Altersnachweis, wenn du uns sagst, dass dein Geburtsdatum falsch ist, du nach dem Datum in deinem Konto unter 18 bist und das richtige Datum dich älter macht. Während wir das prüfen, kannst du dein Konto wie bisher nutzen.

Du kannst einen Reisepass, einen Personalausweis oder eine Geburtsurkunde senden. Jedes amtliche Dokument, das dein Geburtsdatum zeigt, ist in Ordnung, denn nicht alle in deinem Alter haben einen Ausweis. Sende das ganze Dokument, ohne abgedeckte oder abgeschnittene Teile, damit wir erkennen können, dass es echt ist.

Wenn du kein Dokument hast, kann ein Elternteil oder eine sorgeberechtigte Person helfen. Du gibst uns die E-Mail-Adresse dieser Person, und wir senden ihr einen privaten Link. Sie sendet ihren eigenen Ausweis und deine Geburtsurkunde. Wir nutzen beides nur, um dein Alter zu bestätigen und dass sie dein Elternteil ist oder für dich sorgeberechtigt ist. Die Löschregeln unten gelten auch für ihre Dateien.

Ein Mensch aus unserem Team prüft es. Wir sehen uns nur dein Geburtsdatum an und ob das Dokument echt ist. Wir übernehmen nichts anderes daraus und nutzen es nur, um dein Alter zu bestätigen. Wir löschen die Datei, sobald wir entscheiden, spätestens innerhalb von 30 Tagen. Wir behalten nur das Ergebnis, das Datum und wer entschieden hat.

Wenn wir dein Geburtsdatum korrigieren, speichern wir das neue Datum in deinem Konto. Das Protokoll unseres Teams bewahrt das alte und das neue Datum 3 Jahre auf.

Rechtsgrundlage: unsere rechtliche Verpflichtung, Minderjährige zu schützen (DSGVO Art. 6 Abs. 1 Buchst. c; Gesetz über digitale Dienste Art. 28), und der Vertrag mit dir (DSGVO Art. 6 Abs. 1 Buchst. b).

Wer vor dem 12. Dezember 2026 Mitglied geworden ist. Wenn du dich das nächste Mal einloggst, fragen wir nach deinem vollständigen Geburtsdatum. Wir bitten dich auch, deine E-Mail-Adresse zu bestätigen, falls du das noch nicht getan hast. Neben dem vollständigen Datum speichern wir das Jahr und den Monat, weil einige unserer Altersregeln nur diese lesen.

Einwilligung eines Elternteils oder einer sorgeberechtigten Person, wenn du in deinem Land noch nicht selbst einwilligen kannst. Wir bitten darum, halten sie fest und gleichen die Anfrage eines Elternteils damit ab. Rechtsgrundlage: Das Gesetz verlangt, dass wir sie einholen und nachweisen können, dass wir sie haben.

Schreibende anderen Lesenden vorschlagen. Wir zeigen deinen Benutzernamen oder dein Pseudonym, deinen Avatar und deine veröffentlichten Geschichten in Listen wie „Neu und im Kommen“ und „Zum Folgen“. Das tun wir nur, solange „Mich und meine Geschichten anderen vorschlagen“ unter Einstellungen › Privatsphäre an ist. Es ist am Anfang für Erwachsene an und für alle unter 18 aus.

Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, muss auch ein Elternteil oder eine sorgeberechtigte Person Ja sagen. Das ist getrennt von der Einwilligung für das Konto, und diese Person kann es jederzeit zurücknehmen.

Rechtsgrundlage: bei Erwachsenen unser berechtigtes Interesse daran, dass Lesende neue Schreibende finden. Du kannst es jederzeit ausschalten. Bei Mitgliedern unter 18 deine Einwilligung, weil du es selbst einschaltest. Wenn du in deinem Land noch nicht selbst einwilligen kannst, auch die Einwilligung deines Elternteils oder der sorgeberechtigten Person.

Menschen schützen. Wir lesen Meldungen, moderieren, warnen, sperren Konten vorübergehend, senden Begründungen und bearbeiten Beschwerden. Wir prüfen auch Bilder beim Hochladen, solange diese Prüfung an ist. Rechtsgrundlage: unsere rechtlichen Verpflichtungen nach dem EU-Recht für Plattformen. Es ist auch unser berechtigtes Interesse, {{productName}} zu schützen, vor allem für junge Menschen.

Jemanden in Gefahr schützen. Wenn das Leben oder die Sicherheit eines Menschen in Gefahr ist, können wir das Nötige an die Polizei oder die Rettungsdienste weitergeben. Rechtsgrundlage: unsere rechtliche Verpflichtung, Gefahren für Leben oder Sicherheit zu melden, und der Schutz lebenswichtiger Interessen eines Menschen.

IP-Adressen für die Polizei. Wenn unser Team den Verdacht auf ein sexuelles Bild eines Kindes bestätigt, bewahren wir die IP-Adressen auf, die wir zu diesem Konto haben, damit die Polizei herausfinden kann, wer sie genutzt hat. Rechtsgrundlage: unser berechtigtes Interesse daran, Kinder zu schützen.

Konten, die durch einen Ausschluss geschlossen wurden. Wir blenden das Konto und alles darin für alle außer unserem Team aus. Wir bewahren es 12 Monate als Beweis auf, damit wir auf eine Beschwerde antworten können. Wir behalten auch die E-Mail-Adresse in umgewandelter Form (als Hash), damit sie nicht für eine neue Mitgliedschaft genutzt werden kann, solange der Ausschluss dauert.

Wenn wir dein Konto schließen, senden wir dir per E-Mail einen Link zu einer Kopie deiner Daten, mit deinen Geschichten darin. Du musst nicht darum bitten. Von dem, was du erstellt hast, lassen wir nur weg, was rechtswidrig wäre weiterzugeben. Wir sagen dir, was wir weggelassen haben und warum. In der Kopie fehlen auch Angaben über andere Personen, unsere internen Notizen und einige Daten zu Sicherheit und Schutz. Sie fehlen in jedem Datendownload. Wenn das Gesetz oder eine polizeiliche Ermittlung uns warten lässt, senden wir die Kopie später. Wenn du deine E-Mail-Adresse nie bestätigt hast, schreib uns von dieser Adresse, und wir senden dir den Link. Der Link funktioniert bis zu 7 Tage. Wenn er nicht mehr funktioniert, bitte uns um einen neuen. Rechtsgrundlage für die Kopie: unser Vertrag mit dir, die Nutzungsbedingungen.

Wir löschen deine Geschichten, Kommentare, Beiträge in Foren, Nachrichten und dein Profil 12 Monate nach Beginn des Ausschlusses. 30 Tage vorher senden wir dir eine E-Mail. Abschnitt 5 nennt zwei Fälle, in denen wir sie nach 30 Tagen löschen. Wenn du uns bittest, sie früher zu löschen, senden wir dir zuerst die Kopie und löschen sie innerhalb eines Monats nach deiner Bitte. Nach dem Löschen können wir sie nicht zurückholen, auch wenn deine Beschwerde Erfolg hat. Den Ausschluss, den Fall dazu und die umgewandelte E-Mail-Adresse behalten wir länger. Wir behalten auch die Aufzeichnungen, die Abschnitt 5 mit einer eigenen Frist aufführt. Wenn das Gesetz verlangt, dass wir etwas länger behalten, behalten wir nur das.

Wenn wir den Ausschluss aufheben, löschen wir die umgewandelte Adresse, und du kannst das Konto löschen. Du kannst dem widersprechen, was wir behalten. Dann sieht sich ein Mensch deine Gründe an und antwortet dir. Rechtsgrundlage für das, was wir behalten: unser berechtigtes Interesse daran, ausgeschlossene Personen fernzuhalten und zu zeigen, warum wir das Konto geschlossen haben.

Anordnungen von Behörden. Wir führen Entfernungsanordnungen und andere Anordnungen aus und bewahren entfernte Inhalte auf, wie das Gesetz es verlangt. Rechtsgrundlage: rechtliche Verpflichtung.

Sicherheit und Schutz vor Spam. Umgewandelte IP-Adressen, die IP-Adresse bei jedem Einloggen, Grenzen für Login-Versuche und Grenzen gegen Spam. Rechtsgrundlage: unser berechtigtes Interesse daran, Konten und {{productName}} sicher zu halten.

Dafür sorgen, dass die App funktioniert. Die Aufzeichnung der Anfragen der App (oben), um Fehler zu finden und zu beheben und einem Problem nachzugehen, von dem du uns erzählst. Rechtsgrundlage: unser berechtigtes Interesse an einer App, die funktioniert.

Dein Land. Wir fragen nicht danach. Wir lesen es aus deiner Verbindung ab, wenn du dein Konto erstellst, und wir lesen nie deinen genauen Standort. Es bestimmt, welche Altersgrenzen für dich gelten: das Mindestalter und das Alter, unter dem ein Elternteil oder eine sorgeberechtigte Person zustimmen muss. Wir nutzen es auch, um Geschichten auszublenden, die dort, wo du bist, nicht verfügbar sind. Und wir zählen Aufrufe, Likes, Kommentare und Mitglieder nach Land, als Summen.

Rechtsgrundlage: unsere rechtliche Verpflichtung, die Altersregeln anzuwenden, die dort gelten, wo du lebst. Für die anderen Nutzungen ist es unser berechtigtes Interesse daran, das Urheberrecht zu achten und zu zeigen, was in jedem Land beliebt ist.

Deine Provinz oder dein Bundesstaat, nur in Kanada und den Vereinigten Staaten. Einige Provinzen und Bundesstaaten haben eigene Altersregeln (siehe „Altersgrenzen nach Land“). Wenn du dort dein Konto erstellst, lesen wir deine Provinz oder deinen Bundesstaat aus deiner Verbindung ab, damit die richtigen Altersgrenzen gelten. Wir lesen nie deinen genauen Standort. Wir speichern die Angabe nur, wenn dort eigene Altersregeln gelten, und nutzen sie für nichts anderes.

Manchmal können wir nicht erkennen, in welcher Provinz oder welchem Bundesstaat du bist. Dann gelten die strengsten Altersgrenzen in diesem Land:

- in Kanada muss ein Elternteil oder eine sorgeberechtigte Person zustimmen, wenn du unter 14 bist;
- in den Vereinigten Staaten kannst du nicht Mitglied werden, wenn du unter 14 bist. Ein Elternteil oder eine sorgeberechtigte Person muss zustimmen, wenn du unter 18 bist.

Wenn wir es falsch erkannt haben, schreib uns, und wir korrigieren es. Rechtsgrundlage: unser berechtigtes Interesse daran, die Altersgesetze des Ortes einzuhalten, an dem du lebst, und Minderjährige zu schützen.

Dir antworten. Wir beantworten Supportanfragen und Datenanfragen. Rechtsgrundlage für den Support: der Vertrag zwischen uns (DSGVO Art. 6 Abs. 1 Buchst. b). Rechtsgrundlage für Datenanfragen: unsere rechtliche Verpflichtung, Anfragen zu deinen Daten zu beantworten.

Lehrkraft-Abzeichen und Urkunden. Wir prüfen, dass du unterrichtest, und drucken Urkunden mit deinem Pseudonym oder Benutzernamen. Rechtsgrundlage: deine Einwilligung für das Lehrkraft-Abzeichen; der Vertrag mit dir für Urkunden (DSGVO Art. 6 Abs. 1 Buchst. b).

Beiträge in Foren behalten, nachdem ein Konto gelöscht ist. Damit Gespräche verständlich bleiben, bleiben Beiträge unter „Gelöschtes Konto“ stehen. Rechtsgrundlage: unser berechtigtes Interesse daran, dass Diskussionen lesbar bleiben. Du kannst uns bitten, persönliche Angaben darin zu entfernen.

Aufzeichnungen für den Fall eines Streits behalten. Wir behalten Meldungen und Entscheidungen für eine begrenzte Zeit, nachdem sie abgeschlossen sind. Rechtsgrundlage: unser berechtigtes Interesse daran, zeigen zu können, was passiert ist, wenn eine Entscheidung angefochten wird.

Zählen, was funktioniert. Wir zählen diese Dinge als Summen, ohne Cookies und ohne jemanden zu verfolgen:

- veröffentlichte Werke, Kapitel und Kommentare;
- Aufrufe und beendete Kapitel;
- Registrierungen, aktive Mitglieder und wiederkehrende Lesende;
- Schreibende, die ihren Kapiteln Wörter hinzufügen, und wie viele Wörter sie zusammen hinzufügen;
- Minuten, die in der App und beim Lesen verbracht werden.

Um aktive Mitglieder zu zählen, speichern wir ein Datum pro Mitglied: den letzten Tag, an dem du die App genutzt hast. Jeder neue Tag ersetzt den alten, deshalb wird aus diesem Datum nie eine Liste von Tagen oder Seiten. Wir löschen das Datum 35 Tage nach deinem letzten Besuch.

Um Schreibende und Wörter zu zählen, nutzen wir die Schreibtage aller Mitglieder. Wir speichern nur die Summen, und die Summen zeigen nie, wer geschrieben hat. Wir können die Summen eines Monats auf unseren Seiten zeigen, aber nur, wenn in diesem Monat mindestens fünf Mitglieder geschrieben haben.

Wir zählen auch, wie viele Mitglieder jedes Land hat. Diese Summe können wir auf unseren Seiten zeigen, nur für Länder mit fünf oder mehr Mitgliedern. Die Summe umfasst Mitglieder jeden Alters und zeigt nie den Namen oder das Alter einer Person.

Rechtsgrundlage: unser berechtigtes Interesse daran, zu wissen und zu zeigen, wie es {{productName}} geht.

Konten löschen, die niemand nutzt. Dafür speichern wir ein zweites Datum, getrennt von dem oben: den letzten Tag, an dem du dich eingeloggt oder die App genutzt hast. Jeder neue Tag ersetzt den alten. Dieses Datum speichern wir, solange du ein Konto hast. Während niemand ein Konto nutzt, passiert Folgendes:

- wir senden einmal im Jahr eine Erinnerung per E-Mail und im fünften Jahr alle 3 Monate;
- nach 5 Jahren schreiben wir dir per E-Mail, dass das Konto in 30 Tagen geschlossen wird;
- an dem Tag, an dem es geschlossen wird, senden wir dir per E-Mail einen Link, um eine Kopie deiner Daten herunterzuladen. Der Link funktioniert 14 Tage ab diesem Tag, und du musst dich einloggen, um ihn zu nutzen;
- dann löschen wir das Konto und alles darin, genauso, wie wenn du es selbst löschst.

Um das Konto zu behalten, logge dich irgendwann vorher ein und nutze die Website. Nur die Kopie herunterzuladen reicht dafür nicht. Rechtsgrundlage: Wir speichern personenbezogene Daten nur so lange, wie sie nötig sind (DSGVO Art. 5 Abs. 1 Buchst. e).

Das Archiv der Geschichten. Wenn wir ein ungenutztes Konto löschen, bewahren wir seine Geschichten, Kapitel und den Story Atlas (keine Bilder) 5 weitere Jahre in einem privaten Archiv auf. Das tun wir, damit die Person, die sie geschrieben hat, sie zurückbekommen kann. Niemand liest das Archiv, auch unser Team nicht. Wenn du dein Konto selbst löschst, wird nichts archiviert.

Zusammen mit den Geschichten speichern wir, woran wir die Person erkennen, die sie geschrieben hat: das Geburtsjahr, das Pseudonym und den Benutzernamen. Wir speichern auch die E-Mail-Adresse in umgewandelter Form (als Hash), nie die Adresse selbst.

Um die Geschichten zurückzubekommen, eröffne ein neues Konto mit derselben E-Mail-Adresse und bestätige sie. Gib dann das Geburtsjahr an, dazu das Pseudonym, den Benutzernamen oder den Titel einer Geschichte. Nach drei falschen Versuchen ist das Formular für einen Tag gesperrt.

Wir löschen das Archiv nach 5 Jahren. Wir löschen es früher, wenn die Geschichten zurückgeholt werden, wenn du uns darum bittest oder wenn {{productName}} schließt. Rechtsgrundlage für das Archiv: unser berechtigtes Interesse und das der Person, die die Geschichten geschrieben hat, dass ihr Werk nicht verloren geht (DSGVO Art. 6 Abs. 1 Buchst. f). Du kannst jederzeit widersprechen.

Vorschläge aus dem Gelesenen. Wenn du eine Geschichte beendest, kann das für „Ähnliche Geschichten“ zählen. Diese Liste zeigt Geschichten, die mindestens 5 derselben Lesenden beendet haben. Sie nutzt Summen ohne Namen. Die Seite Lesen zeigt außerdem „Weil du gelesen hast“, auf Grundlage der Geschichten, die du beendet hast. Das ist für Erwachsene an und für alle unter 18 aus. Du kannst es unter Einstellungen › Privatsphäre aus- oder einschalten. Rechtsgrundlage: unser berechtigtes Interesse. Bei Mitgliedern unter 18 ist es ihre eigene Entscheidung, es einzuschalten.

Deine Zeitzone und deine Lesetage. Wir nutzen deine Zeitzone für Ruhezeiten, Erinnerungen, die Uhrzeiten in deinen E-Mails und deine Leseübersicht. Für nichts anderes. Wenn wir sie nicht kennen, nutzen wir die Hauptzeitzone deines Landes. Wenn du uns bittest, deine Lesetage zu zählen, mit oder ohne Tage in Folge, speichern wir auch die Minuten, die du an jedem Tag liest, dein Tagesziel und die Uhrzeit deiner Erinnerung. Kein anderes Mitglied kann das sehen. Rechtsgrundlage: der Vertrag mit dir. Für die Ruhezeiten, die Mitglieder unter 18 schützen, ist es unser berechtigtes Interesse daran, dass sie nachts zur Ruhe kommen.

Deine Schreibtage. Wir zeigen dir, an welchen Tagen du geschrieben hast und wie weit du in deinem Schreibmonat bist. Rechtsgrundlage: der Vertrag mit dir.

Schreibt gerade. Dein Avatar kann in der Reihe „Schreibt gerade“ auf der Startseite erscheinen, wenn:

- du 18 oder älter bist;
- dein Profil für alle offen ist;
- du in den letzten 7 Tagen ein Kapitel gespeichert oder veröffentlicht hast.

Jedes Gesicht führt zu einem Profil. Die Reihe zeigt nie, was jemand schreibt, und die Zahl daneben ist eine Summe. Wenn niemand geschrieben hat, erscheint die Reihe nicht. Menschen, die du blockiert hast, sehen dich dort nie. Wir zeigen nie jemanden unter 18.

Für Erwachsene ist das an. Du kannst es jederzeit unter Einstellungen › Privatsphäre ausschalten („Mich unter ‚Schreibt gerade‘ zeigen“). Außer dieser Auswahl speichern wir dafür nichts Neues. Rechtsgrundlage: unser berechtigtes Interesse daran, zu zeigen, dass hier echte Menschen schreiben. Du kannst widersprechen, indem du es ausschaltest.

Passkeys. Mit einem Passkey loggst du dich mit Fingerabdruck, Gesicht oder Bildschirmsperre statt mit einem Passwort ein. Wenn du einen hinzufügst, speichern wir nur seinen öffentlichen Schlüssel und einen Namen dafür. Der öffentliche Schlüssel ist ein Code, mit dem wir prüfen können, dass du es bist, und mit dem sich niemand einloggen kann. Am Namen kannst du deine Passkeys unterscheiden. Dein Fingerabdruck, dein Gesicht oder deine Bildschirmsperre verlassen nie dein Gerät.

Links und Codes zum Einloggen. Wenn du dich mit einem Link oder einem Code einloggst, senden wir ihn über Brevo an die E-Mail-Adresse deines Kontos. Er funktioniert einmal und läuft nach einer Stunde ab.

Wo wir uns auf ein berechtigtes Interesse stützen, kannst du widersprechen, wie unter „Deine Rechte“ erklärt.

Einwilligung widerrufen. Auf deine Einwilligung stützen wir uns nur bei optionalen Extras. Du kannst sie jederzeit widerrufen, indem du an {{privacyEmail}} oder über Kontakt schreibst. Was wir vor deinem Widerruf getan haben, bleibt rechtmäßig. Damit wir deine Daten nicht mehr nutzen, um dein Konto zu führen, lösche dein Konto.

Wenn du in deinem Land noch nicht selbst einwilligen kannst. Wo du lebst, bestimmt, ab welchem Alter du der Nutzung deiner eigenen Daten zustimmen kannst. In Rumänien ist es 16. „Altersgrenzen nach Land“ führt die anderen Länder auf. Unter diesem Alter muss auch ein Elternteil oder eine sorgeberechtigte Person zustimmen. Wir senden dieser Person einen Link per E-Mail. Bis sie zustimmt, kannst du nur lesen. Ein Elternteil oder eine sorgeberechtigte Person kann die Einwilligung jederzeit widerrufen. Dann kannst du nur noch lesen, und wir sagen euch beiden, wie es weitergeht.

Schutz für Mitglieder unter 18. Wenn du unter 18 bist, beginnen deine Einstellungen mit der privatesten Auswahl. Erwachsene können nie jemandem unter 16 Nachrichten senden. Wenn du 16 oder 17 bist, sind Nachrichten von Erwachsenen aus, außer du schaltest sie ein, und nur du kannst das tun. Nichts auf {{productName}} verrät Erwachsenen, wie alt du bist. Du bekommst keine Werbe-E-Mails, und für Benachrichtigungen gelten Ruhezeiten.

Automatische Entscheidungen. Wir lassen nie einen Computer allein eine Entscheidung über dich treffen, die rechtliche oder ähnlich schwere Folgen hat. Manches läuft teilweise automatisch, und ein Mensch ist immer erreichbar:

- Die Altersprüfung. Die Schätzung von Didit anhand des Selfies entscheidet, in welcher Altersgruppe du bist. Wenn das Ergebnis falsch ist, kannst du jemanden aus unserem Team bitten, dein Alter zu prüfen. Es kann sein, dass wir dich dann um einen Altersnachweis bitten.

Was wir nie tun. Wir verkaufen deine Daten nicht. Wir wählen damit keine Anzeigen aus, für niemanden. Nur „Weil du gelesen hast“ macht dir Vorschläge aus den Geschichten, die du beendet hast. „Ähnliche Geschichten“ nutzt nur Summen ohne Namen. Ein Schalter sorgt dafür, dass beide die Geschichten, die du beendest, nicht mehr nutzen (siehe „Vorschläge aus dem Gelesenen“).

## 4. Wer sie sonst noch sieht

**Kurz gesagt**

- Didit, für die Altersprüfung.
- Die Unternehmen, die {{productName}} hosten und unsere E-Mails senden, jedes mit einem Vertrag mit uns. Die meisten sind in der EU.
- Wir nutzen deine Daten nicht, um Anzeigen auszuwählen.

**Vollständiger Text**

Andere Menschen auf {{productName}}. Die Lesenden, die deine Einstellungen und Altersfreigaben zulassen, sehen, was du veröffentlichst, unter deinem Pseudonym oder Benutzernamen. Die Menschen, denen du schreibst, sehen deine Nachrichten. Mitglieder von Räumen und Klassen sehen, was du in diesem Raum postest, und deine Lehrkraft sieht, was du mit der Klasse teilst. Wenn du erwachsen bist und es nicht ausgeschaltet hast, können Besucherinnen und Besucher sehen, dass du gerade schreibst (Abschnitt 3). Was du dort schreibst, sehen sie nie.

Schreibende sehen ihre Lesenden nur als Summen. Unter fünf Lesenden sehen sie „weniger als 5“. Niemand sonst sieht deine E-Mail-Adresse, dein Alter, dein Geburtsdatum oder das Ergebnis deiner Altersprüfung.

Suchmaschinen und KI-Tools. Suchmaschinen und KI-Tools, zum Beispiel KI-Suchdienste, können zwei Dinge öffnen, damit man sie finden kann:

- die Titelseiten veröffentlichter Geschichten (Titel, Pseudonym, Klappentext und Schlagwörter);
- die Profile von Mitgliedern ab 18.

Diese Unternehmen speichern und nutzen nach ihren eigenen Regeln, was sie lesen. Sie können den Text deiner Kapitel, die Profile von Mitgliedern unter 18, deine Nachrichten und deine Leselisten nicht öffnen. Wir geben deine Texte nie jemandem, um eine KI zu trainieren. Rechtsgrundlage: unser berechtigtes Interesse daran, dass Lesende Geschichten und Schreibende finden (DSGVO Art. 6 Abs. 1 Buchst. f).

Unser Team. Nur Teammitglieder, die deine Daten für ihre Aufgabe brauchen, können sie sehen. Wir protokollieren es, wenn sie etwas Sensibles öffnen, zum Beispiel deine vollständige E-Mail-Adresse, eine gemeldete Nachricht, ein zurückgehaltenes Bild oder deinen Altersnachweis. Private Nachrichten lesen sie nur, wenn die Nachrichten Teil einer Meldung sind oder das Gesetz es verlangt. Wenn ein Mensch dein Alter prüft, sieht dieses Teammitglied dein Geburtsdatum und jeden Altersnachweis, den du sendest. Niemand sonst in unserem Team sieht das.

Unternehmen, die für uns arbeiten. Diese Unternehmen verarbeiten Daten nach unseren Weisungen, mit einem Vertrag, der die Daten schützt (ein Vertrag zur Auftragsverarbeitung). Nur Didit nutzt einige Daten auch für einen eigenen Zweck, und die Zeile zu Didit unten sagt, für welchen:

- Didit (Altersprüfung). Unser Vertrag besteht mit Didit Identity, Inc., einem Unternehmen in den Vereinigten Staaten. Die Prüfung selbst läuft in der EU (Irland) und wird dort gespeichert. Didit verarbeitet das Selfie, um dein Alter zu prüfen, und speichert nur, was unser Vertrag mit Didit erlaubt. Didit nutzt außerdem einige Daten aus den Prüfungen, um Betrug zu verhindern, in einer Form, die verbirgt, wer du bist. Für diese Nutzung ist Didit verantwortlich, nicht wir.
- Supabase (unsere Datenbank, das Einloggen und die Speicherung von Dateien), in der EU (Irland).
- Cloudflare (Hosting der Website über Cloudflare Pages), ein US-Unternehmen, für das der Datenschutzrahmen EU-USA gilt.
- Brevo (Versand unserer E-Mails), in der EU.
- Google Workspace (unser E-Mail-Postfach). Google bekommt die E-Mails, die du uns sendest. Für Google gilt der Datenschutzrahmen EU-USA.

- Cloudflare Workers AI (intelligente Suche). Wenn du suchst, wandelt Cloudflare deine Suchwörter in Zahlen um. Dasselbe passiert mit den öffentlichen Titeln, Klappentexten und Schlagwörtern von Geschichten. So finden wir Geschichten, die dasselbe meinen, auch wenn es andere Wörter sind oder sie falsch geschrieben sind. Cloudflare tut das nur für uns, speichert nichts und trainiert nie damit. Für die Suche senden wir nie Kapiteltexte, private Nachrichten oder irgendetwas über dich. Für Cloudflare gilt der Datenschutzrahmen EU-USA.
- Cloudflare Workers AI (Übersetzung von Meldungen). Wenn unser Moderationsteam die Sprache einer Meldung nicht lesen kann, kann es den Text von einer Maschine übersetzen lassen. Cloudflare erhält den gemeldeten Text, die Anmerkungen der Personen, die ihn gemeldet haben, und gegebenenfalls eine Beschwerde. Wird eine private Nachricht gemeldet, erhält Cloudflare auch bis zu fünf Nachrichten davor. Wir fügen keine Benutzernamen hinzu, aber der Text kann Namen enthalten, die Menschen geschrieben haben. Cloudflare tut das nur für uns und trainiert nie damit. Cloudflare speichert den Text nicht, es sei denn, das Gesetz oder die eigenen Bedingungen von Cloudflare verlangen es. Die Entscheidung trifft immer ein Mensch. Für Cloudflare gilt der Datenschutzrahmen EU-USA.

Dienste, die du selbst wählst. Wenn du dich mit Google, Microsoft oder Discord einloggst, bekommt dieses Unternehmen Daten nach seinen eigenen Datenschutzregeln. Bevor du auf den jeweiligen Button drückst, wird nichts von dort geladen.

Schulen. Wenn du in einem Klassenraum bist, bekommt die Schule die Angaben, mit denen die Lehrkraft für die Klasse arbeitet, zum Beispiel Noten und Rückmeldungen.

Dein Elternteil oder die sorgeberechtigte Person. Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, bekommt diese Person die Bitte um Einwilligung und kann in deinem Namen nach deinen Daten fragen.

Behörden. Wir geben Daten nur dann an Behörden weiter, wenn das Gesetz es verlangt oder das Leben oder die Sicherheit eines Menschen in Gefahr ist. Das können die Polizei, Staatsanwaltschaften, Gerichte, PTS (ab dem 1. Januar 2027 Digitaliseringsmyndigheten), IMY oder andere sein.

Beratung. Unsere Rechtsberatung und Buchhaltung, wenn sie die Daten brauchen, um uns zu beraten, mit einer Pflicht zur Verschwiegenheit.

Daten außerhalb der EU. Die meisten deiner Daten bleiben in der EU. Für Cloudflare gilt der Datenschutzrahmen EU-USA, ein Regelwerk zum Datenschutz, zu dem sich US-Unternehmen verpflichten. Nur in zwei Fällen senden wir Daten aus der EU hinaus:

- die Europäische Kommission hat entschieden, dass das Land Daten angemessen schützt;
- das Unternehmen hat die Standardvertragsklauseln der Kommission unterschrieben, das sind feste Regeln zum Schutz von Daten.

Du kannst uns unter {{privacyEmail}} um eine Kopie dieser Garantien bitten.

Altersprüfungen außerhalb der EU. Didit ist ein Unternehmen in den Vereinigten Staaten, führt die Altersprüfung aber in der EU (Irland) durch. Einige eigene Dienstleister von Didit, zum Beispiel für E-Mails und Fehlerberichte, sind in den Vereinigten Staaten. Wo sie personenbezogene Daten verarbeiten, nutzt Didit den Datenschutzrahmen EU-USA oder die Standardvertragsklauseln der Kommission.

Anzeigen. Wir nutzen deine Daten nicht, um Anzeigen auszuwählen, für niemanden.

## 5. Wie lange wir sie speichern

**Kurz gesagt**

- Jede Art von Daten hat eine eigene Frist, die unten steht. Meldungen speichern wir 3 Jahre, nachdem sie abgeschlossen sind.
- Wenn du dein Konto löschst, löschen wir deine Daten und deine Geschichten, außer dem, was wir nach dem Gesetz behalten müssen. Deine Beiträge in Foren bleiben und stehen unter „Gelöschtes Konto“.
- Wenn niemand ein Konto 5 Jahre lang nutzt, schreiben wir dir eine E-Mail und lösen es 30 Tage später auf. 14 Tage danach löschen wir es auf dieselbe Weise. Seine Geschichten bleiben 5 weitere Jahre in einem privaten Archiv.

**Vollständiger Text**

Wir speichern Daten nur so lange, wie wir sie brauchen. Danach löschen unsere Systeme sie automatisch.

Dein Konto

- Konto- und Profildaten: solange du ein Konto hast. Wenn du dein Konto löschst, schalten wir es sofort ab und löschen es nach 14 Tagen endgültig, außer du überlegst es dir anders.
- Die Inhalte und das Profil eines Kontos, das durch einen Ausschluss geschlossen wurde: 12 Monate nach Beginn des Ausschlusses (30 Tage in den zwei Fällen unten) oder innerhalb eines Monats, wenn du uns bittest, sie zu löschen. Solange eine Beschwerde, ein Fall oder die Anordnung einer Behörde offen ist, warten wir mit den Inhalten, um die es dabei geht. Wenn der Ausschluss älter ist als diese Fassung der Erklärung, beginnen die 12 Monate an dem Tag, an dem diese Fassung veröffentlicht wird.
- Der Ausschluss, der Fall dazu und die umgewandelte E-Mail-Adresse: 3 Jahre nach Beginn des Ausschlusses oder nachdem wir über deine Beschwerde entschieden haben, falls das später ist. Wenn wir ein sexuelles Bild eines Kindes bestätigt haben, 5 Jahre. Wenn wir das Konto nur geschlossen haben, weil du keinen Altersnachweis gesendet hast, 12 Monate. Danach löschen wir sie.
- Die Aufzeichnung, dass du die Nutzungsbedingungen und diese Erklärung angenommen hast, mit Fassung und Datum: Wir behalten sie als Nachweis, nachdem dein Konto gelöscht ist. Wir löschen sie, sobald niemand mehr einen Rechtsanspruch darauf stützen kann.
- Deine Benutzer-ID bekommt nie jemand anderes, auch nicht, nachdem dein Konto gelöscht ist.
- Registrierungen, die nie abgeschlossen werden: Wenn du deine E-Mail-Adresse nicht bestätigst, erinnern wir dich nach 7 Tagen. Nach 30 Tagen löschen wir das Konto und alles darin.
- In einem Land, dessen Gesetz die Altersprüfung verlangt, löschen wir das Konto und alles darin, wenn innerhalb von 14 Tagen keine Prüfung bestanden wird und du keinen Altersnachweis gesendet hast. Wenn du auf {{productName}} etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. In anderen Ländern gilt: Wenn wir dich um einen Altersnachweis bitten, weil wir dein Geburtsdatum für falsch halten, und du ihn nicht innerhalb von 14 Tagen sendest, schließen wir das Konto. Wir löschen es, den Ausschluss und die umgewandelte E-Mail-Adresse nach 12 Monaten. Wir löschen das Konto und alles darin auch, wenn ein Elternteil oder eine sorgeberechtigte Person nicht innerhalb von 14 Tagen zustimmt. Auch hier gilt: Wenn du etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. Wenn ein Elternteil oder eine sorgeberechtigte Person Nein sagt, löschen wir es sofort.
- Bei einem Konto, das wir geschlossen haben, löschen wir die Inhalte und das Profil in zwei Fällen nach 30 Tagen. Es geht dabei nicht um neue Konten, die auf die Antwort eines Elternteils oder einer sorgeberechtigten Person warten: Für sie gelten die 14 Tage oben. Entweder haben wir gute Gründe anzunehmen, dass du unter dem Mindestalter deines Landes bist, oder ein Elternteil oder eine sorgeberechtigte Person muss zustimmen und hat es nicht getan. Wir senden dir die Kopie vorher.
- Die 14 Tage für die Altersprüfung beginnen, wenn du Mitglied wirst. Sie beginnen neu, wenn du in ein Land ziehst, dessen Gesetz die Prüfung verlangt, oder wenn wir dich um einen Altersnachweis bitten. Wenn ein Elternteil oder eine sorgeberechtigte Person den Nachweis sendet, warten wir, bis der Link für diese Person abläuft.
- Wenn du unter dem Mindestalter deines Landes bist, speichern wir nichts von dem, was du eingegeben hast.

Altersprüfung

- Dein Ergebnis, die Art der Prüfung und ihr Datum: solange du ein Konto hast.
- Die vorübergehende Verbindung zwischen deinem Konto und deiner Sitzung bei Didit: gelöscht, sobald das Ergebnis ankommt.
- Bei Didit: Wir löschen die Prüfung mit ihrem Foto, sobald wir das Ergebnis haben. Didit löscht alles, was noch übrig ist, spätestens nach 30 Tagen.

Einwilligung eines Elternteils oder einer sorgeberechtigten Person

- Die Aufzeichnung der Einwilligung: solange das Konto besteht. Sie sagt, wer zugestimmt hat, wann, an welche E-Mail-Adresse die Bitte ging und welche Fassung dieser Erklärung die Person gesehen hat.

Was du machst

- Geschichten, Kapitel, Kommentare und Bilder: bis du sie löschst oder bis dein Konto gelöscht wird. Gelöschtes wird innerhalb von 30 Tagen aus unseren Systemen entfernt.
- Beiträge in Foren: Sie bleiben, nachdem dein Konto gelöscht ist, unter „Gelöschtes Konto“, bis das Moderationsteam oder der Raum sie entfernt.
- Punkte in einer Klasse und der Vermerk, welche Kapitel du dort geöffnet hast: gelöscht 30 Tage, nachdem die Klasse archiviert wurde, oder wenn du die Klasse verlässt.
- Private Nachrichten: gelöscht, sobald beide Personen die Unterhaltung gelöscht haben.
- Kopien in Sicherungskopien: innerhalb von 30 Tagen überschrieben.

Sicherheit von Menschen

- Meldungen, mit dem Namen und der E-Mail-Adresse der Person, die gemeldet hat: 3 Jahre, nachdem die Meldung abgeschlossen ist, dann gelöscht.
- Entscheidungen der Moderation, Begründungen und Beschwerden: 3 Jahre, nachdem der Fall abgeschlossen ist, dann gelöscht.
- Gemeldete private Nachrichten, mit bis zu 20 Nachrichten vor jeder: 3 Jahre, nachdem wir entschieden haben, dann gelöscht.
- Inhalte, die nach einer Anordnung zur Entfernung terroristischer Inhalte entfernt wurden: 6 Monate aufbewahrt, wie das Gesetz es verlangt, außer eine Behörde verlangt länger.
- Inhalte in einem offenen rechtlichen Fall: aufbewahrt, bis der Fall abgeschlossen ist.
- Beweise, die in einem Fall zur Sicherheit von Kindern für die Polizei aufbewahrt werden: solange die Polizei oder ein Gericht sie für den Fall braucht. Danach löschen wir sie.
- Notizen, die unser Team bei deinem Konto hinterlässt: 3 Jahre ab dem Tag, an dem die jeweilige Notiz geschrieben wurde. Ebenso lange speichern wir die Aufzeichnung darüber, was unser Team getan hat.
- Ein mutmaßlich sexuelles Bild eines Kindes: Das Bild selbst löschen wir sofort und behalten es nie. Die Beweise bewahren wir 5 Jahre auf. Die Beweise sind der Fall, das Konto und wann das Bild hochgeladen und gefunden wurde. Dazu gehören auch der Fingerabdruck der Datei (ein SHA-256-Hash, ein aus der Datei berechneter Code) und eine kurze Beschreibung aus dem Moderationsteam für die Polizei. Wir bewahren sie nur länger auf, wenn die Polizei innerhalb dieser Zeit danach fragt. IP-Adressen haben eine eigene Frist, unter „Technische Sicherheit“ weiter unten. Wenn wir später feststellen, dass das Bild so etwas nicht gezeigt hat, löschen wir die Beweise sofort, zusammen mit den IP-Adressen. Wir behalten sie nur, wenn die Polizei danach gefragt hat. Wenn wir die Polizei schon informiert haben, sagen wir ihr auch, dass unsere Entscheidung falsch war.

Technische Sicherheit

- Die Aufzeichnung der Anfragen der App: 30 Tage.
- Die vollständige IP-Adresse, die Supabase für ein Einloggen speichert: bis du dich auf diesem Gerät ausloggst. Ein mutmaßlich sexuelles Bild eines Kindes ist die Ausnahme (unten).
- Umgewandelte IP-Adressen: nach 30 Tagen gelöscht. Ein mutmaßlich sexuelles Bild eines Kindes ist die Ausnahme (unten).
- IP-Adressen, die für die Polizei aufbewahrt werden, wenn unser Team den Verdacht auf ein sexuelles Bild eines Kindes bestätigt: Diese IP-Adressen, vollständig und umgewandelt, bewahren wir 12 Monate auf. Länger bewahren wir sie nur auf, wenn die Polizei innerhalb dieser Zeit danach fragt. Nur Teammitglieder, die sich um die Sicherheit von Kindern kümmern, können sie sehen.
- Die Liste der Geräte, auf denen du eingeloggt bist: Ein Gerät bleibt darauf, bis du dich dort oder überall ausloggst. Die Liste verschwindet, wenn du dein Konto löschst.

Anfragen und Support

- Die Dateien mit deinen heruntergeladenen Daten: gelöscht 7 Tage, nachdem sie fertig sind.
- Aufzeichnungen über Datenanfragen: 3 Jahre, nachdem die Anfrage abgeschlossen ist. Sie sagen, worum gebeten wurde, wann, wie wir geprüft haben, wer fragt, und was wir gesendet haben. Die Dateien selbst enthalten sie nicht.
- Supportanfragen: 2 Jahre, nachdem die Anfrage abgeschlossen ist.

Optionale Extras

- Nachweis für das Lehrkraft-Abzeichen: gelöscht, sobald wir ihn geprüft haben. Wir behalten nur, wie du den Antrag gestellt hast, unsere Entscheidung, das Datum und wer entschieden hat.
- Altersnachweis: gelöscht, sobald wir entschieden haben, spätestens innerhalb von 30 Tagen. Wir behalten nur das Ergebnis, das Datum und wer entschieden hat. Wenn ein Elternteil oder eine sorgeberechtigte Person geholfen hat, löschen wir die E-Mail-Adresse dieser Person und den Link innerhalb von 30 Tagen, nachdem der Link genutzt wurde oder abgelaufen ist.
- Deine Zeitzone: nur die letzte, bis dein Konto gelöscht wird.
- Deine Lesetage: Die Minuten jedes Tages werden nach 14 Tagen gelöscht. Wenn du das Zählen ausschaltest, löschen wir die Minuten, das Ziel und die Uhrzeit der Erinnerung sofort.
- Deine Schreibtage: 400 Tage. Wird dein Konto vorher gelöscht, löschen wir sie mit ihm.
- Urkunden: gelöscht, wenn dein Konto gelöscht wird. Der Code der Urkunde zeigt dann „nicht mehr verfügbar“.

Unterlagen, die wir nach dem Gesetz aufbewahren müssen

- Rechnungen und Buchhaltungsunterlagen, falls Sponsoren oder Schulen uns bezahlen: 7 Jahre nach dem Ende des Jahres, zu dem sie gehören. Das schwedische Buchführungsgesetz verlangt das.

## 6. Deine Rechte

**Kurz gesagt**

- Sieh deine Daten und lade in den Einstellungen eine vollständige Kopie herunter. Du kannst sie in anderen Apps öffnen. Deine Geschichten bekommst du außerdem als Word-Dateien.
- Berichtige sie, lösche sie oder widersprich der Art, wie wir sie nutzen.
- Beschwere dich bei IMY, der schwedischen Datenschutzbehörde, oder bei der Behörde, wo du lebst.

**Vollständiger Text**

Du hast diese Rechte an deinen Daten. Sie zu nutzen ist kostenlos.

- Deine Daten sehen und eine Kopie bekommen. In den Einstellungen kannst du alles herunterladen, was du auf {{productName}} gestellt hast, dazu deine Kontodaten und deine Benutzer-ID. Andere Apps können die Datei lesen. Du kannst deine Geschichten auch als Word-Dateien herunterladen, eine pro Geschichte oder alle auf einmal.
- Deine Daten mitnehmen. Derselbe Download gibt dir deine Daten in einer Form, mit der du zu einem anderen Dienst wechseln kannst.
- Sie berichtigen. Das meiste kannst du selbst in den Einstellungen ändern. Bei allem anderen bitte uns darum.
- Sie löschen. Du kannst dein Konto und seine Daten in den Einstellungen löschen, auf jedem Gerät oder auf der Website. Du kannst auch jederzeit einzelne Geschichten, Kommentare und Beiträge löschen.
- Einschränken, wie wir sie nutzen, zum Beispiel während wir einem Problem nachgehen, das du uns genannt hast.
- Der Art widersprechen, wie wir sie nutzen, wo wir uns auf unser berechtigtes Interesse stützen. Dann hören wir damit auf, außer wir haben starke Gründe, die das Gesetz anerkennt.
- Deine Einwilligung jederzeit widerrufen. Siehe „Warum wir sie nutzen“.
- Verlangen, dass sich ein Mensch jede Entscheidung noch einmal ansieht, die mit einem automatischen Werkzeug getroffen wurde.

So fragst du an. Nutze die Einstellungen, Kontakt oder {{privacyEmail}}. Wir antworten innerhalb eines Monats. Wenn eine Anfrage kompliziert ist, brauchen wir vielleicht bis zu zwei weitere Monate. Das sagen wir dir innerhalb des ersten Monats.

Wenn du von außerhalb deines Kontos anfragst, prüfen wir zuerst, ob du wirklich die Person bist, für die du dich ausgibst. Wir senden einen Link an die E-Mail-Adresse deines Kontos oder bitten dich, dich einzuloggen. Wir senden deine Daten nie an eine andere Adresse.

Wenn du in deinem Land noch nicht selbst einwilligen kannst. Du kannst deine eigenen Daten aus deinem eigenen Konto herunterladen. Ein Elternteil oder eine sorgeberechtigte Person kann auch in deinem Namen anfragen; wir gleichen das zuerst mit der Aufzeichnung der Einwilligung ab.

Beschwerden bei der Behörde. Wenn du glaubst, dass wir etwas falsch gemacht haben, sag es wenn möglich zuerst uns. Du kannst dich immer bei Integritetsskyddsmyndigheten (IMY) beschweren, der schwedischen Datenschutzbehörde (imy.se). Du kannst dich auch bei der Behörde beschweren, wo du lebst oder arbeitest, zum Beispiel bei ANSPDCP in Rumänien (dataprotection.ro).

## 7. Cookies und Speicherung

**Kurz gesagt**

- Keine Cookies, die dich verfolgen.
- Wir speichern nur, was die App zum Funktionieren auf deinem Gerät braucht, zum Beispiel damit du eingeloggt bleibst. Deshalb gibt es kein Cookie-Banner.

**Vollständiger Text**

Wir nutzen keine Cookies, die dich verfolgen, und wir lassen dich über {{productName}} auch von niemand anderem verfolgen.

Was wir auf deinem Gerät speichern. Nur, was {{productName}} zum Funktionieren braucht, weil du es nutzen möchtest. Nichts davon ist ein Cookie. Dein Login und die Antworten, die du vor dem Öffnen mancher Geschichten gibst, gehen mit jeder Anfrage an unsere Server, damit wir wissen, was wir dir zeigen sollen. Der Rest bleibt auf deinem Gerät, bis du ihn sendest oder bis wir ihn in deinem Konto speichern:

- auth-session: hält dich eingeloggt. Bis du dich ausloggst.
- interface-language: die Sprache, die du gewählt hast. Bis du sie änderst.
- theme-preference, theme-look-choice und theme-shown-look: heller Modus oder Nachtmodus und das Design, das du gewählt hast, damit die Seite darin öffnet. Bis du sie änderst.
- high-contrast und less-motion: deine Auswahl für die Anzeige. Bis du sie änderst.
- tmc-reading-settings: deine Leseeinstellungen, zum Beispiel Textgröße und Schrift. Bis du sie änderst.
- story-reading-language: die Sprachfassung, die du für eine Geschichte gewählt hast. Bis du den Speicher deines Browsers leerst.
- remembered-… (ein Eintrag für jede Art von Stelle): wo du in einer Geschichte oder ihrem Story Atlas warst, damit sie dort wieder öffnet. Wir speichern höchstens 200 Stellen jeder Art. Bis du den Speicher deines Browsers leerst.
- recent-searches: deine letzten Suchen, nur für dich sichtbar. Bis du sie löschst.
- story-list-sort: wie du eine Liste von Geschichten sortiert hast. Gelöscht, wenn du den Tab schließt.
- path-after-sign-up: die Seite, zu der wir dich nach der Registrierung zurückbringen. Gelöscht, sobald du zurück bist.
- visitor-said-adult: dass du gesagt hast, dass du 18 oder älter bist, bevor du ausgeloggt eine Geschichte ab 18 geöffnet hast. Bis du den Speicher deines Browsers leerst.
- forum-thread-draft:… und writing-drafts: ein Thread im Forum oder ein Kapitel, das du noch nicht fertig gesendet hast. So geht nichts verloren, wenn die Verbindung abbricht. Gelöscht, sobald es bei uns ankommt.
- tmc-atlas-visits, atlas-storyline-view und atlas-tree-swipe-seen: welche Hinweise im Story Atlas du gesehen hast und welche Ansicht du gewählt hast. Bis du den Speicher deines Browsers leerst.
- website-content:…: die letzte Kopie einer Seite der Website, die du geöffnet hast. Sie erscheint, wenn die Seite nicht geladen werden kann. Bis eine neuere Kopie sie ersetzt.
- reader-counted-chapters, forum-counted-threads und tmc-atlas-visit-counted: dass dieser Besuch ein Kapitel, einen Thread oder einen Besuch im Story Atlas schon gezählt hat. So zählen wir nichts doppelt. Gelöscht, wenn du den Tab schließt.
- closed-notices: die Hinweise oben auf der Seite, die du geschlossen hast. Gelöscht, wenn du den Tab schließt.
- offer-banner-hidden: das Angebot oben auf der Seite, das du geschlossen hast. Bis du den Speicher deines Browsers leerst.
- joinPrompt.visit und joinPrompt.notNow: ob wir dich schon gefragt haben, ob du Mitglied werden möchtest, und dass du „Nicht jetzt“ gesagt hast. So fragen wir dich nicht zu oft. Der erste Eintrag wird gelöscht, wenn du den Tab schließt. Der zweite bleibt, bis du den Speicher deines Browsers leerst.
- kept-sketch: was du im kleinen Editor auf der Startseite geschrieben hast, damit daraus ein Entwurf in deinem neuen Konto wird. Gelöscht, wenn du dich registrierst. Nach 30 Tagen nutzen wir es nicht mehr.
- reading-place-before-sign-in: wo du in einer Geschichte warst, bevor du dich eingeloggt hast, damit sie in deiner Bibliothek landet. Gelöscht, sobald du dich einloggst. Nach einem Tag nutzen wir es nicht mehr.
- social-sign-up-answers: deine Antworten bei der Registrierung, auch dein Geburtsdatum, während du bei Google, Microsoft oder Discord bist. Gelöscht, wenn du zurückkommst oder den Tab schließt.
- visitor-said-mature und visitor-said-historical: dass du ausgeloggt zugestimmt hast, eine Geschichte mit Inhalten für Erwachsene oder ein historisches Dokument zu öffnen. Gelöscht, wenn du den Tab schließt.
- finish-account-shown-…: dass wir dir bei diesem Besuch die Seite „Konto fertigstellen“ gezeigt haben. Gelöscht, wenn du den Tab schließt.
- recipe-ticks:… und cook-view:…: die Zutaten, die du in einem Rezept abgehakt hast, und der Schritt, bei dem du bist. Die Häkchen bleiben, bis du sie entfernst. Den Schritt vergessen wir nach 12 Stunden.
- canva-trip: für welche Geschichte du ein Cover gestaltest, während du bei Canva bist. Gelöscht, wenn du den Tab schließt.
- staleBuildReloadAt: wann die Seite zuletzt neu geladen wurde, um eine neuere Version von {{productName}} zu holen. Gelöscht, wenn du den Tab schließt.
- staff-…: wie unser Team seine eigenen Seiten eingerichtet hat. Nur Teammitglieder haben diese Einträge.

Was wir nicht speichern. Keine Werbe-Cookies, keine Analyse-Cookies und nichts, das dir über andere Websites folgt. Unsere Besuchszahlen entstehen ohne Cookies.

Weil alles, was wir speichern, nötig ist, damit {{productName}} funktioniert, verlangt das Gesetz nicht, dass wir vorher fragen. Deshalb gibt es kein Cookie-Banner.

Jedes neue Skript und jeder neue gespeicherte Eintrag wird geprüft, bevor er live geht, damit diese Liste richtig bleibt.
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
  legal_documents.id, '1.1', 'de', $legal_text$Community-Richtlinien$legal_text$,
  $legal_text$## Kurz gesagt

- Schreib frei und geh achtsam mit Menschen um.
- Eine Geschichte kann alles zeigen, was eine gute Geschichte braucht. Sie darf nicht genutzt werden, um realen Menschen zu schaden.
- Schütze alle, besonders alle unter 18.
- Poste deine eigenen Werke, gib ihnen eine ehrliche Altersfreigabe und kennzeichne Fanfiction, Parodie und Hilfe durch KI.
- Melde, was nicht stimmt. Ein Mensch liest jede Meldung.

## Warum wir Regeln haben

{{productName}} ist ein Ort zum Schreiben, und auch dunkle, seltsame und schmerzhafte Geschichten sind willkommen. Menschen posten und sagen nur dann, was sie denken, wenn sie sich sicher fühlen. Deshalb geben diese Richtlinien deinen Geschichten viel Freiheit und bitten dich, achtsam mit anderen Menschen umzugehen.

Sie gelten überall: in Geschichten, Kapiteln, Kommentaren, Foren, Räumen, Profilen, Benutzernamen, Bildern und privaten Nachrichten. Sie gelten gleich für alles, was du selbst gemacht hast, und alles, was mit KI gemacht wurde. Sie gelten auch für die Konten unseres Teams.

## 1. Fiktion ist frei, Menschen sind real

**Kurz gesagt**

- Geschichten dürfen Gewalt, Grausamkeit, Trauer, Missbrauch und Verbrechen erkunden.
- Eine Geschichte darf Kinder nicht sexualisieren, nicht zeigen, wie man echten Schaden anrichtet, und nicht auf reale Menschen zielen.

**Vollständiger Text**

Figuren können hassen, und Erzählstimmen können Schreckliches tun. Ein Gedicht kann von Verzweiflung handeln und keinen Trost anbieten. All das ist hier willkommen, wenn du die Altersfreigabe und die Hinweise ehrlich angibst.

Auch politische Ideen jeder Art sind willkommen. Du kannst über sie diskutieren, sie kritisieren oder sie in einer Geschichte zeigen, auch durch Figuren, die an sie glauben. Für jede Seite gilt dieselbe Regel. Du darfst eine Geschichte, ein Gedicht oder einen Beitrag nicht nutzen, um Hass zu verbreiten oder Menschen dazu zu drängen.

Bei dunklen Inhalten stellen wir eine Frage. Sind sie da, um eine Geschichte zu erzählen, oder um zu schaden? Inhalte sind nicht erlaubt, egal mit welcher Altersfreigabe, wenn sie:

- irgendjemanden unter 18 sexualisieren, auf welche Weise auch immer (Abschnitt 3);
- echte, brauchbare Anleitungen für schweren Schaden geben. Beispiele sind der Bau von Waffen oder Sprengstoff, Methoden für Suizid oder Selbstverletzung oder das Verbergen von Missbrauch;
- terroristische oder gewalttätige extremistische Gruppen oder reale Anschläge loben oder dafür anwerben;
- Extremismus um seiner selbst willen fördern, egal von welcher Seite;
- zu Hass, Diskriminierung oder Gewalt gegen Menschen aufrufen, weil sie sind, wer sie sind, auch zu Hassverbrechen;
- eine reale Person angreifen, bedrohen oder sexualisieren oder ihre privaten Angaben weitergeben;
- nur da sind, um zu schockieren oder zu erniedrigen, ohne eine Geschichte darum herum.

## 2. Sei freundlich zu Menschen

**Kurz gesagt**

- Rede über den Text, nicht über die Person, die ihn geschrieben hat.
- Keine Belästigung, keine Drohungen, kein Hass.

**Vollständiger Text**

Ehrliche Rückmeldungen helfen beim Besserwerden. Sag, was funktioniert hat und was nicht, und sei konkret. Greif nicht die Person an.

Nicht erlaubt sind:

- Mobbing, Belästigung, Beleidigungen oder andere dazu zu bringen, gemeinsam auf jemanden loszugehen;
- Drohungen jeder Art, auch „Witze“, die wie Drohungen klingen;
- Hass, das heißt Menschen anzugreifen oder herabzuwürdigen wegen Hautfarbe, ethnischer Herkunft, Nationalität, Religion, Behinderung, Geschlecht, Geschlechtsidentität, sexueller Orientierung, Alter oder eines ähnlichen Merkmals;
- jemandem auf {{productName}} nachzugehen, nachdem du blockiert wurdest, oder die Person über ein anderes Konto zu erreichen;
- Benutzernamen, Pseudonyme oder Avatare, die hasserfüllt oder sexuell sind oder vorgeben, unser Team oder {{productName}} zu sein.

## 3. Schütze Menschen

**Kurz gesagt**

- Keine sexuellen Inhalte mit irgendjemandem unter 18, real oder erfunden.
- Kein Grooming. Erwachsene schreiben nie Nachrichten an unter 16-Jährige.
- Keine privaten Angaben über jemanden ohne die Erlaubnis dieser Person.

**Vollständiger Text**

Auf {{productName}} lesen und schreiben junge Menschen ebenso wie Erwachsene. Junge Menschen zu schützen kommt zuerst. Das Folgende erlauben wir nie, und wir melden es den Behörden, wo das Gesetz es sagt:

- Sexuelle Inhalte mit irgendjemandem unter 18, real oder erfunden, in Worten oder Bildern. Geschichten dürfen von Missbrauch und Zwang erzählen und davon, was sie mit Menschen machen. Figuren, die 16 oder 17 sind, dürfen Beziehungen, Gefühle und Küsse haben. Die Geschichte darf sagen, dass etwas zwischen ihnen passiert ist. Aber keine Geschichte darf eine sexuelle Handlung mit irgendjemandem unter 18 beschreiben, auch nicht auf milde Weise. Keine Geschichte darf irgendjemanden unter 18 auf erotische Weise zeigen. Das gilt auch für Geschichten über Missbrauch: Sag, dass es passiert ist, aber beschreib die Handlung nicht. Gib einer Geschichte die Freigabe Junge Erwachsene oder Erwachsene, wenn sie von Missbrauch oder Zwang handelt oder sagt, dass etwas Sexuelles passiert ist. Füge auch einen Inhaltshinweis hinzu.
- Grooming: Eine erwachsene Person versucht, eine private Beziehung zu jemandem unter 18 aufzubauen. Sie bittet zum Beispiel um Bilder, persönliche Angaben oder Geheimhaltung oder darum, zu einer anderen App zu wechseln.
- Intime Bilder von jemandem zu teilen oder damit zu drohen.
- Echte Drohungen, jemanden zu verletzen, oder Pläne dafür.

Bilder. Du kannst jedes Bild hochladen, das keine reale Person und nie Nacktheit oder etwas Sexuelles zeigt. Das gilt auch für Geschichten mit der Freigabe Erwachsene und für Zeichnungen.

Private Angaben. Teile von niemandem Adresse, Telefonnummer, E-Mail-Adresse, Schule, echten Namen oder Fotos ohne die Erlaubnis dieser Person. Wenn du unter 18 bist, lass auch deine eigenen aus deinem Profil und aus öffentlichen Beiträgen heraus.

Nachrichten. Erwachsene können nie jemandem unter 16 Nachrichten senden. Wenn du 16 oder 17 bist, sind Nachrichten von Erwachsenen aus, außer du schaltest sie ein. Niemand auf {{productName}} kann sehen, wie alt du bist.

Räume. Räume, die unter 16-Jährige eröffnen, sind nur für unter 16-Jährige. Räume, die Menschen ab 16 eröffnen, sind nur für Menschen ab 16. Klassenräume gibt es nur mit Einladung, und Lehrkraft und Lernende sind dort zusammen.

Selbstverletzung und Suizid. Geschichten dürfen davon erzählen, mit Sorgfalt und der richtigen Altersfreigabe. Nichts darf dazu ermutigen oder zeigen, wie es geht. Wenn dir jemand sagt, dass er oder sie in Gefahr ist, melde es, und wir helfen. Wenn es eilt, ruf den örtlichen Notruf an (112 in der ganzen EU).

Betrug und illegale Waren. Versuche nicht, von Menschen Geld, Passwörter oder persönliche Angaben zu bekommen. Verkaufe und bewirb nichts Illegales, zum Beispiel Drogen oder Waffen.

## 4. Dein eigenes Werk, ehrlich gekennzeichnet

**Kurz gesagt**

- Kopiere keine Texte von anderen.
- Für Fanfiction, Parodie und Fiktion über reale Personen gelten eigene Regeln.
- Richte die Freigabe nach der stärksten Stelle. Eine Altersfreigabe macht verbotene Inhalte nie erlaubt.

**Vollständiger Text**

Poste deine eigenen Werke. Kopiere keine Texte oder Bilder von anderen, um sie als deine auszugeben. Kurze Zitate sind in Ordnung, wenn du die Autorin oder den Autor und die Quelle nennst. Wenn eine Geschichte ein veröffentlichtes Werk kopiert, können Lesende sie als „Aus einem veröffentlichten Werk kopiert“ melden. Wenn wir das bestätigen, fügen wir einen Hinweis hinzu oder entfernen die Geschichte.

Fanfiction und Parodie sind willkommen, wenn du sie selbst geschrieben hast, sie nicht verkauft werden und keine langen Passagen aus dem Original kopieren. Kennzeichne sie und gib sie nicht als offiziell aus.

Fiktion über reale Personen des öffentlichen Lebens ist erlaubt, wenn sie deutlich als Fiktion gekennzeichnet ist. Sie darf nie sexuell sein, private Angaben weitergeben oder auf Privatpersonen zielen.

KI. Sag, ob eine KI geholfen hat: „Keine KI“, „KI für Ideen oder die Gliederung“ oder „Teilweise von KI geschrieben“.

Altersfreigaben. Richte die Freigabe jeder Geschichte nach ihrer stärksten Stelle. Wenn du unsicher bist, wähle die höhere. Wenn eine Freigabe zu niedrig ist, können wir sie heraufsetzen, und wir sagen dir, warum. Wir setzen deine nie herab.

- **Für alle.** Wer sie lesen kann: alle, die alt genug für eine Mitgliedschaft sind, auch für den Unterricht geeignet. Kann enthalten: milde Gewalt und Gefahr, einige Schimpfwörter, Romantik ohne sexuelle Einzelheiten, traurige oder unheimliche Themen.
- **Junge Erwachsene.** Wer sie lesen und veröffentlichen kann: ab 16. Kann enthalten: starke Schimpfwörter, heftigere Gewalt, Sex, der erwähnt, aber nicht beschrieben wird, Drogen und Alkohol. Sie kann auch Selbstverletzung enthalten, mit Sorgfalt behandelt und mit einem Inhaltshinweis, wo er nötig ist.
- **Erwachsene.** Wer sie lesen und veröffentlichen kann: ab 18. Kann enthalten: ausdrücklich beschriebenen Sex zwischen Erwachsenen, drastische Gewalt, das Genre Erotik (das immer die Freigabe Erwachsene setzt).
- **Nie, bei keiner Altersfreigabe:** sexuelle Inhalte mit irgendjemandem unter 18, echte Anleitungen, um Schaden anzurichten, Hass gegen reale Menschen oder ihre Belästigung, Bilder mit Nacktheit oder sexuellem Inhalt.

## 5. Spiel fair

Täusche keine Beliebtheit vor und schummle nicht. Nicht erlaubt sind:

- Bots oder zusätzliche Konten;
- Tauschgeschäfte mit Aufrufen, Likes oder Followern;
- das Kaufen oder Verkaufen von Aufrufen, Followern oder Konten;
- Spam, Kettennachrichten oder massenhaftes Folgen;
- dieselbe Geschichte viele Male zu posten;
- Schlagwörter, die nicht zu einer Geschichte passen;
- Geschichten oder Beiträge, die nur dazu da sind, Menschen auf eine andere Website zu schicken.

## 6. Wenn dir etwas auffällt

**Kurz gesagt**

- Nutze „Melden“. Ein Mensch liest jede Meldung.
- Blockiere, wen du möchtest, wann du möchtest.

**Vollständiger Text**

Jede Geschichte, jedes Kapitel, jeder Kommentar, jedes Profil, jeder Raum, jeder Thread, jeder Beitrag, jedes Bild und jede Nachricht hat einen Button „Melden“. Kein Konto? Nutze das öffentliche Meldeformular. Es nimmt jede Art von Meldung an, auch zum Urheberrecht und zur Sicherheit eines Kindes. Wir bestätigen, dass deine Meldung angekommen ist, und sagen dir, was wir entschieden haben.

Du kannst jede Person über ihr Profil oder eine Unterhaltung blockieren. Sie kann dir dann nicht schreiben, dich nicht erwähnen und dir nicht folgen. Wir sagen es ihr nicht.

Wir sagen der Person, die du meldest, nie, wer sie gemeldet hat. Du kannst eine Meldung zur Sicherheit eines Kindes machen, ohne deinen Namen zu nennen.

Wenn du glaubst, dass jemand gegen die Regeln verstoßen hat, melde es. Stell die Person nicht bloß, weder mit Namen noch durch Beschämen, und bring andere nicht dazu, auf sie loszugehen. Melde ehrlich. Dieselbe Person immer wieder ohne Grund zu melden verstößt auch gegen die Regeln, und dann können wir deine Möglichkeit zu melden eine Zeit lang aussetzen.

## 7. Wenn du gegen die Regeln verstößt

**Kurz gesagt**

- Ein Verstoß gegen die Regeln kann sofort zur Schließung eines Kontos führen, ohne Warnung.
- Ein Verstoß gegen das Gesetz oder die Sicherheitsregeln führt immer dazu.
- Bei allem anderen warnen wir normalerweise zuerst. Nach drei Verwarnungen schließt der nächste Verstoß das Konto.
- Wir sagen dir immer, warum, und du kannst Beschwerde einlegen.

**Vollständiger Text**

Sofort geschlossen. Das Folgende führt sofort zur Schließung des Kontos, ohne Warnung:

- sexuelle Inhalte mit einem Kind oder Grooming;
- terroristische Inhalte;
- echte Drohungen;
- das Teilen intimer Bilder;
- ein falsches Geburtsdatum;
- das Verbergen, wo du bist, wenn du Mitglied wirst, zum Beispiel mit einem VPN;
- das Umgehen einer Altersprüfung, der Einwilligung eines Elternteils oder einer sorgeberechtigten Person oder eines Ausschlusses;
- das Nutzen des Kontos oder der Identität einer anderen Person;
- das Kaufen oder Verkaufen von Konten.

Wenn wir vorher etwas prüfen müssen, zum Beispiel eine Übersetzung, sperren wir das Konto vorübergehend, bis wir es geprüft haben.

Wir können die Polizei informieren.

Erst Warnungen. Bei den übrigen Regeln in diesen Richtlinien versuchen wir zuerst zu verstehen, was passiert ist. Wir sehen uns an, wie schwer es ist, ob es schon vorgekommen ist, welchen Schaden es verursacht hat und ob es absichtlich aussieht. Wenn der Inhalt in Ordnung ist, tun wir nichts.

Wenn er gegen die Regeln verstößt, können wir eine Kennzeichnung oder einen Hinweis hinzufügen, die Altersfreigabe heraufsetzen oder einschränken, wer ihn sieht. Wir können ihn auch entfernen oder genau den Teil, der gegen die Regeln verstößt. Jeder Verstoß ist außerdem eine Verwarnung, und eine Verwarnung bleibt 12 Monate beim Konto:

1. Erste Verwarnung: Wir warnen dich und erklären, was du ändern sollst.
1. Zweite Verwarnung: Wir warnen dich und schränken dein Konto für 7 Tage ein. Du kannst dann zum Beispiel keine Kommentare oder Nachrichten schreiben.
1. Dritte Verwarnung: Wir warnen dich und sperren dein Konto vorübergehend für 30 Tage. Du kannst dich weiter einloggen, lesen, Beschwerde einlegen und deine Daten herunterladen, aber nicht posten, kommentieren oder Nachrichten schreiben.
1. Nach drei Verwarnungen schließt der nächste Verstoß das Konto. Du darfst kein anderes eröffnen, solange der Ausschluss dauert. Abschnitt 15 der Nutzungsbedingungen sagt, wie lange.

Ein schwerer Verstoß kann Schritte überspringen.

Wir sagen dir immer, was wir getan haben, warum, und ob ein automatisches Werkzeug beteiligt war. Du kannst uns innerhalb von sechs Monaten bitten, es noch einmal anzusehen. Wo es möglich ist, entscheidet dann jemand anderes aus dem Moderationsteam. Die Abschnitte 8 und 9 der Nutzungsbedingungen enthalten alle Einzelheiten.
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
  legal_documents.id, '1.2', 'de', $legal_text$Kontakt und Impressum$legal_text$,
  $legal_text$## Kurz gesagt

- Für alle, die {{productName}} nutzen: {{contactEmail}} oder Kontakt in den Einstellungen.
- Behörden: eine Kontaktstelle per E-Mail oder über das Meldeformular.
- Anordnungen zur Entfernung terroristischer Inhalte: über das Meldeformular; wir handeln innerhalb einer Stunde.
- Deine Daten: {{privacyEmail}}.
- Alle können rechtswidrige Inhalte melden, mit oder ohne Konto.

## 1. Für alle, die {{productName}} nutzen

**Kurz gesagt**

- Schreib mit einer Frage, einem Problem oder einer Beschwerde an {{contactEmail}}. Ein Mensch antwortet innerhalb eines Monats.
- Eingeloggt? Du kannst auch Kontakt in den Einstellungen, in der Hilfe oder in der Fußzeile nutzen.
- Sprachen: Rumänisch und Englisch.

**Vollständiger Text**

Alle, die {{productName}} nutzen, können uns hier erreichen.

Fragen, Probleme oder Beschwerden: Schreib an {{contactEmail}}. Du brauchst kein Konto.

Eingeloggt? Nutze Kontakt in den Einstellungen, in der Hilfe oder in der Fußzeile. Wir bestätigen dir per E-Mail, dass die Nachricht angekommen ist, und geben ihr eine Referenznummer. Bewahre die Nummer auf, falls du noch einmal wegen derselben Sache schreibst.

Ein Mensch antwortet. Unser Team liest und beantwortet Nachrichten, nicht nur ein automatisches System. Wir antworten innerhalb eines Monats, meistens viel früher.

Möchtest du Inhalte melden? Nutze den Button „Melden“ oder das öffentliche Meldeformular, denn darüber erreichst du unser Moderationsteam sofort.

Sprachen: Rumänisch und Englisch.

## 2. Für Behörden

**Kurz gesagt**

- Kontaktstelle für nationale Behörden, die Europäische Kommission und das Europäische Gremium für digitale Dienste: {{authoritiesEmail}}.
- Sprachen: Rumänisch, Englisch und Schwedisch.

**Vollständiger Text**

Das ist unsere zentrale Kontaktstelle für Behörden nach dem Gesetz über digitale Dienste (Verordnung (EU) 2022/2065, Artikel 11). Sie ist für die Behörden der EU-Länder (Mitgliedstaaten), die Europäische Kommission und das Europäische Gremium für digitale Dienste.

E-Mail: {{authoritiesEmail}}. Sie können auch unser Meldeformular nutzen und „Entfernungsanordnung einer Behörde“ wählen, um eine Entfernungsanordnung zu senden.

Zwei Arten von Anordnungen können Sie an dieselbe Adresse senden:

- Anordnungen zum Vorgehen gegen rechtswidrige Inhalte (Artikel 9);
- Auskunftsanordnungen (Artikel 10).

Wir bestätigen den Eingang und teilen Ihnen mit, was wir wann getan haben.

Sprachen: Rumänisch, Englisch und Schwedisch.

Wer {{productName}} betreibt und unsere Postanschrift stehen unter „Wer {{productName}} betreibt“ auf dieser Seite.

## 3. Anordnungen zur Entfernung terroristischer Inhalte

**Kurz gesagt**

- Senden Sie Entfernungsanordnungen über unser Meldeformular. Wählen Sie „Entfernungsanordnung einer Behörde“.
- Wir führen eine Entfernungsanordnung innerhalb einer Stunde nach ihrem Eingang aus.
- Sprachen: Rumänisch, Englisch und Schwedisch.

**Vollständiger Text**

Das ist unsere Kontaktstelle für Entfernungsanordnungen nach der Verordnung (EU) 2021/784, Artikel 15. In dieser Verordnung geht es um die Bekämpfung der Verbreitung terroristischer Online-Inhalte.

So senden Sie eine Anordnung: Nutzen Sie unser Meldeformular und wählen Sie „Entfernungsanordnung einer Behörde“. Ein Konto ist nicht nötig. Das Formular bestätigt den Eingang sofort, mit der Uhrzeit. Wenn das Formular nicht erreichbar ist, schreiben Sie an {{authoritiesEmail}}.

Innerhalb einer Stunde. Wir entfernen die Inhalte innerhalb einer Stunde nach Eingang einer Entfernungsanordnung oder sperren den Zugang dazu in jedem EU-Land. Dafür ist jederzeit jemand aus unserem Team in Bereitschaft.

Nach dem Entfernen bewahren wir die entfernten Inhalte und die zugehörigen Daten sechs Monate auf, wie die Verordnung es verlangt. Wir sagen es der Person, die sie gepostet hat, außer Sie weisen uns an, das nicht zu tun.

Sprachen: Rumänisch, Englisch und Schwedisch.

## 4. Deine personenbezogenen Daten

**Kurz gesagt**

- Alles zu deinen Daten: {{privacyEmail}}.

**Vollständiger Text**

Schreib an {{privacyEmail}} zu allem, was deine personenbezogenen Daten betrifft. Du kannst verlangen, sie zu sehen, herunterzuladen, zu berichtigen oder zu löschen.

Das meiste davon kannst du auch selbst in den Einstellungen tun, oder du nutzt Kontakt. Wir antworten innerhalb eines Monats.

Bei unserer Größe müssen wir keine Datenschutzbeauftragte und keinen Datenschutzbeauftragten benennen. Fragen zu deinen Daten gehen an {{privacyEmail}}.

Mehr dazu in unserer Datenschutzerklärung.

## 5. Rechtswidrige Inhalte melden

**Kurz gesagt**

- Alle können Inhalte über das öffentliche Meldeformular melden. Du brauchst kein Konto.

**Vollständiger Text**

Nutze das öffentliche Meldeformular, wenn du glaubst, dass Inhalte rechtswidrig sind oder gegen unsere Regeln verstoßen. Du brauchst kein Konto. Eingeloggt? Nutze den Button „Melden“ neben dem Inhalt.

Bei einer Meldung über rechtswidrige Inhalte fragt das Formular nach:

- dem genauen Link;
- warum du glaubst, dass sie rechtswidrig sind;
- deinem Namen und deiner E-Mail-Adresse;
- einer Erklärung, dass du in gutem Glauben meldest, das heißt, dass du die Meldung ehrlich für wahr hältst.

Bei Meldungen über sexuellen Missbrauch von Kindern musst du deinen Namen nicht angeben.

Wir bestätigen, dass deine Meldung angekommen ist. Ein Mensch liest sie, und wir sagen dir, was wir entschieden haben.

Wenn gerade jemand in Gefahr ist, ruf zuerst den örtlichen Notruf an (112 in Rumänien und in der ganzen EU). Das Meldeformular zeigt die Nummern für Notruf und Hilfetelefone in deinem Land.

Die Abschnitte 7, 8 und 9 der Nutzungsbedingungen erklären, wie wir mit Meldungen umgehen.

## 6. Wer {{productName}} betreibt

**Kurz gesagt**

- {{operatorName}}, Gründer, als Privatperson.

**Vollständiger Text**

- Betrieben von: {{operatorName}}, Gründer, als Privatperson.
- Anschrift: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Schweden.
- E-Mail: {{contactEmail}} oder Kontakt.

Heute betreibt kein Unternehmen {{productName}}. Wenn später eines übernimmt, sagen wir es dir vorher. Dann stehen hier sein Name, seine Registernummer, seine Anschrift und seine Umsatzsteuer-Identifikationsnummer.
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
  legal_documents.id, '1.1', 'de', $legal_text$Erklärung zur Barrierefreiheit$legal_text$,
  $legal_text$## Kurz gesagt

- Unser Ziel ist WCAG 2.2 auf Stufe AA, die internationalen Regeln für Websites, die alle nutzen können.
- Noch niemand von außen hat uns geprüft. Bei jeder Änderung laufen automatische Prüfungen zur Barrierefreiheit.
- Sag uns, wenn etwas schwer zu nutzen ist, und ein Mensch antwortet.
- Keine Cookies, die dich verfolgen, und keine Tracking-Skripte von außen.

## 1. Unser Ziel

**Kurz gesagt**

- Unser Ziel ist jetzt WCAG 2.2 auf Stufe AA für die Website und die Web-App. Für die Apps gilt dasselbe Ziel, wenn sie kommen.

**Vollständiger Text**

Wir möchten, dass alle auf {{productName}} lesen und schreiben können. Dazu gehören Menschen, die einen Screenreader, eine Tastatur, Vergrößerung, Sprachsteuerung oder andere Hilfstechnologien nutzen.

Unser Ziel sind die Web Content Accessibility Guidelines (WCAG) 2.2 auf Stufe AA. Diese Erklärung gilt für die Website und die Web-App von {{productName}} unter {{siteUrl}}. Die Apps von {{productName}} sind noch nicht da. Für sie gilt dann dieselbe Stufe als Ziel, und diese Erklärung wird sie auch umfassen.

Was wir dafür tun:

- jede Seite funktioniert allein mit der Tastatur, mit sichtbarem Fokus;
- jeder Button und jedes Feld hat einen Namen, den Screenreader lesen können;
- jedes Bild hat einen Alternativtext (eine kurze Beschreibung in Worten), den Schreibende beim Hochladen hinzufügen müssen;
- Texte und Buttons erfüllen die Farbkontraste der WCAG, im hellen Modus und im Nachtmodus;
- Text ist echter Text, nie ein Bild von Text, auch die Titel auf den Covern der Geschichten;
- jede Änderung wird mit automatischen Tests zur Barrierefreiheit geprüft, bevor sie live geht.

Das Gesetz. Der europäische Rechtsakt zur Barrierefreiheit ist die Richtlinie (EU) 2019/882. In Rumänien ist es das Gesetz 232/2022. In Schweden ist es lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Die Regeln gelten seit dem 28. Juni 2025 für einige Dienstleistungen, die an Verbraucherinnen und Verbraucher verkauft werden, zum Beispiel Onlineshops und E-Books.

Kleinstunternehmen (sehr kleine Unternehmen), die Dienstleistungen erbringen, sind ausgenommen. Heute betreibt eine einzige Person {{productName}}, deshalb gelten die Regeln des Rechtsakts für Dienstleistungen noch nicht für uns. Unser Ziel ist trotzdem WCAG 2.2 AA. Viele unserer Lesenden und Schreibenden sind jung, und alle sollen dabei sein können.

Wir haben diese Erklärung am 31. Oktober 2026 erstellt und zuletzt am 22. Dezember 2026 überprüft.

## 2. Was wir getestet haben

**Kurz gesagt**

- Noch niemand von außen hat uns geprüft. Bei jeder Änderung laufen automatische Prüfungen zur Barrierefreiheit.

**Vollständiger Text**

Eine unabhängige Prüfung der Barrierefreiheit hatten wir noch nicht. Das ist eine vollständige Prüfung durch jemanden außerhalb unseres Teams. Wir veröffentlichen die Ergebnisse hier, wenn wir sie haben.

Automatische Tests zur Barrierefreiheit (axe) prüfen jede Änderung, bevor sie live geht. Sie prüfen die wichtigsten Seiten in den Breiten von Handy, Tablet und Computer, im hellen Modus und im Nachtmodus, auf Rumänisch und Englisch.

## 3. Bekannte Lücken

**Kurz gesagt**

- Eine vollständige Liste haben wir noch nicht. Wenn etwas schwer zu nutzen ist, sag es uns, und wir führen es hier auf.

**Vollständiger Text**

Eine vollständige Liste haben wir noch nicht. Wenn du auf eine Barriere stößt, sag es uns. Wir führen sie hier auf, mit einem geplanten Datum für die Behebung.

Teile, über die wir keine volle Kontrolle haben. Einige Teile von {{productName}} kommen von anderen Unternehmen, zum Beispiel das Einloggen mit Google, Microsoft oder Discord. Wir wählen Dienste, die Barrierefreiheit ernst nehmen. Jedes Problem, von dem du uns erzählst, geben wir weiter.

Auch die Seite von Didit für die Altersprüfung, die nur dort genutzt wird, wo die Prüfung gilt, kommt von einem anderen Unternehmen.

## 4. Sag uns, wenn du auf eine Barriere stößt

**Kurz gesagt**

- Schreib an {{contactEmail}} oder nutze das Kontaktformular in den Einstellungen.
- Wir antworten innerhalb von 10 Arbeitstagen.

**Vollständiger Text**

Wenn etwas auf {{productName}} für dich schwer oder unmöglich zu nutzen ist, sag es uns.

So erreichst du uns:

- schreib an {{contactEmail}};
- oder nutze Kontakt in den Einstellungen, in der Hilfe oder in der Fußzeile.

Nenn uns die Seite oder was du tun wolltest, und was passiert ist. Wenn du möchtest, sag uns, welches Gerät und welche Hilfstechnologie du nutzt. Ein Mensch liest jede Nachricht. Wir antworten innerhalb von 10 Arbeitstagen und sagen dir, was wir tun werden und wann. Wenn wir es nicht schnell beheben können, helfen wir dir, auf anderem Weg an den Inhalt zu kommen oder die Aufgabe zu erledigen.

Wenn du mit unserer Antwort nicht zufrieden bist, kannst du dich bei der Behörde beschweren, wo du lebst. In Schweden ist das PTS (ab dem 1. Januar 2027 Digitaliseringsmyndigheten), die Behörde, die die Barrierefreiheit von Onlinediensten prüft. In Rumänien ist es ANPC, die Verbraucherbehörde. In anderen Ländern frag deine Verbraucherbehörde.

## 5. Keine Tracker

**Kurz gesagt**

- Wir nutzen keine Cookies, die dich verfolgen, und keine Tracking-Skripte von außen.
- Jedes neue Skript und jeder neue gespeicherte Eintrag wird geprüft, bevor er live geht.

**Vollständiger Text**

Wir nutzen keine Cookies, die dich verfolgen, und keine Tracking-Skripte von außen. Das hilft auch der Barrierefreiheit. Weniger Skripte bedeuten schnellere Seiten und weniger Pop-ups, die Screenreadern und Tastaturen im Weg sind.

Es gibt kein Cookie-Banner, weil wir nur speichern, was {{productName}} zum Funktionieren braucht, zum Beispiel damit du eingeloggt bleibst.

Jedes neue Skript, jedes neue Cookie und jeder neue gespeicherte Eintrag wird automatisch geprüft, bevor er live geht. Was nicht auf unserer genehmigten Liste steht, geht nicht live. Einzelheiten stehen in unserer Datenschutzerklärung unter „Cookies und Speicherung“.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
