
### Anthems, second pass (18 Dec)
- Official words recovered for 57 of the 62 anthems that had none (Wikipedia/Wikisource, CC BY-SA). Five have no official words and are dropped: Bosnia and Herzegovina, San Marino, the Mexican bugle call, the 1960–2000 Somali anthem, and the second (Tumbuka) Malawi row.
- Real lyricists set where the list said "Traditional"; Kimigayo is "Unknown lyricist" with no death year.
- The read-through no longer flags anthems as too short or for words left out of their source page (the stanzas are picked from a page of notes and translations), and knows Tibetan, Thaana, Ethiopic and Cyrillic for dz, dv, ti, tg, mn, kk, ky.
- Brazil, Armenia and Italy: the words left out of the Wikisource page were checked by hand (headings, credits, a template error) and accepted in _verified.json.
- Azerbaijan stays out: the only text found is in Arabic script, not the official Latin text.

### Romanian anthologies and the completeness check (18 Dec)
- 49 anthologies recovered once the missing death years were found (151 on the list; 141 built). The completeness check made 30 of them wait as "under 2,000 words for an anthology". An anthology of a minor poet holds every poem Wikisource has, so for this group the floor is 500 words; each was read in full by a reader first.
- The completeness check now asks Wikisource for page sizes 50 at a time before the book-by-book pass (an anthology of a hundred single pages had cost a hundred calls, about two hours for the Arabic pack).
- The word check compares Chinese, Japanese, Thai, Lao, Burmese, Khmer and Tibetan character by character: with no spaces, a "word" was a whole clause, and any inline link in the source page split it.

### Brazilian hymns (18 Dec)
- 261 rows were the same hymn twice (the same Wikisource page, or the same text under a second id): one copy is kept and the other held out as a duplicate.
- 3,067 hymns now carry their real lyricist, read from the page's own "Letra por …" line, with no death year (modern anthems load everywhere); 527 with no credit on the page stay "Unknown lyricist". They had been "Traditional (Portuguese)", died 1900, which was wrong.
- The word check now leaves the credit lines ("Letra por", "Melodia por") out of the source side: 1,775 hymns had waited only because those credits were not in the hymn text.
- Both Belo Horizonte rows hold a modern tram song, not the city's hymn: held out.

### Layout checks in the packer (18 Dec)
scripts/classics/dec-load/layout.py runs on every book as it is packed, and was run over every December pack already written:
- Prose paragraphs split mid-sentence at a scan page or Wikisource subpage break are joined: 3,499 in 384 books.
- Words broken at a line end ("vesti- dos") are joined only when the joined word appears elsewhere in the same book: 1,101 in 156 books. Dialogue dashes ("-dijo don Quijote-") and shared compounds ("berg- och lågland") stay.
- Hard-wrapped prose paragraphs are joined; verse keeps its Markdown line breaks.
- Mangled quotes and dashes (â€™, &quot;): 46 in 19 books.
- Running heads and folios inside sentences of scan-made books ("couverLE MAITRE DE FORGES 319 sation"): removed when they carry a page number or are glued to the word before and repeat the book's or a chapter's title. 65 in 8 books. The word check's scan side already drops running heads, so it is unchanged.
- Chapter numbering that goes backwards (345 books): every one was compared with its source's own order, by finding each chapter's opening words in the source text. All follow the source: the numbering restarts by Part or Book. Two apparent exceptions were a match on a contents list and on a passage printed twice in the source, not a misplaced chapter.
- The read-through counts Chinese, Japanese and similar texts by characters (two to a word): complete Tang quatrains had waited as "only 1 word". Assamese, Odia, Malay and Javanese scripts were added.

### Before the load (18 Dec)
- 154 books were the same text from the same source as another book (a live one or another December row): the December copy is held out. Five official anthems are kept although an older live copy exists, because the flag belongs on the new one; the older live copies go to the live re-check.
- 25 Bahá'í books came from Gutenberg files marked copyrighted (non-commercial use only, no changes): held out as not free.
- Denmark's two official anthems are now one book; God Save the King carries the United Kingdom's flag (it had Antigua's); "Preamble" (Micronesia's constitution) is not an anthem and is held out.
- 2,193 books are hidden in more than 60 countries (most of the science fiction, public domain in the United States only). The database allows at most 60 (COUNTRY-1), so they sit in works-decwidea and works-decwideb and wait for that limit to be raised; nothing else changes for them.
- The extremist works' own pack (works-histdoc) holds 20 books; Spitalul, Coranul, Talmudul… is held out because its author's footnotes did not come through.

### Pali Canon (18 Dec)
works-decpali (scripts/classics/dec-load/pali.py) holds the whole Pali Canon from SuttaCentral's bilara-data (CC0): 37 Pali books (the four Nikāyas, every Khuddaka book, the Vinaya and the seven Abhidhamma books) and 20 English books (Bhikkhu Sujato, Bhikkhu Brahmali, John Kelly; CC0, loaded as public-domain translations). One chapter per SuttaCentral text, in its order. Every book's words are rebuilt from the e-text segments and must match exactly or the build stops. The Jātaka verses (83 of 547) and the Milindapañha (118 of 248) are only partly translated so far, so their English books say "(Parts)". Ink covers.

