# Ghemotoc apps (Kotlin Multiplatform)

Built in APPS-1 (ADR 0017). The iPhone and Android phone apps share their screens and rules here;
the website stays at the repository root. Phase 1 is phones; tablets come in phase 2 and the
desktop app in phase 3 (Robert, 16 Dec 2026).

| Folder | What it holds | Owner |
| --- | --- | --- |
| `shared/core/` | Plain Kotlin rules every app shares, such as `layoutForWidth()` | APPS Core |
| `shared/data/` | The data layer (APPS-3): `GhemotocBackend` (one Supabase client), the repositories, `ScreenState` and the view models | APPS Core |
| `shared/ui/` | The Compose screens, starting from `App()`; the tabs and pushed screens in `navigation/` (`TopLevelDestination`, `TabRoot()`, `SearchRoot()`, `AppRoute`, `AppNavigator`, `RouteScreen()`); the shared Loading and Could not load states in `state/` (`ScreenStateContent()`, `LoadingPlaceholder()`, `SkeletonBlock()`, `CouldNotLoad()`); Home in `home/`, story covers in `covers/`, story rows, shelves and lists in `stories/`, Search in `search/`, Browse and Classics in `browse/`, a writer's page and public bookshelves in `writer/` and shared pieces in `components/` (APPS-HUB-1) | area builders |
| `androidApp/` | The Android frame: `MainActivity` hosts `PhoneFrame` (Material 3 bottom bar, one history per tab, predictive back, edge to edge; status and button bars in the lilac bar colour; the emblem app icon in `res/mipmap-anydpi/` and the opening screen in `res/values*/themes.xml`; bottom bar clear of the camera cut-out sideways; a double tap opens a screen once; no Google backup or phone-to-phone copy of app data, `res/xml/data_extraction_rules.xml`) | APPS Android |
| `iosApp/` | The iPhone frame: Apple's own tab bar in SwiftUI (`Shell/RootTabView.swift`) hosts each tab's `TabRoot()` and `SearchRoot()` through the `SharedUi` framework, and `Shell/NavigationHost.swift` gives each tab its own `NavigationStack` for pushed `RouteScreen()`s; `Shell/AppDatabase.swift` builds the one `GhemotocBackend` at launch (APPS-IOS-8) | APPS Apple |

## Run it

