# Legal

The Legal centre (screen 7.2) and the "We've updated our Terms" notice. Built by S1-E14-01; S1-E14-02 adds the contact and company details, S1-E14-03 the accessibility statement.

- `components/LegalCentrePage.tsx`: the page at `/legal/:documentSlug` in English and `/ro/legal/:documentSlug` in Romanian (S1-E14-10; `/legal` opens the terms, `/legal/cookies` opens section 7 of the privacy notice): the board's header, the row of documents and the chosen document.
- `components/LegalDocumentNav.tsx`: the row of documents. Links with their own addresses, not tabs, so sign-up, Settings and the footer can link to one document.
- `components/LegalDocumentView.tsx`: one document: its name as the page's main heading and in the browser tab (S1-E14-19), introduction, status line (version, date, languages), the English-fallback note, the document's "In short" and the section cards. No draft label or version history shows (Robert, 9 Dec 2026).
- `components/LegalSectionCard.tsx`: one part of the text, with its number when it has one ("What we believe" in the terms has none, S1-E14-10); only a drafting note stays hidden. "In short", then the full text in a dashed box that scrolls on its own.
- `components/LegalMarkdown.tsx`: renders a part of the text with react-markdown (no raw HTML), with highlighted `[placeholders]`; the drafts' "after the invited test" marker is taken off and never shown (AUDIT-1).
- `components/LegalUpdateNotice.tsx`: shown at the top of every page (AppLayout) when a signed-in person must accept a new important version before posting.
- `hooks/useLegalVersions.ts`, `hooks/useLegalAcceptance.ts`: the data, through TanStack Query.
- `api/legalDocuments.ts`: reads `legal_document_versions` (public, live versions only) and calls `my_legal_documents_to_accept()` and `accept_current_legal_versions()`.
- `lib/`: `parseLegalDocument` (cuts a text into its parts), `fillBrandTokens` (brand values from `src/config/brand.ts`), `legalMarks` (the remark plugin), `chooseLegalVersion` (which version and language to show), `legalDocumentList` (the documents and dates).

Where the text comes from: `content/legal/` (English drafts) and `content/legal/ro/` (Romanian draft translations), turned into a migration by `scripts/build-legal-migration.ts`; `content/legal/after-the-invited-test.json` says which lines apply only after the invited test (a note for the drafters; the page doesn't show it, AUDIT-1). Each new version is a new migration; published versions are never edited.

Database side: `supabase/migrations/…_s1_e14_01_legal_documents.sql` (tables and policies) and `…_s1_e14_01_legal_gate.sql` (the account gate's `legal_acceptance_required` and the two functions). Tests: `supabase/tests/database/015` to `017`, `src/features/legal/**/*.test.ts(x)`, `scripts/legal/prepare-legal-text.test.ts`, `e2e/legal.spec.ts`.

Contact and company details (S1-E14-02): the fourth document, `contact`, at `/legal/contact`. `lib/fillBrandTokens.ts` turns every address into an email link; Settings (`LegalLinksSection`) and the footer link to the page.

Your country and Ages by country (MARKETS-1, S1-E2-23): `components/CountryLegalSections.tsx` and `AgesByCountryTable.tsx`, under the privacy notice and the terms. A country's own text is a Website › Help page with the address `legal-your-country` in that country's market; the Help centre leaves `legal-` pages out of its list.

Bundle 10 (board J08): `LegalDocumentView` sets the document beside an aside of `LegalQuestions` (the version history left the page on 9 Dec 2026) (Contact us, the report form, a removal order); `LegalSectionCard` folds each section's full text in a `<details>` under its short version.

Without JavaScript (S1-E14-10): `server/legal-head.ts` writes the same words into the first HTML, in the address's language, with `fillBrandTokensPlain` for the operator's name, address and email and `withoutDraftingNotes` for the drafters' notes. Tests: `server/legal-head.test.ts`.
