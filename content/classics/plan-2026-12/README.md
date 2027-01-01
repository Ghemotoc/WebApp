# Classics to load, December 2026

What it is: the work list for the December 2026 bulk load of classics, exported from the Claude
Sheet "Classics: works to load" (the one source of truth for every classic, Robert, 16 Dec 2026).

- `to-load.csv`: every row with status "To add" (20,567 works: 18,318 free worldwide and 2,249
  free only in the US, hidden elsewhere). Columns: Status, Group, Language, Title, Author,
  Author died, Kind, First published, Source, Hidden in, Id, Note. Source is a Wikisource or
  archive.org URL, or "Catalogue <ids>" for the plain-text catalogue (never name that catalogue
  in a credit: credit "Source edition: <year>").
- `removed-not-found.csv`: 4,696 rows taken off the list because no free text or no proof that
  the author died by 1955 was found (Robert, 16 Dec 2026, 19:01 UTC: "If you don't find, remove
  and say so").

Rules every pack follows (content/classics/README.md and the classics memory):
- Word for word: only formatting may change. Each work is compared with its source before it is
  packed; a work that fails is fixed, not skipped.
- Only the author's own notes; never an editor's or translator's.
- Author (and translator) died by 1955, or an open licence. Free somewhere means it loads, with
  `hidden_in_countries` where it is still protected (the Hidden in column).
- A religious book's writer is the tradition's name; anthologies are edited by Robert Stănescu.
- Sade's two works and other Adult works load as Adult only with the 18+ box; hidden in CA and AU.

How it was built: `scripts/classics/list-2026-12/` (build_library.py, resolve.py, build_tabs.py,
build_dashboard.py). The inputs live outside the repository; these copies are a record.

## Anthology contents

- `anthology-members-ro.csv`: every piece in the 151 Romanian anthologies (6,824 pieces), one row each, with its ro Wikisource page.
- `anthology-members-regions.csv`: every piece in the 648 regional "selected works" anthologies (Asia, Latin America, Caribbean, Arabic and Persian, Sub-Saharan Africa), with its source page and Wikidata id.
- `carol-members.csv`: the carols that make up the 14 "Under the Same Star" volumes, one volume per language.
- Each `anthology` value matches a `Title` in `to-load.csv`.

## Anthems to re-check (16 Dec 2026)

`anthems-recheck.csv`: the 393 anthems outside Brazil that were removed for "no free text". Status A (lyricist died by 1955) and B (anonymous, published by 1955) are free: find the words in the original language (the Wikipedia pages listed, then any Wikisource) and load them. Take the original-language text only, never an English translation unless the translator died by 1955. C and D wait for Robert's decision on modern anthems.

## Modern anthems: load everywhere (Robert, 16 Dec 2026, 19:38 UTC, decision card)

Anthems with a living or recent lyricist load and show worldwide (no hidden countries); if a lyricist or heirs claim, the anthem comes down. This covers status C and D in `anthems-recheck.csv` and the 3,865 Brazilian town and state anthems in `anthems-modern-pt.csv` (each with its pt Wikisource page). Leave out songs of micronations and private groups (not a country, region, town or institution), and anthems of banned regimes (Horst-Wessel-Lied stays out).

## Spain (16 Dec 2026, Robert: "Spanish works are still a bit low")

`spain.csv`: 664 rows of works from Spanish authors (born in Spain or Spanish citizens) who died by 1955, from Spanish Wikisource via Wikidata, not already live or listed. Authors with more than 10 pieces become "<author>: obras escogidas" (53 anthologies, members in `anthology-members-spain.csv`, 3,293 pieces). Hidden in: MX for deaths 1926 and later; ES and CO for deaths 1946 and later. One author label came back as a Wikidata id (Q185085): look up the name before packing.

## Cover labels without translators (LABELS-1)

Robert, 23 Dec 2026: "On the tags we should never have the translators." `label-fixes.json` holds
each corrected label (new title and/or author, and an empty translator credit filled from the
source page, with the link), and `label-fixes.csv` lists every pack row before and after, with what
is live, what is still to load and the unsure cases. `scripts/classics/dec-load/labels.py` applies
it to the packs (keeping the old label as was_title / was_author) and the tags list, and writes
`works-labelfix.jsonl.gz`: labels_only rows for the books already on the site. It is safe to run
twice; run it again after any pack is rebuilt (decrepair). works-labelfix runs before dupdelete
and TAGS2.

## decbatchrepairsb: part two of decbatchrepairs

- `works-decbatchrepairsb` is the second half of decbatchrepairs, with the same kinds of repair: text and title
  repairs built from the live state after decbatchrepairs loaded (1 Jan 2027). Whole rows: Mithridate's cast
  lines, Dom Casmurro chapter CXXII, Postuma's missing poems, letter headings put back into the text of 11 free
  books, Farm Legends cut by its poem titles. Patch rows: numbered lines in 21 books. Title rows: part names in
  8 books and 4 title rows held back from decbatchrepairs. Its builders are build_batchplays, build_batchgapchapters,
  build_batchletterheads, build_batchpoemcuts, build_batchpartnames and build_decbatchtitles.

## decbatchrepairsc: the checked part two

- `works-decbatchrepairsc` is what loads of part two: the 46 rows of decbatchrepairsb that Quinn read (commit
  0d94bcd0f), byte for byte, without the whole rows of Equiano and A Modern Mephistopheles (they go with the
  headings), plus the Little Saint Elizabeth title row held back from decbatchrepairs (twin check dc345d1d4).

## decbatchheadingsb: the four checked heading books

- `works-decbatchheadingsb` is what loads of the headings: the rows of Considerations on Representative
  Government, The Wars of the Jews, Equiano and A Modern Mephistopheles from works-decbatchheadings (commit
  22518164f), byte for byte. King Arthur (its Prologue is missing) and A Record of Buddhistic Kingdoms (half of
  Legge's notes are missing) wait for a later file.

## decbatchbooks: the first Nina and George books

- `works-decbatchbooks` holds Nina and George list books that are free in every country on 1 Jan 2027, and only
  those (the rest wait until the book files leave this repository): Taylor's The Principles of Scientific
  Management (1911), Durkheim's Les Formes élémentaires de la vie religieuse (1912, in French, with all of his own
  notes written from the page's HTML, italics kept) and the Manifest der Kommunistischen Partei (London, 1848).
  Le Suicide (1897) waits for a later pack: its tables are being rebuilt as readable lines.
  Built by `build_decbatchbooks.py` (the catalogue texts) and `build_decbatchbooks_ws.py` (Wikisource).
- `scripts/classics/status/nina-george.tsv` has one line for each title of the list that is free everywhere;
  lines of works closed in any country are kept off this public repository.

## decbatchheadingsc: King Arthur's Prologue and Legge's notes

- `works-decbatchheadingsc` holds two rows of `works-decbatchheadings` with text only added, from the same
  catalogue file: The Story of King Arthur and his Knights gets its Prologue back between the Preface and PART I
  (it stood after the list of illustrations, which the builder dropped whole), and A Record of Buddhistic Kingdoms
  gets Legge's NOTES block back under each of the 20 chapters that lost it (the translator's own notes of this
  translation); its CHAPTER XL, which came from a second edition joined at the build of 16 December, takes
  the text of its own catalogue file. Built by `build_decbatchheadingsc.py`, which checks that no word of the old row goes or moves.
- The builder (`pg_text.py`, tests in `test_pg_text.py`): a contents or illustrations section ends at its first
  paragraph of running text; Prologue and Epilogue are headings; a chapter heading in capitals may run over
  several lines; titles keep up to 200 signs.

## Packs that must not load

- `works-decbatchrepairsb`: replaced by works-decbatchrepairsc.

- `works-decbatchheadings`: replaced by works-decbatchheadingsb.

- `works-decrecutlettersc`: built from rows without the loaded patches, so it would undo them. Its books are in
  `works-decbatchrepairs`, built from the live state (1 Jan 2027).

## decbatchprologues (built 1 Jan 2027, not loaded)

What the author wrote, put back where it stands in the book's catalogue file. Each row is the live row with
text added, nothing taken away or moved (checked in the builder, word for word and in order). Built by
scripts/classics/dec-load/build_decbatchprologues.py; 5 rows, 20 calls in 20 parts; sha256 f6b20e27c8527b5237f9267bba8356824b39d7d5db1c9b14fad1a515d0a39aa7.

| Book | What goes back | Words |
| --- | --- | --- |
| The Expression of the Emotions in Man and Animals | Darwin's note on the plates, as its own chapter "Note on the Plates" before the Introduction | 51 |
| The Heroes | Kingsley's note on how he spells Greek names, at the end of "My dear children" | 134 |
| The Gorgon's Head | Hawthorne's preface (Lenox, 15 July 1851), from its first sentence, as a first chapter "Preface" | 342 |
| Comic Tragedies | "A Foreword by Meg", after the title page and before the characters of Norna | 1,309 |
| The Secret Doctrine | Volume II: the Preliminary Notes on the Archaic Stanzas and the four continents, before "Note." and Anthropogenesis | 4,016 |

Left out for now: The Revision Revised (a page of quoted verdicts with no title in the file), three epigraphs with
no title of their own, the Appeal to the People (its dedication stands inside a contents list) and General
Catholic Devotions (its morning prayers are lost, and one of their lines stands live in another place). Books
hidden in any country wait for 22 January (The Gods of Mexico, The Radium Pool, Belcaro, Ruysbroeck).

In the same two rows, print line ends left inside prose (two spaces and a line break) are joined where the
file's line was full, that is where the next word would not have fitted within the right margin of the file's
block; verse, signatures, title lines and tables keep their breaks. The Secret Doctrine: 1,227 line ends joined in
716 paragraphs, 644 kept. Comic Tragedies: 31 joined in 10 paragraphs, 171 kept (title lines, stage directions,
verse). Only spaces change: the builder checks the words are the same.

## decbatchblurbstwo (built 1 Jan 2027, not loaded)

The Secret Doctrine, details only, no chapter touched. The live blurb called it "the second volume", but the row
holds Volumes I to III of the Third and Revised Edition (Vol. I 1893, catalogue 54824; Vol. II 1893, 54488;
Vol. III 1897, 56880); the source line named Volume II only. The blurb's first sentence now reads "Helena
Blavatsky's The Secret Doctrine in its first three volumes: Cosmogenesis, Anthropogenesis and the third volume
published after her death."; the source line names the three volumes and links Volume I. Built by
scripts/classics/dec-load/build_decbatchblurbstwo.py; 1 row, 1 call; sha256 98bd5971abf28d264497228e1ed8fe13886872d1af05e851c8f66ed4b6ec5c53.

## decbatchnotes (built 1 Jan 2027)

Author's and translator's notes that the readers had cut, put back from each book's own file, one book in each
part, nothing live removed or moved except the one Catholic Devotions line. Built by
scripts/classics/dec-load/build_decbatchnotes.py; 8 rows, 22 calls in 22 parts; sha256 038628fcf3899cb735a48ae9fcbe553fdc3ee8a71cb4d6169630d2e1c1571b40.

- Xenophon, tr. Dakyns: The Apology (27 notes, in the live "[N]" layout, in number order among the live notes),
  The Memorabilia (593), Hiero (192), On Revenues (88), The Polity of the Athenians and the Lacedaemonians (186):
  in these four each note stands after the paragraph that marks it, numbered again in each chapter, so each
  note goes after the live paragraph that stands last before it in the file and marks its number.
- The Sand-hills of Jutland and other tales, tr. Bushby: 9 notes, at the end of their story, above the next
  story's title.
- General Catholic Devotions: the morning prayers from the file, under "### Morning Prayers", before
  "### OFFERING"; the live "I rise in the name of Our Lord..." line moves from under "At the Blessing" into them.
- The Secret Doctrine: verse 5 with its lines I and II (Volume I) and verses 47 and 48 (Volume II), above their
  commentary. Built on the row as decbatchprologues left it, so it loads after that pack (loaded 1 Jan 2027).
  Its details are still the old ones, so decbatchblurbstwo loads after this pack, never before.
- In Dakyns' notes a word broken at a hyphen at a print line end is closed up (ill-proportioned), and 68 notes
  already live that kept print line ends (Memorabilia 39, Hiero 12, Polity 17) take the file's joined note, with
  the same words; a note the file sets as verse keeps its lines.

## decbatchnotesb (built 1 Jan 2027, not loaded)

The second notes file, built like decbatchnotes by scripts/classics/dec-load/build_decbatchnotesb.py; 2 rows,
one book in each part; sha256 390bad2dd188cc1bd3b68597a49d05d6c2be322f1adf5b93653f4c8ca0426a92.

- Apology, Crito and Phaedo, tr. Cary: Cary's 30 notes to the three dialogues (1 to 11, 25 to 44; note 33 has
  no mark in the live text), each at the end of its chapter in the live "[N]" layout. The notes 12 to 24 belong
  to the editor's introduction to the Phaedo and are not added.
