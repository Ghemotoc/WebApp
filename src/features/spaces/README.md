# spaces

Spaces people create and run: a list of spaces, one space's page with its threads, rules and
owner, creating a space and changing its settings, joining and leaving, and the owner's
requests to approve (bundle FORUMS-2, part a; story S1-E8-06; design/boards/Space.dc.html), and
the moderators who help run a space, its members page and its moderation log (part b; S1-E8-07),
and banner pictures and the join notifications (part c).
Each space owns one hidden forum, so its threads reuse the forums feature (`ThreadList`,
`NewThreadForm`, `ThreadPage`).

- `api/spaces.ts`: `space_list()`, `space_page()`, `space_name_available()`, `create_space()`,
  `update_space()`, `join_space()`, `leave_space()`, `space_join_requests()`,
  `decide_space_join_request()` and `my_space_age_group()`, with refusals as `SpaceError`.
- `hooks/useSpaces.ts`: the reads and changes; `hooks/useSpaceNameCheck.ts`: the name check as
  the owner types.
- `lib/spaceLook.ts`: the fourteen banner colours (eight deep, six pastel) and the text colour
  that reads on each (G8b); `lib/spaceFailures.ts`: which words a refusal gets;
  `lib/pictureOutcome.ts`: what the logo and banner upload fields say after an upload.
- `components/SpacesPage.tsx` (`/spaces`) with a `SpaceCard` per space (G8b), each starting with
  a 64 px `SpaceTile` (the logo or the colour, CALM-9 F06); `SpacesCard` on the forum index with
  a 40 px `SpaceTile` row per space (board F01, NEWLOOK-9b).
- `components/SpacePage.tsx` (`/spaces/:spaceSlug`, board F08, NEWLOOK-9b): on the left
  `SpaceBreadcrumb`, `SpaceHeaderCard` (the `SpaceBannerBand` strip, then the name with
  `SpaceLogo`, `SpaceFacts`, the description and `SpaceJoinActions`: New thread, Joined with
  `SpaceLeaveDialog`, Share, Report and `SpaceToolLinks`) and the forums' `ThreadList`; in the
  400 px side column `SpaceRequestsCard`, `SpaceRulesCard`, `SpaceRunsCard` and the box ad.
- `components/NewSpacePage.tsx` (`/spaces/new`) and `SpaceSettingsPage.tsx`
  (`/spaces/:spaceSlug/settings`), both with `SpaceForm` (`SpaceNameField`, `SpaceBannerChoice`,
  `SpaceRadioGroup`) in three boxes (About, Look, Who can join and post; ids in
  `lib/spaceFormBoxIds.ts`). Create a space (board F07, NEWLOOK-9b) lays them in the settings
  layout (`SettingsColumns`, `SettingsBox`, `SettingsAnchorMenu` in `src/components/ui/`) with
  `NewSpaceSide`: the title, a menu of the boxes and a preview of the list row.
- `components/SpaceNewThreadPage.tsx` (`/spaces/:spaceSlug/new`): the forums' `NewThreadForm` on
  the space's forum.
- `api/spaceModeration.ts` and `hooks/useSpaceModeration.ts` (part b): `space_moderators()`,
  `space_member_list()`, `space_log()`, `set_space_moderator()` and `remove_space_member()`;
  `lib/spacePowers.ts` and `lib/spaceLogText.ts` for the powers' order and the log's words.