You need IntelliJ IDEA with the Kotlin Multiplatform plugin, and Xcode installed (IntelliJ uses it
to build the iPhone app; you don't need to open it).

1. In IntelliJ: File, Open, and pick the `apps/kotlin` folder (not the repository root).
2. Wait for the progress bar at the bottom to finish ("Gradle sync"). The first time takes a few minutes.
3. At the top, pick `androidApp` or `iosApp` in the run list, a phone, and press the green Run button.

The skeleton shows an empty white page. That means it works: words, colours and screens arrive
with APPS-2 and the builders.

## Check it from the command line

- `./gradlew :shared:core:jvmTest` runs the shared rules' tests.
- `./gradlew :shared:data:jvmTest` runs the data layer's tests (no network: a fake stands in for the database).
- `./gradlew :androidApp:testDebugUnitTest` runs the Android frame's routing tests and the shared screens' rules (covers, Home).
- `./gradlew :androidApp:assembleDebug` builds the Android app.
- CI runs both, plus the iPhone build on a Mac, in `.github/workflows/apps.yml`.

## Texts (APPS-2b)

`npm run apps:texts` (from the repository root) writes the texts from `src/locales`:

- `shared/ui/src/commonMain/composeResources/values/` holds English, the default, and `values-ro/`,
  `values-sv/` and so on hold the other languages, one `text_<file>.xml` per locale file. The list of
  languages is `scripts/contracts/app-languages.ts`: its header says how to open one (S1-E18-15). Screens read them with
  `stringResource(Res.string.common__nav__home)` (package `tech.ghemotoc.ui.resources`): the name is
  the locale file and the key path joined by two underscores. Plurals are `Res.plurals.<name>` with
  `pluralStringResource`; an i18next `_zero` text is also its own string, `<name>_zero`, for a count of 0.
- `iosApp/iosApp/Localizable.xcstrings` holds the few texts SwiftUI draws itself (the tab bar),
  listed in `iosShellKeys`, so iOS offers the app's own language setting.

Staff and website-only locale files never reach the apps, and every locale file must be listed in
`scripts/contracts/app-texts.ts`. CI (`npm run apps:texts:check`) fails when the generated files drift.

## Theme, brand and icons (APPS-2c)

`npm run apps:theme` writes them from `src/styles/tokens.css`, `src/config/brand.ts`, the
website's line icons (`NavIcon`, `ActionIcon`), the emblem (`public/brand/emblem-light.svg`) and
the apps' own list of sizes (`contracts/app-sizes.json`):

- `shared/ui/.../theme/GhemotocColors.kt`: every colour token by day (`GhemotocLightColors`) and at
  night (`GhemotocNightColors`), named like the CSS token in camel case (`--surface-box` is
  `surfaceBox`). `GhemotocTheme { }` (hand-written, `GhemotocTheme.kt`) fills Material 3 from them;
  tokens Material has no role for are `GhemotocTokens.colors.<name>`.
- `GhemotocTypeScale` (APPS-2g): every website `type-*` style in sp, so text follows the phone's
  text size setting; `GhemotocTypography.kt` maps them to Material roles, for Material's own parts.
  A screen takes its texts from `GhemotocText` (next point), never from these two.
- `GhemotocSizes.kt` (S1-E16-16): every size a screen uses, by name, from `contracts/app-sizes.json`.
  `GhemotocText.titleRow` is a text, `GhemotocSpace.section` a gap, `GhemotocSize.button` a height,
  width or icon, and `GhemotocFixed.line` a line, a small corner or a width where a layout changes.
  To change a size, change its value in the JSON file and run `npm run apps:theme`: every screen
  follows. A value is one number, or one for each window width (`phone` under 600, `smallTablet`
  600 to 839, `tablet` from 840; a window under 480 high counts as a phone), or one for `iphone` and
  one for `android`. The names are the ones
  on the design boards. CI (`npm run apps:size-guard`) fails when a screen types a size of its own.
- Fonts (APPS-2h, hand-written `GhemotocFonts.kt`): Literata, Inter, Funnel Display, Playwrite Cuba,
  OpenDyslexic and Atkinson Hyperlegible (the last two only for chapter text) are bundled in `composeResources/font`, with their licences in `composeResources/files/font-licences`.
  Text styles pick them on their own; a cover title reads `GhemotocTokens.fonts.<name>`.
- The app name under the icon, from `brand.ts`: Android `@string/ghemotoc_app_name`
  (`values/ghemotoc_brand.xml`), iPhone `APP_DISPLAY_NAME` (`Configuration/Brand.xcconfig`).
- `GhemotocRadii` (corners in dp) and `GhemotocIcons` (one ImageVector per website icon, such as
  `GhemotocIcons.Home`; `Profile` is the person icon). Draw them with `Icon(...)` so they take the
  content colour.
- `shared/core/.../GhemotocBrand.kt`: the product name, site and support address.
- `iosApp/iosApp/Assets.xcassets`: the colour sets `AccentColor`, `ghemotoc.topBar` and `ghemotoc.page` (day and night), and `ghemotoc.<name>.imageset`, the iPhone tab bar's icons (home,
  library, write, profile, search) as template vectors.
