# UI components

The shared building blocks every screen uses, one component per file. Built by S1-E1-03 from the design boards and the Definition of Done design rules; every one is shown on the `/design` page.

| Component | What it is |
| --- | --- |
| `Button` (+ `buttonStyles.ts`) | Primary (the theme accent's gradient, `button-main`), secondary (grey glass, `button-glass`), text and destructive buttons, 44, 48 or 52 px; `isLoading` keeps the label, adds a spinner and disables it (G3) |
| `FieldProblem` | One short line under a hand-drawn field saying what is missing or wrong, for the field's `aria-describedby` (design books item 9) |
| `ButtonRow` | The one footer for member forms and dialogs: buttons on the left, the main one first, 12 px apart, wrapping on narrow screens (design books item 8) |
| `DateTimeField` | The one date and time field: a date box and a time box on the viewer's own clock, a quiet note and the skipped-hour note (CALM-1c) |
| `SegmentedControl` | A few choices in a recessed track with a white water bubble that slides to the picked one: a radio group, arrow keys move (G3) |
| `Select` | The one drop-down style (only as wide as its longest option, 44 px, 14 px chevron) |
| `TextInput`, `Textarea`, `SearchInput` | Labelled fields with hints and errors linked for screen readers; 48 px tall with a 14 px radius (`field-box`, G3) |
| `InfoTooltip` | The one tooltip pattern: a 32 px "i" button that opens on hover, focus or tap, closes with Escape and describes its field (S1-E2-02) |
| `JoinBubbles` | The two speech bubbles beside the Join title (16 px corners, 4 px tail corner `rounded-bl-tail`), floating beside the title from 1360 px, in a row below (boards H01d, H05; join layout brief, 12 Dec 2026) |
| `JoinHeroWithBubbles` | The Join band's left block: the three-line title, the lead and `JoinBubbles`, placed by `useJoinBubblePlacement` and `joinBubblePlan.ts` so a bubble never covers a word: the board's place when it clears the title, further right or narrower when it must, a row under the lead when nothing fits (join page fixes, 12 Dec 2026) |
| `JoinBand`, `JoinNotes` | The lilac joining page: a band down to the footer with the words and two notes (white, yellow) at the left and one white card at the right; `joinBandStyles.ts` holds the title and lead classes (NEWLOOK-10, boards G01, G02, G17); a third note is yellow too, and `below` takes a section under the band (NEWLOOK-12b, J18); `isCentred` is the Join and Log in layout, words and a 480 px card together in the middle 64 px apart, with `joinHero*` classes for the 112 px title |
| `JoinStepList`, `JoinState` | On a joining card: numbered steps in raspberry rounds, and a state box with a round icon, a bold title and a line (NEWLOOK-12b, boards J19 and J18) |
| `FactTip` | A short fact in the meta style with a 24 px "i" after it whose light box holds the why (canvas Version 41, "use the i when possible to save space"); the tip is never the only copy of a needed step. Search filters, Library, Add to a bookshelf, Writing totals, Chapters |
| `InfoPill` | Six information pill tones (pills tell) |
| `Chip` | A switchable filter (chips do): grey glass, tick plus aria-pressed when selected |
| `ChoiceChips` | Pick one of a few choices: a radiogroup of chips with arrow-key moves, a tick on the chosen one, dashed when disabled (S1-E3-01) |
| `LabelRows` is used by the story page's "Labels from the writer" (S1-E3-05) |
| `Card`, `LabelRows`, `Eyebrow`, `EmptyState`, `Notice` | Glass panels (every `rounded-card bg-surface border-border` gets the glass rim, G3), label and value rows with fine lines, the small label style for the design page (member pages put no small label above a heading, S1-E20-21), empty states, coloured messages |
| `BoxCard`, `TintCard` (+ `TintCardRow`), `LinkRows` | The three kinds of card (S1-E20-08a, board R6-Cards). Pick one, never build a box by hand. **Box**: a group that belongs together, with a link or a quiet button. **Tint**: an invitation to do one thing, a title, one line and one quiet button; `TintCardRow` puts up to three side by side and gives each its own color. **Row**: one of many in a list, the whole row is the link |
| `CardLoading`, `CardEmpty`, `CardFailed` | The three states of those cards: grey bars after 300 ms, one sentence with one thing to do, and "This part didn’t load" with Try again. A screen reader hears the first and the last. New code uses these, not `EmptyState` or `LoadFailedLine`, which leave as the pages move (S1-E20-08b) |
| `SettingsPageHead` | The title row of a page inside Settings' frame with its own address (support requests, moderator mail; NEWLOOK-12b): an h2 title, an optional main button beside it and one meta line under them |
| `BoxNote` | A short note on the box surface with an info icon and an optional action at its end (the kit's `.notice`, NEWLOOK-12b): "To report a story… [Report something]", the 112 note under Ask for help |
| `Badge` | An earned or identity mark (writing rank, reading level): a flat 28 px pill on the box surface with an optional 14 px icon, the name and a hidden prefix for screen readers (CALM-7a; replaces the G7a glass tag) |
| `Tabs` | A tablist whose chosen tab is bold in the link colour, no underline bar; long rows wrap (G3) |
| `StoryCard` | One story in a row: the cover at its column's width, then the title and meta line, all one link; an optional 2 px progress line for Continue reading (CALM-4) |
| `Hero` and `Meter` | The one glass panel at the top of a page (padding 40 px, 24 px under 900 px) and its 2 px progress line, a `role="meter"` with the value in words (CALM-4) |
| `Sheet` | A glass panel for one short task: a native dialog with a title and Close ×, hairline rows, a bottom sheet on phones and beside the page from 600 px (CALM-4), or centred with `placement="centre"` and a `subtitle` line (board D06, Publish chapter) |
| `Switch` | The one on and off switch: `role="switch"`, a 52 × 32 px track, a 26 px knob, primary when on; `SwitchButton` draws it (CALM-4) |
| `Shelf` (+ `useShelfScroll`, `ShelfArrows`, `ViewMoreCard`) | One sideways line of at most 20 stories: 5 whole covers from 1024 px, 4 from 600 px, 2.3 on phones, no fade, no scrollbar; Previous and Next beside "View 54" only when it overflows, aria-disabled at the ends; phones swipe and snap (CALM-4) |
| `AdSlot` | Banner, portrait, side box and in-list card ad slots, labelled "Ad" or "Sponsored" |
| `PageHeader` (+ `pageHeaderStyles.ts`) | The one way a member page starts (S1-E20-01): Plain (the path, the title, one line, facts, a main action at the right from 768 px, then a link or a search) or Band (the same on the lilac band across the page, with one card at the right from 1200 px). No small label above the title and no count in it. `designRules.test.ts` fails when a page writes an h1 of its own |
| `PageContainer` | The centred column (at most 1312 px, so at 1440 px it lines up with the bar 64 px from the window, as the new-look boards draw it; NEWLOOK-4b) |
| `MetaLine` | A line of facts joined by middots, a state first in bold, in place of information pills (CALM-2) |
| `PassageLines` | A passage taken out of a chapter: prose as one paragraph, a poem with each line on its own line and a gap between stanzas (S1-E5-20). Use it wherever a passage is shown |
| `StateWord` | One state on its own as a bold word ("This device", "Connected"), where a pill used to stand (CALM-9d) |
| `choiceRowStyles` | `choiceRowClassName`: one choice of a settings radio group as a glass row, the chosen one with a plum border (G11b) |

Colours come from `src/styles/tokens.css` (light and night). The liquid glass looks shared by many components (`button-main`, `button-glass`, `field-box`, the card rim, the segmented track and bubble, avatar beads and the sheen on "on" states) are in `src/styles/index.css` (bundle G3 COMPONENTS). Member avatars are plain flat circles in one of seven cover palette colours, picked at random on joining and changeable in Settings › Profile › Circle colour (`src/features/avatars/lib/beadColours.ts`, CALM-3). Icons in `src/components/icons/` come from Phosphor, in the current text color (`NavIcon` for the header and tab bar; S1-E16-63); the liquid glass design has no doodles (Robert, 7 Nov 2026).
