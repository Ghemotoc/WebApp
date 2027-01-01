# Names for characters

The names on the pages "Character names" (S1-E3-28) and "Last names for characters" (S1-E3-34). The database holds them. These files are where they come from.

| File | What it holds |
|---|---|
| `first-names.csv` | `name`; `languages`, English labels with `;` between them, empty when nobody knows; `never_random`, `yes` for a name that no random choice shows |
| `last-names.csv` | The same three columns for last names. Only names with a known language: the others wait for a second load |
| `removed-last-names.csv` | `name`: a last name that was taken out and must not come back. The load takes it out of the database (S1-E3-40). The spelling only, never a reason or a person. `check-names.py` stops when one is in the list again |
| `languages.jsonl` | One language a line: its label, its address (`slug`), its letters in order, its own letters, and its words in the ten languages of the website |
| `first-name-meanings.csv` | `name`; `meaning`, English words from `meaning-words.jsonl` with `;` between them; `is_uncertain`, `yes` when good sources disagree, and then no meaning; `source`, one link |
| `meaning-words.jsonl` | One short meaning a line, in the languages of the website: `{"en": "star", "ro": "stea"}`. English has to be there |
| `search-words.csv` | `meaning`, the English word from `meaning-words.jsonl`; `language`; `words`, other words that find the same meaning, with a space between them: `brave,ro,curajos`. The page never shows them |
| `wrong-languages.csv` | `name` and `language`: a language that the source gave and that is wrong, such as Arabic for the Finnish name Juhani. `check-names.py` stops when one comes back |

## Where the names come from

Wikidata, which gives its entries away free of rights (CC0), cleaned by hand and by script. LEGAL said yes to this list on 1 January 2027. Never add a list that came from people's accounts. A first name and a last name never stand in one row, so nobody can find a person here.

Two family names together ("Reyes Pichardo", "Zeta-Jones") stay out, because they can point to one family. A last name never gets a meaning that tells the religion or the origin of the people who carry it: such a name stays without one (LEGAL and PRIVACY, 1 January 2027).

A meaning is written in our own words, from one good source. Nobody guesses: a name without a source has no meaning yet.

## How a change reaches the site

1. Change the files in a pull request. `scripts/names/add-meanings.py` puts a new list of meanings into the two files.
2. Check them: `python3 scripts/names/check-names.py`. It names each line with a problem and writes nothing.
3. After the merge, a person runs the workflow "Load names" from main and types `LOAD NAMES`.

The load adds and corrects. It takes out a last name only when `removed-last-names.csv` lists it, and a language only when `wrong-languages.csv` says so. Running it twice changes nothing. To take a last name away for good, delete its line in `last-names.csv` and add it to `removed-last-names.csv` in the same pull request. The next load removes it from the database and its pages. A first name leaves only through a migration of its own. Run it between two loads of classics and outside a release.

To fill a local database: `psql "$DATABASE" --file scripts/names/load-names.sql`, from the repository's root.
