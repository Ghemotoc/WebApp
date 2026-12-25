# Classics tags (CLASSICS-TAGS)

Every classic carries up to three genres and a handful of tags, so readers can find classics
by genre and theme in every language (Robert, 12 Dec 2026). A tag is one idea with a name in
each interface language (CMS-1e, Robert, 30 Oct 2026): readers see "Dragoste" in Romanian and
"Love" in English.

## Pack fields

A work in a classics pack (`content/classics/bulk-*/works-*.jsonl.gz`, or any pack the
"Load classics" workflow reads) may carry two optional fields:

| Field | Type | Rule |
| --- | --- | --- |
| `genres` | array of genre slugs | 1 to 3 slugs from `public.genres` (seeded in `supabase/migrations/20270205100814_s1_e3_01_genres.sql`); an 18+ genre (`erotic_romance`, `erotica`, `erotic_poetry`) only on an 18+ work. Stored in `stories.genre_slugs`. |
| `tags` | array of tag names | 1 to 6 names from `vocabulary.txt`, written exactly as there (lower case, spaces). At most 5 themes plus 1 period tag; a hymn, anthem or carol may carry a 7th, its kind. Stored as approved rows in `tags` and linked through `story_tags`. |

Example:

```json
{"id": "en-hamlet", "genres": ["plays"], "tags": ["revenge", "family", "madness", "death", "17th century"]}
```

## Vocabulary

`vocabulary.txt` holds one tag per line, the theme tags first, then the period tags, in three
columns separated by a tab: the key the list and packs use (lower case), the English name and
the Romanian name (with ș and ț, comma below). The loader stores both names in `tag_names`, so
each reader sees the tag in their interface language. Swedish, Danish and Norwegian names follow
when those languages open (staff add them in Staff › Tags, as for any tag).
The period tag comes from the earlier of the year of first publication and the year the author
died, so a work printed long after its author's death, or a translation dated by its translator,
is placed in the author's time: "ancient world" before 500, "middle ages" 500 to 1499, then the
century ("16th century" to "20th century"). Works with neither year get no period tag.

Add a new tag here before any pack uses it; the loader refuses a tag that isn't listed.

## Moods (CLASSICMOODS-1)

Each classic also gets up to two of the twelve moods (MOODS-1: Sad, Funny, Romantic...), so the
classics fill the mood pages and "sad poems" searches before members' stories arrive (Robert,
17 Dec 2026, proposal 6 of the genres and tags doc). Nobody picks them by hand: `mood-rules.tsv`
says which genre or tag gives which mood ("genre elegies sad", "tag humour funny"), and the build
takes the work's genres first, then its tags, in their order, each mood once, at most two. A work
no rule fits gets no mood. Add or change a rule there; the test checks that each one names a
seeded genre or a vocabulary tag and a real mood.

## The tag list and how it reaches the platform

`classic-tags.jsonl` holds the genres and tags for every live classic, one work per line:
`{"id", "author", "title", "genres", "tags"}`, and `"language"` when another work has the same title
and author. The author, title and language are how the loader finds the
work on the platform, the same way the texts loader does. Each line was chosen by reading the
work's blurb, kind and form (12 Dec 2026); `scripts/classics/classic-tags.test.ts` checks every
line against the rules above.

To load it: Actions › "Load classics" › Run workflow, mode **tags**, confirm `LOAD`. The workflow
runs `scripts/classics/build-tags-sql.py`, which checks the list again and writes SQL parts that
call `pg_temp.name_classic_tags` once and `pg_temp.tag_classic` once per work
(`scripts/classics/tag-classic.sql`). The first makes sure every vocabulary tag exists, approved
by the owner account, with its English and Romanian names; a tag already on the platform under
either name (Love, War) is reused rather than copied, and a name staff already gave is kept. The
second sets `stories.genre_slugs` and `stories.mood_slugs` (the moods on every language edition too), makes the
work's `story_tags` exactly the listed ones and writes one audit row per changed work. It never
reads or writes chapter text. Running it twice changes nothing the second time; a work that isn't
on the platform is skipped.

## Hymns, anthems and carols

Robert, 25 Dec 2026: hymns, anthems and carols get a tag for their kind: `hymn` (Imn religios),
`anthem` (Imn național sau local) and `carol` (Colind). A work gets it when the whole work, or most
of its chapters, is one of these; a work that is truly two (a Christmas hymn) gets both; single
songs inside a larger mixed book get none. The kind comes after the work's other tags and may be
its 7th, so no tag is dropped, and none of the three has a mood rule, so no mood changes.
`scripts/classics/dec-load/build_hac_tags.py` chooses the works (from the hymn, carol and anthem
lists, `anthem_kind`, and a reading of the rest), adds the kinds to `classic-tags.jsonl`, and writes
`classic-tags-hac.jsonl`: the works already live, each with the genres and tags it carries now plus
its kind. The works where the choice needed judgement are in
`content/classics/plan-2026-12/hymn-anthem-carol-doubtful.tsv`.
