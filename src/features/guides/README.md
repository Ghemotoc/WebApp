# guides

Writing guides: short craft guides for writers, written by staff (bundle GUIDES; Robert approved the
designs and the build on 28 Nov 2026, 23:06 UTC; boards A11 to A15).

- `api/liveGuides.ts` (S1-E5-42): reads the guides' cards (`guide_cards()`) or one guide in full
  (`guide_by_address()`); `src/schemas/guides.ts` parses both. No page reads every guide in full. The
  apps read `published_guides()`.

- `components/` (GUIDES-2, GUIDES-3): `GuidesRoutes` (the one router entry, `guides/*`, picking the
  page with `lib/guidesSplat.ts`) and the public pages, `GuidesHomePage`, `GuideAreaPage`,
  `GuidePage` and `GuideAuthorPage`, with their parts (`GuideCard`, `GuideSteps`, `GuideTryIt`,
  `GuideJoinBand`, `GuideByline`, `GuidesBreadcrumb`, `GuideMissing`, and on the
  Guides home `GuidesStartHere`, `GuideAreaCards` and `GuidesNewThisMonth`; redrawn to the new look
  in NEWLOOK-4d), and `GuideExerciseNote` for the new-story screen.
- A guide's page since S1-E11-123: `GuideReading` holds the steps and their contents, `GuideContents`
  beside them from 1200 px and `GuideContentsBar` above them on smaller screens; both follow the
  reader (`hooks/useStepInView.ts`) and stay under the header (`hooks/useHeaderHeight.ts`). Then
  come the exercise (`GuideTryIt`) and the book (`GuideBook`). The bar's words are in the
  website-only `guidePage` namespace (`registerGuidePageTranslations.ts`), the ids the contents
  link to in `lib/stepAnchors.ts`.
- The blocks on the page (S1-E11-126): `GuideStepBody` puts them between a step's paragraphs
  (`lib/guideStepParts.ts`), `components/blocks/` has one component for each type behind
  `GuideBlockView`, and the length of the words chooses the layout (`lib/guideBlockLayout.ts`).
  `GuideChallengeParts` holds the exercise's rules and sample, `GuideTopPicture` the picture beside
  the title. The pictures lie in `public/guide-pictures/`, each with a `-600.webp` copy for phones
  (`src/test/guidePictures.test.ts`). The words also go into the first HTML (`server/guide-words.ts`).
- `lib/guidesHome.ts` (NEWLOOK-4d): each area's icon on the Guides home.
- `hooks/useGuides.ts`: the guides' cards, areas and authors for the visitor's place;
  `hooks/useGuide.ts`: one guide, read when it opens or, through `GuideLink`, a moment before;
  `hooks/usePickedGuides.ts`: the guides staff picked for Home, the Writers' hub (GUIDES-5) and the
  empty Write page (GUIDES-6).
- `lib/movedHelpPages.ts`: the first-story help pages that became Start guides and where their old
  addresses forward (GUIDES-6; the server's 301 is `server/guide-forwards.ts`).
- `lib/arrangeGuides.ts`: the pages' lists and "Next", by the order in `src/lib/guideOrder.ts`, which
  the page server shares for the links in the first HTML (S1-E5-35); `lib/guideAddresses.ts`: the addresses.
- `registerGuidesTranslations.ts`: the `guides` locale namespace (the words around the guides).
- Staff › Guides (GUIDES-4): `api/staff/guideEditor.ts` (versions, reviews and the `admin_*guide*`
  calls), `hooks/useGuideEditor.ts`, `lib/guideEditorLists.ts` (the tabs), `lib/guideForm.ts` (form
  values, field ids and labels) and `components/staff/` (`GuidesStaffPage`, `GuideEntryList`,
  `GuideEditorPanel`, the three forms, `GuideActions` and `GuideReviewBox`), with the
  `guidesAdmin` namespace (`registerGuidesAdminTranslations.ts`).
- Visual blocks and the challenge (S1-E11-125): `lib/guideParts.ts` lists the fields of each block,
  `lib/guideTranslation.ts` lays a translation over the English guide, and in `components/staff/`
  `GuideBlocksFields`, `GuidePictureFields`, `GuidePartFields`, `GuidePartList`, `GuidePictureField`
  and `GuideSettingField` draw them. The shapes are in `src/schemas/guideBlocks.ts`.
- **A newer English guide** (S1-E11-122): each language keeps the guide it has until its own new text is
  published, because `website_content()` compares a guide's translation with the English text of the day
  that translation was published. Test: pgTAP 780.

The guides are website content, stored in `cms_versions` beside the help pages; the server draws
their search head in `server/guide-head.ts`. Home and the Writers' hub list staff's picks (GUIDES-5). See `docs/code-tour.md`, "Writing guides (GUIDES)".