- `components/SpaceModeratorsCard.tsx` on the settings page (`SpaceModeratorRow`,
  `SpaceAddModerator`, `SpacePowerChoices`); `SpaceToolLinks` on the header;
  `SpaceMembersPage.tsx` (`/spaces/:spaceSlug/members`, with `SpaceMemberRow`) and
  `SpaceLogPage.tsx` (`/spaces/:spaceSlug/log`, with `SpaceLogTable`, `SpaceLogLine` and
  `SpaceLogWhoSelect`). Bundle BOOKS-7 (boards F10 to F12) adds
  `SpaceSectionNav` to each page that runs a space (since NEWLOOK-9b in `SpaceToolsLayout`, the
  settings layout's side column with `SpaceListPreview`), the members page's
  `SpaceMembersList`, `SpaceMemberMore`, `SpaceMemberReasonForm`, `SpaceMemberInviteForm`,
  `hooks/useMemberFacts.ts`, `hooks/useSpaceMemberChanges.ts` and `SpaceBlockedList` (blocks in `api/spaceBlocks.ts`,
  `hooks/useSpaceBlocks.ts`), and `SpaceModeratorInviteNote` on the space's page, where an invited
  member accepts or declines.
- `api/spaceBanner.ts` and `hooks/useSpaceBanner.ts` (part c): choosing an uploaded banner or the
  colour (`set_space_banner_picture()`) and the picture's signed address; `SpaceBannerBand` on the
  header and `SpaceBannerPictureCard` on the settings page. The join notifications are written by
  a database trigger and worded in the notifications feature.
- `api/spaceLogo.ts` and `hooks/useSpaceLogo.ts` (G8b): a space's square logo
  (`register_space_logo()`, `set_space_logo_picture()`), kept beside the banner picture in the
  `space-banners` bucket; `SpaceLogo` draws it once its check passed (nothing for a space without
  one) and `SpaceLogoCard` changes it on the settings page.
- `api/classSpaces.ts` and `hooks/useClassSpaces.ts` (bundle CLASSES, part a; S1-E8-11): a
  class space's invite code (`make_class_invite()`, `end_class_invite()`, `class_invite()`) and
  joining with it (`class_invite_preview()`, `join_class_space()`); `ClassInviteCard` (with
  `ClassInviteFields` and `NewClassInviteCode`) on the settings page and `JoinClassPage`
  (`/class` with `ClassCodeForm` and `ClassJoinTeacherLine`, board G01, which checks the code
  before opening it; `/class/:code` with `ClassInvitePanel` and `ClassJoinActions`, board G02;
  BOOKS-8).
- `api/classTools.ts` and `hooks/useClassTools.ts` (bundle CLASSES, part b; S1-E8-11): starting
  a class space from the new space form (`create_class_space()`), its lock at the end of the
  school year (`set_class_lock()`) and the members still waiting to read
  (`class_waiting_members()`); `ClassLockCard` and `ClassWaitingCard` on the settings page,
  `ClassAboutCard` on the settings page (BOOKS-8b) and `ClassCodeForm` on `/class`.
- Starting a class (BOOKS-8b, board G07): `NewSpacePage`'s class switch opens
  `NewClassSpaceForm` (`ClassNewFields` for the name, grade and school, `ClassGradeGuide` for what
  a grade turns on); `hooks/useStartClass.ts` creates it (`createClassSpace()`) and saves the
  school (`set_class_school()`, `useClassSchool()`), and `ClassSchoolCard` changes the school in
  the settings.
- `api/classStories.ts` and `hooks/useClassStories.ts` (bundle CLASSES, part c; S1-E8-11):
  sharing a story only with a class (`story_class_share()`, `set_story_class()`) and the class's
  list (`class_space_stories()`); `StoryClassCard` in Story settings, `ClassSharedStories` (a white box of
  `ClassStoryWordRow`, words only, since NEWLOOK-10) and `ShareClassStory` on the class page and
  `ClassStoriesPage` at `/spaces/<slug>/stories` (BOOKS-8, board G04: `ClassStoryRow` with covers, "Share a story", the tabs and
  `ClassStoryMakePublic` on the writer's own story).
- `ClassSpaceContent` (bundle BOOKS-8, board G03): a class space's own page, chosen by `SpacePage`
  for a class: `ClassSpaceHeader`, `ClassSectionTabs` ("Class · Stories 6"), the competition
  panel, the class points box, `ClassThreads` (with `ClassThreadRow`, the forum's `ThreadRow` with the homework's due moment
  since NEWLOOK-10) and the Winner card (yellow since NEWLOOK-10). The
  teacher's page (BOOKS-8b, board G08) adds `ClassTeacherActions` (the class log, invite and
  settings links) and the class points feature's `ClassWeekCard`.
- `archiveClassSpace()` in `api/classTools.ts` and `useArchiveClass()` (bundle CLASSES, part d):
  archiving a class for good; `ClassArchiveCard` in the class's settings. Staff set up pilot
  classes from `src/features/staff/components/schools/ClassSpacesPage.tsx`.
- `api/classAssignments.ts`, `hooks/useClassAssignments.ts` and `lib/assignmentDue.ts` (bundle
  MUST-1, part d; a date and a time since CALM-7d, part 2): due dates for class assignments.
  `ClassDueDateField` in the teacher's `ClassRepliesPanel` saves one on the teacher's own clock (`set_forum_thread_due_date()`, through `saveThreadDueDate()`),
  `ClassThreads` shows each open one's due moment on its row (`class_space_assignments()`), and
  the panel marks replies after the due date. The reminder in the day before is a database job,
  worded in the notifications feature.
- `api/spaceWelcome.ts` and `hooks/useSpaceWelcome.ts` (bundle 14d IDEAS-3, part d): the welcome
  note new members see once (`set_space_welcome_note()`, `dismiss_space_welcome()`);
  `SpaceWelcomeNoteCard` on the settings page and `SpaceWelcomeNote` at the top of the space.
  `SpaceJoinRequestForm` sends an optional note with a request to join (`join_space(slug, note)`);
  `SpaceRequestsCard` shows it with its own Report button (`space_join_note`).
- `api/spaceHandover.ts` and `hooks/useSpaceHandover.ts` (bundle 14d IDEAS-3, part e): handing the
  space over to one of its moderators (`offer_space_handover()`, `cancel_space_handover()`,
  `answer_space_handover()`). `SpaceHandoverCard` on the settings page for the owner, and
  `SpaceHandoverOffer` at the top of the space for the moderator it is offered to.
- `components/SpaceShareButton.tsx`, `SpaceShareDialog.tsx` and `lib/spaceShareLink.ts` (bundle
  GAPS-10): "Share" in the space's header opens the link, "Copy link", a QR code and the device's
  share menu; a class space has none. Hiding and moving replies in a space lives with the forum
  thread page (`src/features/forums/components/PostSpaceModeration.tsx`).
- A space's icon (S1-E20-28): chosen in `SpaceForm` (`IconChoice`), drawn on the banner color by
  `SpaceTile` until a logo passes its check.
