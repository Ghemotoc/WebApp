# Writing prompts

The prompts on the pages under `/prompts` (S1-E11-129). The database holds them. This file is where they come from. The prompts of the weeks and the campaigns are not here: staff write them in Staff.

`prompts.jsonl` has one prompt a line:

| Field | What it holds |
|---|---|
| `number` | The number in the address, `/prompts/the-old-address-1`. Never give it to another prompt |
| `kind` | What people write from it: `story`, `poem` or `play` |
| `topic` | The last part of the topic's address, `first-lines`. A new topic also needs its place in `src/lib/promptLibrary.ts` and its words in `src/locales/*/prompts.json` |
| `is_first_view` | `true` for the five of each kind that stand on `/prompts` itself |
| `is_listed` | `false` takes the prompt off the pages. Stories written from it keep their tag |
| `names`, `words` | The name (40 signs at most) and the prompt (300 at most) in each language. English has to be there. A language without them doesn't show the prompt |

Prompts never say "he" or "she" about the writer's character, so everybody can write from them (Robert, 31 December 2026).

## How a change reaches the site

1. Change the file in a pull request. For a new list, or new translations, `scripts/prompts/add-prompts.py` writes the file again.
2. Check it: `python3 scripts/prompts/check-prompts.py`. It names each prompt with a problem and writes nothing.
3. After the merge, a person runs the workflow "Load prompts" from main and types `LOAD PROMPTS`. Run it between two loads of classics and outside a release.

Running it twice changes nothing, and it never deletes a prompt.

To fill a local database: `psql "$DATABASE" --file scripts/prompts/load-prompts.sql`, from the repository's root.
