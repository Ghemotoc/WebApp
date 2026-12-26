# decauthorfix: repair rows that correct an author's name (held)

103 rows of decrepairb, decrepairc and decrepaird correct an author's name ("was_author" to "author"). They are held in works-decauthorfix.jsonl.gz until the loader change below is in.

## What failed

华严五教止观 (zh, decrepairb part 117, run 51965131536, 26 Dec 2026 16:22 UTC):
"Pick an author, a category and a rating." (public.classic_story_category, hint details_invalid).

## Steps to repeat it (local database, rolled back)

1. Load the book as it was first loaded: works-decasiad.jsonl.gz at commit b6720c393, author "杜顺,".
2. In the same transaction, load the repair row from works-decrepairb.jsonl.gz (author "杜顺", was_author "杜顺,").
3. The loader adds the author "杜顺" and passes its id to public.classic_story_category(details).
   Called on its own line, the check passes. Called inside the loader's
   "exists (select 1 from public.stories ... stories.category_id is distinct from public.classic_story_category(details) ...)"
   it raises "Pick an author, a category and a rating.", as if the author added a moment before did not exist.
4. It shows only when the blurb is unchanged: with a new blurb the "or" stops before the check, which is why
   the other renamed authors in decrepair and decrepairb parts 1 to 116 went through.

## Fix (loader only, tested locally)

scripts/classics/load-classic.sql: work out the form's id once, on its own line, before that query
(details_category := public.classic_story_category(details)), and use it in the query and the update.
Locally the failing case then loads, and decrepairb parts 117 and 150 give the same answers as before.
The patch waits for the coordinator's yes (dec-raw/later/load-classic-category-fix.patch on the Mac).

For Oscar's list: public.classic_story_category is STABLE; inside a query of the calling function it
does not see a classic author that the same function call has just inserted. A loader-side fix is enough
for the classics; the function itself may want to be VOLATILE or take the author check out.