- `androidApp/src/main/res/`: `drawable/ic_launcher_foreground.xml` (the emblem in the day logo
  colour, every point inside the adaptive icon's 66 dp safe circle), `drawable/ic_launcher_monochrome.xml`
  (the same shape for themed icons) and `values[-night]/ghemotoc_launch_colors.xml`
  (`ghemotoc_launch_background` = `--paper` by day and at night, `ghemotoc_icon_background` = the
  day `--nav-glass`), from `scripts/contracts/app-launcher.ts`.

CI (`npm run apps:theme:check`) fails when they drift.

## Rows, section titles and covers (S1-E16-17a)

A list on a screen is built from these shared parts in `shared/ui/.../ui/`. A new list uses them, and
never draws a row of its own.

- `components/SectionTitle.kt`: the name of a part of a page. With a count and `onOpen` the whole
  title opens the full list, with an arrow at the end.
- `components/ListRow.kt`: the row under the others: something before (a cover, a circle), a title of
  up to two lines, one quiet line, and one short fact at the end (`RowEnd`: what is drawn and what a
  screen reader says). With large text the fact moves under the line, so the title keeps its room.
  - `stories/StoryRow.kt`: a story with its cover. `people/PersonRow.kt`: a member with a circle.
  - `components/SettingRow.kt`: a setting with what is chosen, or a button.
- `covers/StoryCover.kt`: a cover's title is 11 or more, and the paper label grows to hold a long word;
  a title that still doesn't fit gets smaller, and a word never breaks (`PaperLabelRoom.kt`). Words under a cover only show when the cover itself draws no title, or
  with large text.
- `stories/CoverCells.kt`: a grid of covers from margin to margin, at least three in a line.
- `stories/ShelfSection.kt`: a section title with one line of covers, for Home and Browse.

## Buttons, fields and chips (S1-E16-17b)

They live in `shared/ui/.../ui/components/`. A screen never uses Material's own.

- `MainButton`: the one main thing to do on a page. `QuietButton`: the others, and a state that is on,
  such as Following. Both have `isSmall` for a card or a row. A button is as wide as `buttonWidest`
  (`contracts/app-sizes.json`) at most and stands in the middle.
- `ButtonGroup`: two buttons that belong together. They share the line when both texts fit in one
  line, and stand under each other when they don't. In a `FormPage`, a `MessagePage` and a window they always
  stand under each other, as wide as the fields and the words (S1-E16-81).
- `LinkButton`: words only, starting on the page's margin. In the top bar it is `BarLink`.
- `IconButton`: an icon only, always with a spoken name; `isFramed` draws the edge.
- `TextField`: the label above, the hint or the problem under it, and `PickField` for a list.
- `ChipRow` with `Chip` (on or off) and `MenuChip` (opens a list).

`PartsPage.kt` in the picture test draws them together (`parts*.png`).

## Windows, cards, empty pages and notices (S1-E16-17c)

- `WindowPage`: a window from the bottom, for a short task or a question. It draws the name
  at the left, Close at the right, Back in a later step (`onBack`) and the buttons. Its words are
  `WindowText`, at the left like the name (S1-E16-81). In a question the main button comes first.
- `StartMessage`: what stands where a list or a page has nothing to show, with the next step under it.
  It starts at the left. `StartPage` is a page of it, its first line as high as an empty page's.
- `EmptyPage` (S1-E16-80): a page that has nothing yet, such as an empty Library or the Log in tab. Big
  words, the last line in italics, at one height on every tab, and the buttons at the foot. Lilac by day
  from the clock to the foot (`PageColor`). `BigHeadline` finds the size that fits each language.
- `ContentCard`: the box with one fill and 16 px corners. A page never paints its own.
- `Notice`: the bar at the foot that says what happened, with one action such as Undo.

## The form page (S1-E16-18d)

- `FullWindowPage`: a window for steps or a long text, such as a new story or two versions of
  a chapter. A phone gives it the whole screen (Apple's own sheet on iPhone); a tablet
  shows a dialog 480 wide. Close is at the start, the title in the middle and the step ("2 of 5")
  at the end. The buttons stay in sight at the foot; a screen gives them and never places them.
- `TabsRow`: two or three names over one page, one picked. With large text, names of two words
  stand one under the other.
- `LastRow`: around the last row of a short group that isn't drawn with `pageRows`, so it has no line.
- `TextStyle.centered()`: for any text in the middle; its lines get about the same length. A small line that
  stands in forms and windows too uses `asAround()`: at the left there, in the middle elsewhere.
- A question or a task of one step is a `WindowPage`, never a `FullWindowPage`.
- `DayPicker` and `ClockPicker` (S1-E16-14): the phone's own calendar and clock. A row with the picked
  day or time opens them; put the picker straight after that row, because on iPhone it opens there.
- `rememberCopyText()`: puts words on the clipboard. `TitleRow(after = …)` takes a control at the end
  of a row, such as `MoreOptionsButton(name)`, which names what its menu is for.

To see a window in the pictures, give its `Shot` the words to press in `taps`.

## Database types (APPS-2a)

`npm run apps:database` writes `shared/core/.../tech/ghemotoc/core/database/` from
`src/lib/database.types.ts`, for the tables and functions listed in
`contracts/app-database-allowlist.json` (plus the enums and tables they point at):

- `DatabaseTables.kt`: one `<Table>Row` per table, such as `StoriesRow`; staff columns are left out.
- `DatabaseEnums.kt`: one enum class per database enum, such as `ReportableType.PROFILE`.
- `DatabaseFunctions.kt`: one object per database function, such as `ReportItemRpc`, with `NAME`,
  `Args` (when it takes any), any `Row` classes its result needs and `result`, the serializer that
  reads what it returns.

Property names are camel case, each with the database name as `@SerialName`. Decode with
`Json { ignoreUnknownKeys = true }`, so a column added later doesn't break an older app. Every
number is a `Double` (TypeScript can't tell whole numbers from others). Many functions return
`JsonElement` (Postgres `json`); the JSON kept in a column, such as a story's cover or an avatar,
has its class in the API types below (decode the `JsonElement` with `StoryCover.serializer()`).

To use a table or function the list doesn't have yet, add its name to the allowlist and run
`npm run apps:database`. An `admin_` or staff name is refused: staff stay on the website. After a
migration, `npm run types:gen` then `npm run apps:database`. CI (`npm run apps:database:check`)
fails when they drift.

## API types (APPS-2d)

`npm run apps:api` writes `shared/core/.../tech/ghemotoc/core/api/` from the zod schemas in
`src/schemas/` that `contracts/app-api-allowlist.json` names: the bodies and answers of the
website's `/api` calls (contact, embeds, picture check, age check) and the JSON kept in the
database (a story's cover and settings, an avatar recipe, a play's cast, a recipe's fields) and,
since APPS-3b, the answers of `get_story_page()` and `get_chapter()` (`ReadingAnswersApi.kt`, from
`src/schemas/readingAnswers.ts`). `StoryRepository` returns them typed: `storyPage()` gives a
`StoryPageAnswer`, `chapter()` a `ChapterReading` (`Open` or `NotTranslatedYet`), and
`ChapterAnswer.readLayoutFields()` a recipe's or how-to's fields. It also writes each one as JSON Schema in `contracts/api-schemas/`.

- One `<File>Api.kt` per schema file, such as `ContactApi.kt`, with one class per schema, such as
  `ContactRequest`. Property names are the JSON names; a field that takes a few values is a
  nested enum (`ContactRequest.Topic.BUG_REPORT`).
- A choice of shapes is a sealed interface told apart by its `kind`, such as `StoryCover.Drawn`.
- A choice of shapes no field tells apart (a recipe's heading row or ingredient row) is one class
  whose missing fields are null.
- A field that must hold one value (an avatar's `style`) is filled in and always sent; a field
  with a default may be left out; an optional field is null and left out.
- Lengths, patterns and ranges are in each class's doc comment (`@property title at most 200
  characters.`), for the screens' counters. The server checks them again whatever an app sends.

Decode with `Json { ignoreUnknownKeys = true }`. A failure answer (`EmbedFailure`) lists the
`error` values the server sends today; read it with a fallback, because a newer server may add one.
To use another schema, add its name to the allowlist and run `npm run apps:api`; a staff schema
is refused. CI (`npm run apps:api:check`) fails when they drift.

## Shared rules (APPS-2d)

A few rules live in TypeScript on the website and in Kotlin in the apps, in
`shared/core/.../tech/ghemotoc/core/rules/`: the age rules by country (`AgeRules.kt`), reading a
date of birth and working out an age (`BirthDate.kt`), splitting a chapter into blocks for comments
and shared spots (`ChapterBlocks.kt`), the size a cover title takes so whole words fit
(`CoverTitle.kt`) and which languages run from right to left (`TextDirection.kt`). They are ports, so both sides run the same cases: `contracts/rule-cases/*.json`
holds the inputs and answers, `scripts/contracts/rule-cases.test.ts` checks them against `src/lib/`
and `RuleCasesTest.kt` against the ports. The age limits themselves still come from the database
(`country_age_rules`, which also checks them again); the ports only apply them.

When a rule changes in `src/lib/`, change its port, add a case, and run `npm run apps:rules` to copy
the cases into `RuleCases.kt` (the phone test runs can't read repository files). CI
(`npm run apps:rules:check`) fails when the copy drifts.

## Downloaded classics (S1-E16-32)

`shared/ui/.../ui/bookfile/` makes the EPUB or the PDF of a classic on the phone, as the website's
`src/lib/book-file` and `src/features/classic-download`. The way through it:

1. `mayHaveDownload` says whether the page asks at all, and `backend.classicDownloads.facts()` asks
   the database. `null` means no button and no word about it.
2. `rememberClassicBookMaker()` stands inside the open dialog. It reads the words and draws the cover
   where nobody sees it.
3. `ClassicBookMaker.make()` reads the chapters, asks the database again, plans the pages
   (`planBookFile()`) and writes the file (`writeBookEpub()` or `writeBookPdf()`). Cancel its
   coroutine to stop it. It ends as `Made`, `StoppedAt`, `Unavailable`, `NoPdf` or `NotMade`, and only
   `Made` leaves a file.
4. `rememberBookWindows()` opens the finished file or asks where to keep it. An iPhone has one window
   for both.

`contracts/rule-cases/book-file.json` holds whole books with the pages they must give. The website
(`bookFileCases.test.ts`) and the apps (`BookFileCasesTest.kt`) both run it, so change the two makers
together. The words of the publisher's page are LEGAL's: change one only with a new yes from LEGAL.

The PDF is in `bookfile/pdf/`. The phone breaks the lines and draws the letters (`PdfPaper`), so every
script its screens can show works there too; everything else is shared:

- `PdfBookPages` and `PdfPieces` turn the plan into pieces with their sizes, `PdfPageFiller` puts them
  on A5 pages. `writeBookPdf()` does it twice, first only counting, because the contents name pages.
- `finishPdf()` adds what no phone writes by itself: the cover, links, the list of chapters and the
  language. It also empties the phone's own notes about the file, because the day of the download must
  not be in it (Vera, PRIVACY).
- `noPdfReasonFor()` says when a book is too long or has a letter the phone lacks.

`BookPdfTest` checks the pages with a paper of its own. Android's PDF classes run only on a phone or an
emulator, so look at a real file there after a change in `PdfPaper.android.kt`, on Android 8 too: its text
classes differ from newer ones. `ApplePdfPaperTest` makes real files on the iPhone simulator, and GitHub
keeps them with the run as `iphone-book-pdfs`.

## Google Play build (APPS-ANDROID-5)

`./gradlew :androidApp:bundleRelease` builds the Android App Bundle (`.aab`) that Google Play
takes, shrunk by R8 (rules in `androidApp/proguard-rules.pro`). CI builds it unsigned on every
pull request, so a change that breaks the release build is caught early.

Signing uses an upload key that never goes in the repository (`*.jks` and `*.keystore` are
ignored). Once the Play account exists:

1. Make the upload key once, on the Mac: `keytool -genkeypair -v -keystore ~/ghemotoc-upload.jks -keyalg RSA -keysize 4096 -validity 10000 -alias upload`.
   Keep the file and both passwords in the password manager.
2. Put four lines in `~/.gradle/gradle.properties` (outside the repository):
   `GHEMOTOC_UPLOAD_STORE_FILE`, `GHEMOTOC_UPLOAD_STORE_PASSWORD`, `GHEMOTOC_UPLOAD_KEY_ALIAS`
   (`upload`) and `GHEMOTOC_UPLOAD_KEY_PASSWORD`. Environment variables with the same names work too.
3. Run `./gradlew :androidApp:bundleRelease`; the signed bundle is
   `androidApp/build/outputs/bundle/release/androidApp-release.aab`.
4. In the Play Console, turn on Play App Signing (Google keeps the real app key) and upload the bundle.

Raise `versionCode` (and `versionName`) in `androidApp/build.gradle.kts` before every upload:
Play refuses a number it has seen before.

## Checked return links (S1-E16-12)

Google's and Apple's sign-in and the age check come back to the app through an address. Today it is
`tech.ghemotoc.app://…`. Once a store account exists, it becomes a page of our own website, which the
phone opens only in the app that the website names. iPhone and Android are switched on separately:

1. Fill in the value in `src/config/appSigning.ts`: Apple's Team ID, or the fingerprint from Google
   Play (Play Console, App signing). Take the fingerprint of the key Google signs with, not of the
   upload key. Both values are public.
2. Run `npm run apps:theme` and commit the result. It switches the app over, and the website's next
   build publishes `/.well-known/apple-app-site-association` or `/.well-known/assetlinks.json`.
3. Add `https://<the site>/sign-in/app-return` to the redirect list in Supabase (Authentication, URL
   configuration) before the release.
4. Release the website first, because a phone reads the file when the app is installed. Before the
   app goes to the store, open the file on the live site: it must answer 200 with JSON and our own
   values. A missing file also answers 200, but with the website's page.
5. Before the first app is public in a store, take `tech.ghemotoc.app://sign-in` off the list. Test
   versions that still use it can't sign in with Google or Apple from that day.

An Android app built on a computer has another fingerprint, so the phone can't check its address. It
shows the website's page instead, whose button opens the app.

## Data (APPS-3)

`shared/data/` is how every screen reads and changes data. It calls the same database functions as the
website, so row-level security, ratings and blocks apply in the apps exactly as on the website.

- Each frame builds one backend at start-up from its build settings:
  `GhemotocBackend.connect(BackendConfig.of(databaseUrl, publicKey))`. Only the public key goes in an
  app; `BackendConfig` refuses the secret service key (CLAUDE.md rule 2) and any address that isn't https
  (plain http only for the local database).
- A repository calls a database function through `DatabaseCalls` with its generated `…Rpc` object and
  returns `DataResult`: `Success(value)` or `Failure(DataProblem)`, where the problem is one of Offline,
  SignedOut, NotAllowed, NotFound, Refused, TooMany, Paused, ServerError or Unknown. It never throws.
- Screens reach the backend through `LocalGhemotocBackend` (`shared/ui/.../data/`), which each frame provides once
  around its screens, as it does `LocalAppNavigator`. A build without database settings (or with refused ones)
  provides `GhemotocBackend.unavailable()`: every call answers ServerError, so screens show "could not load".
- A view model holds a `ScreenStateLoader` on its `viewModelScope`; the screen draws one view for each
  `ScreenState`: Loading, Ready, Empty and Problem. `StoryPageViewModel` is the pattern to copy.
- `ScreenStateContent()` in `shared/ui/.../state/` draws those views (APPS-ANDROID-8): Loading is
  `LoadingPlaceholder()` with `SkeletonBlock`s in the page's shape (board X39: shown after 0.4 s, a
  wave reversed right to left, still when the phone reduces motion, "Loading <page>" for screen
  readers); Problem is `CouldNotLoad()` in place of the failed part (board X40: Try again where it
  can help, Report a bug from the third failed try); the screen supplies Empty and Ready. The rules
  are in `ScreenStateRules.kt`, tested in `androidApp/src/test/.../state/`.
- Ready today: `session` (the sign-in state, sign out), `signIn` and `signUp` (below), `stories`
  (story page, chapter), `covers` (a signed address for an uploaded cover, good for 30 minutes),
  `readingLanguages`, `reports` (`report_item`), `safetyContacts` (the emergency lines above a report's reasons) and `blocks` (`set_block`). Add a repository next to
  them for a new area, and add its database functions to `contracts/app-database-allowlist.json` first.
- Signing in (APPS-3c): `signIn.withPassword()`, `sendCode()` then `withCode()`, `sendResetLink()` (the
  new password is set on the website). For Google and Apple (APPS-SOCIAL-1), `companyPage()` gives the
  address of their sign-in page, `CompanyPage()` in `shared/ui` shows it, and `withCompanyReturn()` takes
  the address they send the person back to. Every one ends in a `SignInResult`; draw words for each. Wrong tries
  count together with the website's. `NeedsToJoin` opens Join, then `signUp.finishWithCompany()`.
- Staff never use an app (APPS-2f): every sign-in asks `my_app_access()` and signs a staff account out
  (`SignInResult.WebsiteOnly`). Each frame also calls `signIn.checkAccess()` at start with a saved
  session; offline changes nothing.
- Joining (APPS-3c): `signUp.withPassword()` or `withCode()` with `JoinAnswers`. The country comes signed
  from the website's `/api/signup-context`, never from the phone. The rules are the database's.
  `withPassword()` first checks for a leaked password as the website does (APPS-3e, `PasswordLeak.kt`):
  only 5 characters of the password's hash leave the phone, and `JoinResult.LeakedPassword` asks for
  another password. The website's Join form uses a password and an emailed link, so follow that.
- iPhone (APPS-IOS-8): `iosApp/Configuration/Config.xcconfig` has `DATABASE_HOST` (the host without
  `https://`, because `//` starts an xcconfig comment) and `DATABASE_PUBLIC_KEY`, both empty in the repository.
  Copy `Database.example.xcconfig` to `Database.xcconfig` (git-ignored) to fill them in. At launch
  `Shell/AppDatabase.swift` reads them from Info.plist and calls `connectPhoneBackend()` in
  `shared/ui/src/iosMain/.../data/PhoneBackend.kt`, which keeps the backend in `phoneBackend`;
  `PhoneShellBridge.kt` hands it to every screen through `LocalGhemotocBackend` (APPS-IOS-9), or
  `GhemotocBackend.unavailable()` when the build has none. With no
  host the app still opens and screens show their could-not-load state.
- Android (APPS-ANDROID-9): `GHEMOTOC_DATABASE_URL` (the full `https://…` address) and
  `GHEMOTOC_DATABASE_PUBLIC_KEY`, from an environment variable or `~/.gradle/gradle.properties`, never the
  repository, reach the code through `BuildConfig`. `androidApp/.../data/AppBackend.kt` builds the one
  backend per process and `MainActivity` provides it through `LocalGhemotocBackend`; with no settings (as in
  CI) or refused ones it provides `GhemotocBackend.unavailable()`. Android blocks plain http by default, so
  the emulator's local database (`http://10.0.2.2:54321`) needs a debug network security config first.
- Logging is off in the client, so no email, token or user text reaches a log (CLAUDE.md rule 12).

## Rules

- Layouts follow the window width (`layoutForWidth()`), never the device name. Safe areas stay on.
- No hand-typed interface text, colours or database types: they are generated (APPS-2a to 2d), and rules ported from the website are tested
  against the shared cases.
- Largest text (S1-E16-19): interface text follows the phone's text setting up to 2 times its normal
  size, set once in `GhemotocTheme` (`TextLimit.kt`). Android's own curve is kept, so its largest
  headings grow a little less. Story text has no limit: it asks `phoneTextScale()`, never the density.
  In bars the words grow less: a page's name to 22, the words under the tabs to 16 (`WithTextLimit(largest)`).
- No typed sizes: `16.dp` and `12.sp` stay out of the screens (S1-E16-16). The few places that may
  still hold a number are `allowedPaths` in `scripts/contracts/app-size-guard.ts`; that list only
  gets shorter.
- No Material buttons, text fields or chips in a screen (S1-E16-17b): the same guard fails on their
  import outside `materialPaths`.
- Nothing staff: no staff screens, functions, texts or colours (CLAUDE.md, section Apps). CI runs
  `npm run apps:staff-guard` (APPS-2e), which fails on any staff or admin name in this folder's code
  or texts; comments may mention staff, and member names such as `story_changed_by_staff` pass.
- No signing keys or secrets in this folder; signing comes with the store accounts.