- Letters of Pliny, tr. Melmoth, revised by Bosanquet: the 116 lost notes signed "M." (Melmoth's), at the end of
  each chapter, above a closing letter heading. The unsigned notes are left out until it is clear who wrote them.

## decbatchnotesc (built 1 Jan 2027, not loaded)

Lost notes of the author or the translator, built like decbatchnotes by
scripts/classics/dec-load/build_decbatchnotesc.py; 6 rows, 12 calls in 12 parts, one book in each part;
sha256 7182dd9083569c5b7da8eeb974d758a83deebdbe8dbaf9bdfc45fe84ae22e5ad. Where a file numbers its notes again, a mark takes the first note of its number after it.

- Herschel, Preliminary Discourse (54897): 62 notes; the author's own book, no editor or translator named.
- Verne, Sukelluslaivalla maapallon ympäri (48255), tr. Joutsen: 25 notes, the translator's signed "Suom. huom.".
- The Nicomachean Ethics (8438), tr. Chase: 226 notes; note 20 reads "I have therefore retained the Greek term".
- Xenophon's Sportsman (1180) and Symposium (1181), tr. Dakyns: 332 and 189 notes.
- Livy, books 1 to 8 (19725): 155 notes; "LITERALLY TRANSLATED, WITH NOTES AND ILLUSTRATIONS, BY D. SPILLAN". The
  notes whose Greek the file gives as question marks are left out (10 marks).

## decbatchtitles (built 1 Jan 2027, not loaded)

Chapter titles that end in a contents-page number: the chapter began at the last line of a contents list.
Titles only (chapter_title_by_address), built by scripts/classics/dec-load/build_decbatchtitlespage.py;
3 books, 3 titles, 3 calls in 1 part; sha256 c4297bd5fb70d5f282c8ca5f833552c3ede3465f077c035ce6faee95929c33c6. Each new title is the heading the book's file
prints where the chapter starts: A Bible Hand (1), The Bible Story (129), Spinning-Wheel Stories (1).
Left out: books hidden anywhere (until 22 January), contents lists that stand as chapters (they go, with
the move guard), The Sand-hills of Jutland (split into its stories with the chapter repairs) and chapters
whose file prints no heading there (they go back into the chapter before them).

## decbatchspaces (built 1 Jan 2027, not loaded)

The space before a comma or a full stop, taken out where the book's own source (the cached Wikisource page)
has nothing but spaces there too; built by scripts/classics/dec-load/build_decbatchspaces.py. Patch rows
only, each change one run of spaces taken out; 19 books (es, pt, ro, fr), 589 spaces; sha256 f25f2f4dba4db6c5ade6b18653945a23a4b809abd36070484c1c32b573dfdf27.
Left out: books where a space stands for a lost note mark (the converter drops Wikisource note marks, see
scripts/classics/eu-download/tools/test_note_marks.py), places not found in the source, books without a
cached source and books hidden anywhere. Spanish speaker marks (".-") and French spacing stay.

## decbatchwsnotesb and decbatchwsnotesc (built 1 Jan 2027, not loaded)

Wikisource notes signed as the translator's or the author's ("Note du traducteur", "N. d. T.", "Nota del traductor",
"Примеч. переводчика", "Note de l'Auteur"), which convert_ws dropped with every other note; built by
scripts/classics/dec-load/build_decbatchwsnotes.py from the cached pages. Only the signed notes go in; a mark
goes after its word as \[n\] (numbered 1, 2, 3 in each chapter), the space kept before a comma or full stop
closes, and the note follows its paragraph. Only books with no note live and hidden nowhere. Whole rows with the
move guard; every live word stays in order (checked).
- decbatchwsnotesb, 7 books, 18 parts: Guerre et paix 5, Polikouchka 1, Quelques contes 3, Souvenirs de la maison
  des morts 1, Les Hauts de Hurlevent 9, Autour du sofa 4, Religion et morale 1.
- decbatchwsnotesc, 4 books, 4 parts: Жёны артистов 2, Viajes del chino Dagar Li Kao 4, Летающие острова 2, Vanka 1.
The converter now closes the space where a mark goes (close_space_before) and keeps more signs of the author's
and the translator's notes (scripts/classics/eu-download/tools/test_note_marks.py).