### Scripture books freed and added (18 Dec)
works-decscriptured holds 25 books:
- Seven books that were waiting are now proven word for word against their sources in full, with an alignment of the whole text:
  - the Arabic Quran (only the 114 sura headings differ, as chapter titles);
  - the Hebrew and Leeser Torahs (identical to Genesis to Deuteronomy of their corpora);
  - the Polish Quran (Buczacki, translator's footnotes left out);
  - the Russian Quran (Sablukov). Wikisource's typo-fix tooltips are dropped. Sura 109 exists on Wikisource only in the 1894 old-spelling copy, so it comes from there;
  - the 1911 Korean Bible (5 broken template marks removed);
  - the Burmese Common Language Bible.
- 18 public-domain Bibles from eBible's own licence table were missing from the list. They were checked word for word against the corpus:
  - Douay-Rheims 1899, ASV 1901, Young's Literal, Reina-Valera 1909, Twentieth Century NT;
  - Kralická 1613, Chinese Union (traditional), Siyin, Thaiphum and Matu Chin, Danish 1931/1907, Luther 1912, Louis Segond 1910;
  - Textus Receptus, Delitzsch Hebrew, Vulgata Clementina, Pohnpeian, Russian Synodal.
- Ink covers.

Russian Wikisource's typo-fix template keeps the misprint in a tooltip. The converter now drops it (`.errortiptext`). works-decrufix reloads the 5 Russian books that carried it.

### Sacred texts, first batch (18 Dec)
works-decsacred holds 29 sacred texts from the sacred-texts list:
- Griffith's Rigveda, Ganguli's Mahabharata, Paramananda's Upanishads, Chamberlain's Kojiki, the Pearl of Great Price (1851), the Kybalion and Liber AL;
- Sahih Muslim, the Homeric and Orphic hymns, the Theogony, Snorra Edda and the Tabula Smaragdina;
- the Lotus, Diamond, Avatamsaka and Lankavatara sutras, the Liezi, the Taishang Ganying Pian, the Great Learning, the Book of Rites and the Zuozhuan;
- the Kogo Shui, the Ofudesaki and the Donggyeong Daejeon;
- the Kitáb-i-Aqdas in Bahá'u'lláh's Arabic (1873, public domain), with printed page numbers removed;
- the Analects (論語), all twenty books once and in order. The Wikisource page holds partial single-book copies and a complete copy that lacks books 10 and 16, so it is built from the complete copy plus those two books' own pages. Zhu Xi's preface and the collation notes are left out;
- the Book of Odes (詩經), 311 titles in order including the six whose words are lost. Prefaces, school readings, word notes and inline variant readings are left out. 鳲鳩 sat in a table the converter skipped and comes from its own Wikisource page;
- the Rigveda in Sanskrit with accents, all 1,028 hymns and 10,552 verses, laid out by book, hymn and verse. The Aranyaka and Brahmana, separate works linked from the same page, are left out.

Each was read through (editors' prefaces, notes and commentary cut) and checked word for word. Scripture has ink covers, and the author is the tradition.

25 more are held back. They will be done one at a time after the load:
- downloads that missed linked pages (the Sanskrit Vedas, Griffith's Atharva-Veda, Rodkinson's Talmud);
- editors' notes left inside paragraphs (Nihon Shoki, Griffith's Ramayan, the Thorpe Eddas);
- stubs or the wrong work on the page (Mishnah, Zohar, Upanishads index, Griffith's Samaveda, Budge's Book of the Dead booklet);
- incomplete hadith collections (Tirmidhi, Nasa'i, Ibn Majah);
- small word-check differences in three Sanskrit texts.

### Chinese language tags (18 Dec)
FONTS-SCRIPTS (PR 932) picks the Traditional Chinese face for lzh and zh-TW and Simplified for plain zh. Most of the December Chinese books are in traditional characters, so they are retagged:
- **lzh (Literary Chinese), 3,175 books:** first published by 1911 and not in simplified characters.
- **zh-TW, 127 books:** later books in traditional characters, plus the Chinese Union Version Bible.
- **zh kept, 80 books:** in simplified characters, or too short to tell.

The database refuses zh-Hant (its language-code rule allows only a region in capitals), so zh-TW stands in for it. The loader keeps an already loaded story's settings, so the books loaded before this change keep "zh" on staging until a loader change or a staff update moves them.

### Chapters over 100,000 characters (18 Dec)
The first texts load stopped at part 959 of 8,821 because the database refuses a chapter past 100,000 characters. 22 books had such chapters:
- most of the long Pali books;
- both Mein Kampf editions;
- one Latin Cicero volume, two Chinese selected works, a Chinese novel and the Persian Kitáb-i-Íqán;
- one French Shakespeare poem.

They are now split at paragraph breaks into numbered parts, with the same words in the same order (checked). The Persian Íqán and one Chinese book have paragraphs with no line breaks or full stops, so they are cut at the last space before the limit. build-load-sql.py now refuses a chapter over 100,000 characters, so this stops before a load instead of hours into one.

scripts/classics/dec-load/deepen_ws.py downloads linked subpages that the first download left out below three levels. It completed the Sanskrit Samaveda's song books, but the Samaveda is still held (see dec-raw/review/decsacred/HELD.md).

convert_ws.py skipped any table styled "toccolours" because the name contains "toc". Fixed 18 Dec 2026. A scan of the 19,908 packed December books found no other book that lost text to it: the other such tables are edition boxes and page furniture.

US-only short stories stay as separate books, not author collections (Robert, 18 Dec 2026, 20:41 UTC).

### US-only books in Canada and New Zealand (18 Dec 2026)

Robert chose "Yes, after a law check" (card, 20:42 UTC). Rule used: the death year of the last person the catalogue names as a writer of the text, introductions included; any contributor without a death year keeps the book hidden.
- Canada: 271 books, last writer died by 1971. Life + 70 since 30 Dec 2022; Bill C-19 (S.C. 2022, c. 10) clause 280, "No revival of copyright". Read in the bill text on parl.ca; laws-lois.justice.gc.ca refused the automated read.
- New Zealand: 415 books (the same 271 and 144 more), last writer died by 1975. Life + 50 still applies by the latest reports found (Newsroom, 27 May 2026; H. Stephens, 29 Jun 2026); the Act itself could not be opened. Life + 70 is due by 1 May 2028 under the EU trade agreement (chapter 18), and whether expired works come back is not settled: re-check when the bill is published.
- Nine books stay US-only because a co-writer or contributor died later or is living.
- The packs are updated; staging changes in the details_only run after the main load.

### One name per author (18 Dec 2026)

Robert, 21:50 UTC: "Yes, merge checked pairs, but choose the spelling that looks better." Each of the 70 groups was checked by hand.
- 63 names kept, 65 other spellings folded in (author-names.csv). Seven groups were left apart because they aren't one person or one credit.
- 21 names had two death years. 18 were one person and are settled from Wikidata and the usual reference date where it lists two. Three were two people sharing a name (Robert Grant, Richard Wilson, 崔敦禮) and are now separate.
- The Lectures on Faith now names Joseph Smith, and two bylines that showed a Wikidata number name José Amador de los Ríos and Ігнат Панкевіч.
- The packs carry the final names. Authors already on staging are corrected by 87 author_fix lines run after the main load.

### The Book of Documents (18 Dec 2026)

尚書 is packed: the preface (書序) and all 58 chapters in the received order, compared character by character with a second, independent copy (Kanripo KR1b0001).
- The source page mixes in twelve chapters that aren't part of the received text: versions from the Tsinghua bamboo slips and similar finds, in modern scholarly editions. They are left out.
- It prints 舜典 and 益稷 twice, once joined to the chapter before. Each is kept once, under its own heading.
- The editor's variant readings and corrections are removed, and the received wording kept.
- Where the two copies spell a character differently, the source's own spelling stands.

### The Hitachi Fudoki (18 Dec 2026)

常陸國風土記 is packed whole, with the abridgement marks of the old manuscript (以下略之) kept. Seven 〓 stand where the edition itself has a gap; they aren't filled in.

### The Laws of Manu in Sanskrit (18 Dec 2026)

मनुस्मृतिः is packed: 12 chapters, every line found whole in the source, and no passage missing against a second copy (GRETIL, used only to compare). Editors' cross-reference numbers and one variant reading are removed. A few verse numbers repeat because the edition numbers verses found in only some manuscripts that way.
The Vishnu Purana is complete too but held: many chapters carry scanning mistakes, so it goes to the proofreading phase.

### Non-commercial sources (18 Dec 2026)

Every downloaded page was searched for a non-commercial notice, in seven languages.
- The Sanskrit Mahanirvana Tantra (Muktabodha, CC BY-NC 4.0) is dropped until there is a clean copy.
- Dostoevsky's "Петербургская летопись" had such a notice on its Wikisource page. The library that wrote it, ilibrary.ru, now states the work is in the public domain and free for anyone to use, so the text comes from there. It is word for word the same.
- Seven Danish, French, German and Spanish downloads are Google scans whose cover page asks for non-commercial use. None of them is packed now, and no packed book contains that page. Two had been packed until 19 Dec: De l'amour (since rebuilt from a clean copy) and Le Livre des médiums (taken out).
- "Advance Australia Fair" now has the current official words first (2021 wording) and McCormick's 1879 original second. Robert, 16 Dec, 19:40 UTC: "I still want all national anthems on the platform. If anybody complains and wants to take it down, they can come to me, but we only put the ones that are fully official". The government's own page refuses automated reads, so the words come from Wikipedia. decanthems loads once more after the main batches.

### Raw scans and layout (19 Dec 2026)

- Twelve French and Spanish books in decgallica were raw machine-read scans, never proofread. The word check compares a book with its own source, so it could not see the misreadings. None had loaded.
  - Five are rebuilt from proofread copies: La Lozana andaluza, Les Caves du Vatican, Les Compagnons de Jéhu, La verdad sospechosa and De l'amour. Editors' essays, notes and contents pages are left out.
  - Seven are out of the pack until they are proofread (see dropped-on-load.csv): Mariana Pineda, Dogme et rituel de la haute magie, Farces et moralités, Le Livre des médiums, Le Maître de forges, Les Rois thaumaturges and Voyage en Icarie.
- The 57 Pali books were rebuilt with the edition's own verse lines and paragraphs (pali.py). The words are the same.
- 104 Bibles and Bible books had raw verse codes ("001:002") and hard line breaks. They now have a heading for each chapter, a line for each verse and story chapters named after the Bible's books (verses.py, relayout.py). Every word was compared before and after. Left out: the e-text's credit line, the World English Bible translators' footnotes in braces, the note numbers in the Spanish gospels (their notes were not in the book) and two notes in the Swedish Bible. Verses an edition doesn't print, such as Acts 8:37, have no number.
- Five King James editions from different e-texts stay as separate books. They differ only in small details.
- About 185 poems had lost their line breaks: some pages keep a poem in a preformatted block, which had been run into one paragraph, and in twelve poems every line had become a paragraph. The breaks now come from the source page (relines.py). Only white space changed. Two Polish carols also lost Wikisource's own introduction.
- 20 books are out because pages of the scan have never been typed in at Wikisource, so the books are not whole (missing_pages.py; see dropped-on-load.csv). Two collections lost only the piece concerned. 11 of the 20 were in packs already sent to staging; decrepair withdraws them there (Robert, 30 Nov 2026: a book that can't be fixed is removed entirely). Withdrawing deletes nothing.
- The second load batch stopped after 106 of 1,524 parts: the database refuses "zh-TW" as an original language. The loader now keeps "zh" there. 76 other books had a code the site can't use ("eng", "en; la", "xx"); they have the right one now, and build-load-sql.py refuses such a code before a load starts.
- decrepair carries the books that changed after their pack had gone to staging. It loads after the main batches.

## Rights and page marks (19 Dec 2026)

- **Rights notices read in all 119,363 downloaded files.** Ten books came out: five modern gospels "for Readers" (copyright 2002), a 2004 edition of Tyndale's Jonas for non-commercial use only, three Robert Shea novels (1989 to 1991) and Robert Sheckley's "Bad Medicine" (the file claims 2003). The four that had loaded on staging are withdrawn through `works-decrepair`. Old "all rights reserved" lines on editions now in the public domain are no bar.
- **Page numbers.** 49 books still had the printed page numbers in the text, as `{36}` or `[Pg 36]`, often in the middle of a sentence. `marks.py` takes them out only where they climb one by one, so CO2, powers and footnote signs stay. Empty picture signs ("[Ilustración]") are out of 19 more. The script stops if anything but the marks changes.
- **Sacred texts added:** Griffith's Ramayan, both English Eddas (Bellows; Thorpe and Blackwell), Sunan Abi Dawud (all 5,274 hadiths, in order) and five full tracts of Rodkinson's Talmud. The other tracts are not on Wikisource.
- **More sacred texts:** the Egyptian Book of the Dead (Renouf and Naville, 182 chapters), and two Vedas in Sanskrit: the Shukla Yajurveda (40 chapters, 1,975 verses) and the Atharvaveda (all twenty books). The source mixes the Vedas with commentaries, word-by-word copies and indexes; only the text itself is kept.
- **ब्राह्मस्फुटसिद्धान्तः is withdrawn:** Wikisource took it from a collection that allows non-commercial use only, and it held 5 of the 24 chapters.
- **Three books that changed after loading** (Aeschylus, and the Iliad and the Odyssey in Spanish) are in `works-decrepair`, and so is the Chinese Undine, which had a spam line in it.
- **The Wikisource helper signed its requests with the project's name and public contact address.** It now uses a generic name, as the rule says. Nothing personal was sent.

Four more sacred texts are complete and packed:

- **Samaveda (Sanskrit):** 17 chapters, all 1,875 verses in order. Verse 1315 was missing from the plain page and comes from the accented copy on the same site, accents removed.
- **Mishnah (Hebrew):** 63 tractates, 4,192 mishnayot, from the printed-editions pages. The vocalised edition by a living rabbi was left alone.
- **Sunan al-Tirmidhi (Arabic):** all 3,956 numbered hadiths. The first download had followed only the first page of each book. Three hadiths have no number of their own in the source (46, 249 and 3215) but their text is there.
- **Sunan Ibn Majah (Arabic):** 4,485 hadiths, none missing. A broken fragment of three words after hadith 4403 is left out.

In both hadith books, gradings added by modern editors are left out. Sunan an-Nasa'i is not added: the source has only its first few books.

**The Zohar (Aramaic)** is complete and packed: 129 chapters by Torah portion, about 860,000 words, with every printed page of the three volumes present.

- It uses the unvocalised text. The vocalised edition follows the Sulam commentary (its author died in 1954) and was left alone.
- Footnotes and asides by the site's own editors are left out. The notes "missing here" belong to the traditional printed text and stay.
- The site's editors had made 14 small documented corrections to the wording. They are kept, as the source has them.
- Small drawings of letters show as [ציור], the sign the source itself uses for a drawing.
- A table of the 72 names, made by the site, is left out.
- Upanishads in Sanskrit (sa-dec-upanishadah): all 108 of the traditional list, 120 chapters, about 159,000 words. The index page alone held no text; each Upanishad comes from its own page. Two pages held the wrong text (Narayana had a hymn with a Marathi commentary, number 104 repeated number 13) and one was badly typed (Bhavana), so those three come from the printed collection of 120 Upanishads on the same site; there, words run together at line ends were separated and five misread letters corrected. Left out: Shankara's commentary in the Taittiriya, two commentaries in the Advayataraka, a Hindi translation in the Surya, editors' variant readings, and second copies of the Maitrayani and Mahanarayana on the same page. About 600 letters left in typing code were decoded to the letter they stand for. One phrase skipped by the Taittiriya page (2.8) was filled from the printed collection. Every Upanishad was compared stretch by stretch with that collection: nothing missing.
- Web and wiki code that showed as text was taken out of about 250 books (19 Dec 2026): raw tags (28 Pali Canon books among them) became italics, bold or a scene break; bold typed =like this= became real bold; long vowels typed [=a] became ā; wiki headings became headings; ``quotes'' in the Burmese Bible became “quotes”. No words changed. Scripts: code_tags.py and leftovers.py. Angle brackets and equals signs a printed editor set himself are left alone.
- Older live books repaired from their own source: Vineta by E. Werner gets its whole second half (52,000 words; the November load had only part one), and L'Ex-voto, Vingt ans après, Rok na vsi and Nekrasov's Who Is Happy in Russia get back a few words the source's templates had swallowed. They go out again in decrepair.
- Dropped: the Akilathirattu Ammanai in Tamil, only 3 of 17 parts are on the site.
- Atharva-Veda in English (en-dec-atharva-veda-samhita-whitney): Whitney's 1905 translation, revised by Lanman, from the proofread scan pages on Wikisource. It replaces Griffith's, of which the site has one book only. All 588 hymns of books 1 to 19 and 4,885 verses; the count matches the Sanskrit text we already have, hymn by hymn (the two editions split some long hymns differently). Whitney did not translate book 20. The translation only: the critical commentary, book introductions and indexes are left out. Eleven mistyped verse numbers and two mistyped words were set right. Words in round brackets are the Sanskrit Whitney gives himself; half brackets are Lanman's additions.
- A label from the page-bundling helper had replaced the page title in 25 books (10 Japanese and Hebrew, 13 Chinese, the older Breton "Ar en deùlin" and the Italian Aida). Those title lines and the site's own header lines are out. In 14 Chinese anthologies a Wikisource list page ("several works have this title") stood where the author's piece belonged: the real pieces are in now, fetched from their own pages. The helper no longer puts a title on bundled pages.
- Bhagavad Gita in Sanskrit (sa-dec-bhagavad-gita): 18 chapters, 700 verses, numbered without a gap. The first download had come back almost empty for 17 chapters, so it had never been built. The ten commentaries printed between the verses are left out.
- Ramayana in Sanskrit (sa-dec-valmiki-ramayanam): all seven books, 645 cantos, one chapter each. Verse numbers checked canto by canto: 65 mistyped numbers set right; where the edition itself skips a number it stays. Two couplets the page leaves out (2.24.23-24 and 2.32.4) are back, read in two printed editions on the same site. Recording credits, web links and two modern glosses are out. Cantos 48 to 88 of book 2 carry typing slips and go to the proofreading phase.
- Numbered lists: the converter dropped the numbers a browser draws in front of list items (verse numbers of the Meditations, stanzas of the Hymn to Liberty, articles of a constitution). The converter now writes them, and 3,685 numbers are back in 51 packed books. A list is only numbered when every item is found, in order, in the book.
- The web player's line "Audio playback is not supported in your browser" is out of the hymns that carried it.
- Urantia Book (en-dec-the-urantia-book): foreword and 196 papers from the 1955 first printing, about 1.09 million words. Every entry in the book's own four contents lists was checked against the section headings. One keying slip ("woman}") read as a comma.

### Invisible characters (19 December)
- 5,239 invisible control characters left over from old Windows and Mac files are put right in 100 books (lost dashes, quotation marks, accents and ligatures). Each book's character table was chosen by reading the characters in context, for example the Mac table for Wives and Daughters.
- 36 of these books were already on staging, so they also have a copy in the decrepair pack (200 rows now).
- Characters already lost at the source ("�") remain in fourteen books and are settled book by book.

## Two English Korans rebuilt, typed rules tidied (19 December)

- Sale's Koran is rebuilt from its source text: all 114 suras, with the translator's own numbered notes under each sura. About 26 notes have no mark in the source text, so they sit at the end of their sura without one. The index is left out. The translator is now named as George Sale.
- Rodwell's Koran is rebuilt: all 114 suras in the translator's own order, and the notes that had been lost are back.
- Both keep the translators' notes, because those notes are part of the published work.
- 1,729 separator lines typed as underscores are removed or turned into a proper scene break in 80 books. Books already loaded also have a copy in decrepair.

## Lost chapters and prefaces put back (19 December)

- Fault: in some books the step that takes off title pages and catalogue text had also taken real text, mostly a first chapter (science fiction stories above all), an author's preface or a chapter beside the notes.
- Every December book of that source was compared with its source file. 1,642 books with a gap were read one by one: in about 1,000 the gap was rightly cut (contents, adverts, other people's introductions); 645 books had lost text of the author's own, 26 million letters in all, and have it back.
- Every one of the 645 was then read by eye for order, titles and stray lines. 347 were finished by hand. A last comparison with the earlier packs looked for paragraphs lost on the way.
- The cleaner had also dropped any paragraph that names Gutenberg the printer. The rule now only takes the catalogue's own lines; 30 such paragraphs are back in 22 books.
- Footnotes that stood as separate chapters after each chapter now close the chapter they belong to (about 170 books). Publishers' lines and transcribers' notes are out, and signatures with place and date close the preface they sign.
- Left out on purpose: second stories printed in the same magazine issue, translators' and editors' introductions and notes.
- Wells's A Modern Utopia and Strindberg's Inferno and Legenden are divided by their real chapters instead of by every small heading.

## Mahabharata in Sanskrit (19 December)

- sa-dec-mahabharatam: the Kumbakonam edition, all 18 parvas, 2,315 cantos, about 1,016,000 words, one chapter each.
- Lines the site had skipped were found by comparing canto by canto with scans of the same edition and put back; 20 cantos were typed from the print. Misprints of the edition stay as printed.
- Not checkable against a scan, so checked by verse numbers only: the Virata parva (78 cantos), 3.299 to 3.315 and two lines of 12.139.

## Twenty books rebuilt with their real chapters (19 December)

- Wallace's Island Life lacked chapters IV to VIII: the plain text edition it came from lacks them too. It is rebuilt from the web edition of the same source, 35,000 words longer.
- Nineteen more books were cut at every small heading, or had chapters that were only a signature or a title. They are now divided by the chapters of the printed book: The Testimony of the Rocks, Isis Unveiled, Zoonomia, John the Baptist, the discourses on the Gospel of St. John, The Bible and Polygamy, Wanda, Ilmasota, A Plain Introduction to the Criticism of the New Testament, The Revision Revised, The Golden Bough, Franklin's Memoirs and his letters on electricity in French, Aeschylus, Voltaire's Philosophical Dictionary, Strauss's Life of Jesus, Le monde tel qu'il sera, Psychologische Typen and Occasion for Disaster.
- Works printed in two or three volumes hold all their volumes in one book. The volume number is out of the titles of Zoonomia and Franklin's Memoirs.
- Each book was compared word by word with the earlier pack. Only contents lists, title pages, adverts and other people's memorials are missing.
- Chapters over 95,000 letters are still split into parts because of the chapter limit.
- Books already on staging get a copy in decrepair before the last repair run.

## Sikh scripture, author names and the load order (19 December)

- pa-dec-guru-granth-sahib: the Guru Granth Sahib in Gurmukhi, all 1,430 pages, 60,555 lines. pa-dec-dasam-granth: the Dasam Granth in Gurmukhi, all 1,428 pages, 67,758 lines.
- Both come from the Shabad OS database (MIT licence, credited in the source line). The reading pause marks that the database adds (dots, commas, semicolons) are left out because they are not part of the scripture. Every other letter was compared with the source: no difference. The page numbers of the standard edition stand as small headings.
- The Dasam Granth is marked 16 plus because some of its tales are about seduction and adultery.
- 31 author names were misspelt or had library codes in them ("Heine, Heinrich", "Traditional (ar)"). They are corrected in the packs and the tags.
- nl-dec-wilhelmus opened with a modern article about the word "Duits". That is out. The present text and the original text are now two chapters.
- The load order changed: packs whose books are still being repaired load last, so that the repaired text is what reaches staging.

## Real chapters in 281 books (19 December)

- A scan for very short chapters found 285 books where a line inside the text (a picture caption, a table heading, a letter's signature, a publisher's line or the second line of a title) had been taken for a chapter of its own. Each was compared with the web edition's own headings and the unclear places were read by eye.
- About 1,600 false chapters are joined back into the text they belong to. Split titles are whole again, mottoes stand at the head of their chapter, dedications are kept under "Dedication". Only title pages, publishers' lines, adverts and contents lists were dropped.
- Creation Myths of Primitive America is rebuilt: its myths had all been titled "PERSONAGES", now each carries its own name. The plays in The Tragedies of Euripides now open with their names.
- Books in packs that were already loaded go to staging again through the repair pack.

## More scripture and the rescued classics (19 December)

- Midrash Rabbah in Hebrew: the four parts that are complete at the source. Six parts wait for scans.
- he-dec-talmud-bavli: the Babylonian Talmud in the original, 36 tractates, every folio side present. Shekalim has no Gemara text at the source and is left out. Passages that were restored after censorship stand in square brackets.
- en-dec-the-maya-chronicles: Brinton's edition with all its notes. en-dec-the-great-learning-and-the-doctrine-of-the-mean-legge: Chinese and English.
- Pack dectopup: 49 books that were on the dropped list only because the plain text was missing at the source. The same source has a web edition of each, so they are built from that: Beowulf, the Volsunga saga, Heimskringla, the Nibelungenlied, the Mabinogion, the Tain, Kanteletar, Sappho, Shakuntala, Ollantay, The Art of War, Grimm complete, the twelve coloured fairy books, six more folk tale collections, Burton's Thousand Nights and a Night in ten volumes, Nostradamus, Newton's Principia, Boole's Calculus of Logic, Le Chevalier d'Harmental and four science fiction novels.
- Left out on purpose: title pages, contents lists, adverts, indexes of page numbers, transcribers' notes. In the Tain the notes that only say which manuscript a word comes from are left out, the translator's own notes are kept.
- Formulas in Newton and Boole were pictures with the formula written behind them. They are now plain text. Newton's diagrams are not shown, and the blurb says so.
- Letters that the source files had garbled in five of Burton's volumes are put right (Arabic names with accents).
- Burton's volumes are marked 18 plus because of their notes.
- The Art of War (translator died 1958) and the four science fiction novels follow the same country rules as the other US-only books. The Tain is hidden in the countries with longer terms.
- Still dropped: Chess Fundamentals (the boards are only pictures), Einstein's Nobel lecture (the English translation is from the 1960s and its rights are not clear), eleven works with no web text.

## Authors' prefaces, misnamed chapters and adverts (19 December)

- 74 prefaces, introductions and dedications that the authors wrote themselves had been cut together with the editors' ones. They are back (Wells, Locke, Bacon, Mill, Kant, Tolstoy, George Sand and others). Forewords by translators, editors and publishers stay out.
- 213 chapters carried the author's name as their title. Where the source has a real title the chapter now has it and the author line opens the text. Where the name was a signature it is back at the end of the letter or preface it signs.
- Publishers' adverts and book lists are cut from the end of 13 books.
- Rebuilt from the web edition with their own chapters: Captivating Bible Stories, The Great Doctrines of the Bible, The Stories of El Dorado.
- Small repairs in The Gilded Man, Comte's sixth volume, Contes du pays d'Armor, Sale's Koran and four short texts.

## Duplicates and missing endings (19 December)

- Every book was compared with every other in its language. 38 copies that had not been loaded yet are taken out of the packs (and their tags), the fuller text stays. They are in dropped-on-load.csv as "Duplicate of <id>". Scriptures in different translations, and different versions of the same work, stay.
- Copies of the same text that are already on staging are left alone: unpublishing them needs the owner's decision.
- 16 books had lost their last part or an appendix and are rebuilt from the web edition with the printed book's own chapters: Echoes from the Sabine Farm, Ovid's Metamorphoses I to VII, Chapman's Iliads, Incidents in the Life of a Slave Girl, Our Nig, The History of Mary Prince, Hegel's Philosophy of Mind, The Silesian Horseherd, Superstition in All Ages, The Witch of Endor, The Causes of the Corruption of the Traditional Text, The Acts of the Apostles (two lost chapters), Mercia, The Moon Hoax, Three Unpublished Poems, Wives and Daughters.
- Greek words in The Causes of the Corruption of the Traditional Text are now in Greek letters. They had been written out in Latin ones.
- Six of these books are on staging already and go there again through the repair pack: the Sabine Farm, the Ovid, the Chapman and the three books in decaawomen.

## Footnotes, margin notes, italics and Greek (19 December)

- 439 books still carried the plain text editions' marks "[Footnote 1: ...]" in the middle of the text, 26,298 of them. Each note now stands under "Notes" at the end of its chapter and its number stands where the note belongs. Notes that the source prints at the end of a volume went back to the chapter that cites them. For 158 notes the source has no mark, so the note's old place carries it.
- 16,999 margin notes ("[Sidenote: ...]") are now lines in italics before the paragraph they stand beside, or in square brackets inside it.
- About 69,000 pairs of underscores around words are now italics, in 1,741 books. Lines drawn with underscores between sections are scene breaks. Tables and drawings made of them stay as they are. Every letter outside these marks was compared before and after: no difference.
- 1,998 Greek passages that stood in Latin letters have their Greek letters back, taken from the web edition of the same book. 1,685 stay in Latin letters, in italics, because the source has no Greek.
- la-amphitryon has a new, clean source (the edition of Leo). The old one was an unproofread scan.
- en-dec-mahatma-gandhi-selected-works-e92b34ec is withdrawn: the source is an unproofread scan with lost words.
- en-dec-kubla-khan-and-other-poems: the withdrawn copy is now withdrawn in both packs that hold it.

## Load batch 4 and typing marks (19 December)

- Run 50464815415 loaded decromanian and stopped in decrussiana: three chapters hold editors' additions in angle brackets ("<Повесть>"), which the database takes for web code. They now stand in ⟨ ⟩. decrussiana, decrussianb and decspain load again as their own batch.
- The database's own chapter rules (no web code, no unsafe links, at most 100,000 characters) now run over every pack before a push: 0 chapters refused.
- Typed marks for bold (=word=), spaced type (+word+) and the second typeface (~word~) are cleaned in 133 books: 1,565, 8,828 and 4,831 places. 83 page marks are out.

## Page numbers, joined words and second copies (19 December)

- Printed page numbers are out of the running text in Cosmos (330), Insectivorous Plants (456) and Miscellaneous Writings (201). The section marks of The Republic of Plato stand in square brackets. 61 remarks by the people who typed the books are out.
- ro-dec-critica-criticii: about 110 joined words are separated again; no letter changed.
- Hurlbut's Bible Lessons is rebuilt from its web edition, so the pronunciation marks are real letters.
- duplicates-on-staging.csv lists the books that are on staging twice, with the entry that should stay. The next section says what happens to them.

## Books that overwrote each other, and the delete step (19 December)

- The loader found a book by its title and author alone, so 96 groups of books that shared both replaced each other's text. Some of this dates from the November and 12 December loads: the English entries for Hamlet, Henry V and Richard II hold the French translation, and Coriolanus, Cymbeline, Macbeth and Othello the German one. The tags and Story Atlas loaders had the same fault; five German atlases share an entry with the English play.
- All three loaders now find a book by title, author, language and translator (pg_temp.find_classic). scripts/classics/find-classic.check.sql proves in a throwaway database that a French and an English edition both survive, and classic-finder.test.ts keeps the three copies the same.
- A translation into another language keeps its plain title ("Hamlet", "Macbeth"). 72 books that share language, title and author with another have a title that names the translator, edition, year or state, or their own title from the source page.
- The translations are separate books, as the French and German plays already were. They are not linked as language editions of the original: the platform sets that link only when a book is created, so a live book can't get it, and it ties each chapter of an edition to one chapter of the original. `editions-brief.md` has the change this needs.
- An entry that took its source link or translator credit from the other book gets its own back ("replaces_source"); one that staff saved stays.
- The books of these groups that are on staging load again at once, in their own pack (works-decowntext), so each entry gets its own text. The others load right the first time.
- 15 rows were a second copy of the same text under the same title. They are out of the packs; nothing had to be deleted for them.
- The lyricist of one Brazilian town had been copied to the town of the same name in another state. 22 hymns now carry the name their source page gives, or "Unknown lyricist" where it gives none.
- The loader has a delete step for second copies, approved by the owner on 19 December. It deletes a copy only if the entry that stays is live and has all its chapters. works-dupdelete holds 21 of them and loads last. One of them, the short volume of Tolstoy's What to Do?, has the owner's separate approval of the same day. Their rows are out of the other packs and the tags, and dropped-on-load.csv lists them.
- The same pack deletes 24 incomplete books that are hidden and have no full free source (owner's approval, 19 December, 13:26 UTC). They have no copy to keep, so the loader deletes one only while none of its chapters is live (`"hidden": true`). Nine more hidden books are out for other reasons: the owner approved deleting five (see the next section) and four can be completed later, so they stay hidden.
- Pairs that looked alike but are different versions both stay: Rip Foster, Métella, Réflexions sur Rousseau, Blecher's Întâmplări, 玉壺野史 and 玉壺清話, two editions of the Rubaiyat, and Bobadilla's selected works beside Rojeces de Marte.
- 127 books had their author's name corrected after they were loaded. Their rows carry the former name (`was_author`), so the loader finds the live book and moves it to the corrected author instead of adding a second copy.
- 68 tag lines of duplicates dropped earlier were removed: they would have tagged the book that stays with the wrong list.
- `editions-map.csv` will list each translation and its work.
- Typed powers and abbreviations (`10^{-11}`, `S^{r}`) became real superscripts where every sign has one, in 73 books. The rest, mostly formulas, stay as their source types them. Page numbers came out of Lysistrata (Latin) and Lucian's Dialogues.

## Incomplete sets, volume order and repeated text (19 December)

- The owner's rule of 19 December, 13:29 UTC: what can't be published is deleted, and an incomplete series isn't published. A numbered volume of one work stays only if the set is whole or can be completed from a free source. A book that was published whole under its own title stays, and so does a selection.
- 199 multi-volume books were checked. 13 volumes of incomplete sets that are live, or were, are withdrawn by the repair pack and then deleted. 15 that were not loaded yet are out of the packs. Eight books are to be completed from free volumes in a pack of their own.
- Five books go for copyright or at the owner's word: Shaman, two Saracen novels, Bad Medicine and volume 1 of La Medeleni. The Assamese life of Śaṅkaradeva goes because 9 of its 17 chapters are raw scanner text. works-dupdelete now has 64 rows, each logged in dropped-on-load.csv.
- The volumes of six joined books stood in the wrong order: The Secret Doctrine, Pausanias, Plutarch's Essays, Luther on Genesis, Lulu's Library and The Life of Charlotte Brontë. They are in order now.
- Some books held two or three editions of the same text one after the other: The Descent of Man, The Variation of Animals and Plants, The Evolution of Man, Notes on Nursing, Makrygiannis's Memoirs and The Nature of Despotism. Each keeps one whole edition, and the source link names that one.
- Some collected works repeated their single pieces. A piece went only where its text still stands elsewhere in the same book.
- 320 chapter boundaries repeated the last page of the chapter before, because one scanned page held the end of one chapter and the start of the next. Each is cut at the new chapter's heading. The Pali texts repeat themselves by design and were left alone.
- Website menu text and category marks are out of eight books.
