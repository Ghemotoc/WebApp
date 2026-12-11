# Analytics events

Every analytics event the app sends, named `object_action` (CLAUDE.md conventions). Events carry no personal data: no user ID, email, IP address, handle or user text (CLAUDE.md rules 7 and 12; Definition of Done, Analytics).

Created by S1-E1-04. The events are sent by `src/lib/analytics/track.ts` (S1-E15-01; ADR 0007): no script, no cookie, no page views, every event reported against the site's root, nothing while the browser asks not to be tracked. **Analytics is off until the provider is chosen (Q49, OPEN) and its build variables are set at GO-LIVE**, so no event leaves the browser today. The March numbers come from our own database (S1-E15-02).

The rule (S1-E15-03): every event the code sends is a row here and a line in `src/lib/analytics/catalogue.ts`; `src/lib/analytics/catalogue.test.ts` fails the build when the two lists differ or a `trackEvent()` call names an event that isn't here. Properties are small fixed sets, never personal data.

| Event | Fires when | Properties | Where | Story |
| --- | --- | --- | --- | --- |
| `language_changed` | someone picks another interface language | `language`: `en`, `ro`, `sv`, `da` or `nb` (an open interface language; MARKETS-2a) | `src/features/language/hooks/useInterfaceLanguage.ts` | S1-E1-04 |
| `sign_up_completed` | an account is created through the sign-up form | none | `src/features/auth/hooks/useSignUpForm.ts` | S1-E2-01 |
| `story_created` | a writer creates a story | `category`: the category's slug | `src/features/writing/hooks/useNewStoryForm.ts` | S1-E3-01 |
| `chapter_published` | a writer publishes a chapter now | none | `src/features/writing/hooks/useChapterPublishing.ts` | S1-E3-03 |
| `chapter_scheduled` | a writer schedules a chapter | none | `src/features/writing/hooks/useChapterPublishing.ts` | S1-E3-03 |
| `report_submitted` | a signed-in person sends a report | `reason`, `item_type` (never the item or the reporter) | `src/features/reporting/hooks/useReportItem.ts` | S1-E10-01 |
| `writer_followed` | a reader follows a writer | none (never who) | `src/features/people/hooks/useFollow.ts` | S1-E6-05 |
| `story_followed` | a reader follows a story | none (never which) | `src/features/people/hooks/useFollow.ts` | S1-E6-05 |
| `chapter_shared` | a reader copies a chapter's link, shares it with the device's share sheet or presses "Send in Messages" (GAPS-7a) | `method`: `copy_link`, `share_sheet` or `message` | `src/features/sharing/lib/countShare.ts` | S1-E4-05 |
| `quote_card_saved` | a reader saves a quote card picture | none | `src/features/sharing/hooks/useQuoteCardActions.ts` | S1-E4-07 |
| `picture_card_saved` | a reader saves a picture card | none | `src/features/sharing/hooks/usePictureCardActions.ts` | S1-E4-11 |
| `guide_opened` | a writing guide's page opens | `guide`: the guide's address, which staff chose (never who reads it) | `src/features/guides/components/GuidePage.tsx` | GUIDES-6 |
| `guide_exercise_started` | someone presses a guide's Try it button ("Start a draft", or "Join to try it" for a visitor) | `guide`: the guide's address | `src/features/guides/components/GuideTryIt.tsx` | GUIDES-6 |
| `guide_signup_started` | a visitor presses Join in the sign-up band at a guide's foot | `guide`: the guide's address | `src/features/guides/components/GuideJoinBand.tsx` | GUIDES-6 |
| `search_performed` | a search on the Search page finishes (once per search and set of filters) | `result_size`: `none`, `few` (1 to 5) or `many` (6 or more); `used_correction` and `used_filters`: `yes` or `no`; `mode`: `words` or `meaning` (never the words) | `src/features/search/hooks/useSearchMeasure.ts` | SEARCH-2e |
| `search_filter_removed` | someone takes off a filter the page read from their words | `kind`: which filter (`genre`, `language`, `completion` and the like), never the words | `src/features/search/components/SearchResults.tsx` | SEARCH-2e |

The same three facts as `search_performed` are also counted in our own database (`count_search()`, table `search_counts`), so the staff Metrics page shows the weekly share of searches that found nothing even while analytics is off (SEARCH-2e).

The provider adds the events up by day, so the guide numbers ("Guide readers who join", spec "Guides") are daily totals per guide, never a person's path.

Candidates not built: `sign_up_refused` with the reason only, `story_completed`, `story_deleted`, `story_rating_raised`, `profile_viewed` and `account_blocked`. The March numbers for sign-ups, reports and follows come from the database instead (S1-E15-02).
