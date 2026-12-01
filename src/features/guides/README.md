# guides

Writing guides: short craft guides for writers, written by staff (bundle GUIDES; Robert approved the
designs and the build on 28 Nov 2026, 23:06 UTC; boards A11 to A15).

- `api/publishedGuides.ts` (GUIDES-1): reads the live guides through `published_guides()` and parses
  them with `src/schemas/guides.ts`.

The guides are website content, stored in `cms_versions` beside the help pages; the staff editor and
the public pages come in GUIDES-2 to GUIDES-5. See `docs/code-tour.md`, "Writing guides (GUIDES)".
