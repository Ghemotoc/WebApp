/*
 * The apps' one connection to the database (APPS-3).
 * Who calls it: the Android and iPhone frames, once at start-up:
 *   val backend = GhemotocBackend.connect(BackendConfig.of(url, publicKey))
 * and the view models, which take the repositories they need from it.
 * What it calls next: supabase-kt (Auth, Postgrest and Storage) with the JSON settings in DataJson.
 *
 * One client for the whole app: it holds the session, refreshes it and stores it on the device.
 * Logging is off, so no email, token or user text reaches a log (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.SupabaseClientBuilder
import io.github.jan.supabase.annotations.SupabaseInternal
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.createSupabaseClient
import io.github.jan.supabase.logging.LogLevel
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.serializer.KotlinXSerializer
import io.github.jan.supabase.storage.Storage
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob

/** The services the repositories reach, real or stand-ins. */
internal class BackendServices(
    val session: SessionRepository,
    val calls: DatabaseCalls,
    val auth: AuthCalls,
    val files: FileAddresses,
    val connection: ConnectionSource,
    val leakedHashes: LeakedHashSource,
    val tables: TableReads,
    val visitor: VisitorAnswers = VisitorAnswers(),
    val device: DeviceStore = MemoryDeviceStore(),
    val neverBackedUp: DeviceStore = MemoryDeviceStore(),
    val website: WebsiteCalls = UnavailableWebsiteCalls,
    val uploads: FileUploads = UnavailableFileUploads,
    val accountFiles: AccountFiles = UnavailableAccountFiles,
)

/** The repositories every screen reads from, over one Supabase client. */
class GhemotocBackend private constructor(services: BackendServices) {
    /** Database functions, for repositories area builders add. */
    val calls: DatabaseCalls = services.calls

    /** Notifications on this phone; the frame connects the phone's own service (S1-E16-42). */
    val phoneNotifications: PhoneNotifications =
        PhoneNotifications(calls, services.tables, services.session, services.neverBackedUp)

    /** The sign-in state, and signing out, which lets the phone's address go first. */
    val session: SessionRepository = ForgetsPhoneOnSignOut(services.session, phoneNotifications)

    /** What a visitor answered on age and historical-document questions, while the app runs. */
    val visitor: VisitorAnswers = services.visitor

    /** Signing in: password, emailed code, Google and Apple. */
    val signIn: SignInRepository = SignInRepository(services.auth, calls)

    /** The account's email address, ways to log in and other devices. */
    val loginSettings: LoginSettingsRepository = LoginSettingsRepository(services.auth, calls)

    /** Which of Google and Apple people can continue with now. */
    val signInCompanies: SignInCompaniesRepository = SignInCompaniesRepository(services.tables)

    /** Joining. */
    val signUp: SignUpRepository =
        SignUpRepository(services.auth, calls, services.connection, services.leakedHashes)

    /** The address that still waits for its confirmation, on this phone only. */
    val waitingLink: WaitingLinkKeeper = WaitingLinkKeeper(services.neverBackedUp, session, signUp)

    /** The rules for joining now, which the Join screen reads first. */
    val joinRules: JoinRulesRepository = JoinRulesRepository(services.tables, services.connection)

    /** The member's own age check. */
    val ageCheck: AgeCheckRepository = AgeCheckRepository(calls, services.website)

    /** The request to a parent or guardian. */
    val parentConsent: ParentConsentRepository = ParentConsentRepository(calls, services.website)

    /** The moods Search can filter by. */
    val moods: MoodsRepository = MoodsRepository(services.tables)

    /** The genres and their names. */
    val genres: GenresRepository = GenresRepository(services.tables)

    /** Story pages and chapters. */
    val stories: StoryRepository = StoryRepository(calls)

    /** Whether a classic may be downloaded, and its text for the file. */
    val classicDownloads: ClassicDownloadRepository = ClassicDownloadRepository(calls)

    /** The files behind the pictures in a chapter. */
    val pictures: PictureRepository = PictureRepository(services.files)

    /** Covers writers uploaded. */
    val covers: CoverRepository = CoverRepository(calls, pictures)

    /** The story languages a member reads. */
    val readingLanguages: ReadingLanguagesRepository = ReadingLanguagesRepository(calls)

    /**
     * How chapter text looks, shared by the reader and Settings › Reading. Made on first use,
     * because it follows the sign-in state from then on.
     */
    val readingSettings: ReadingSettingsKeeper by lazy {
        ReadingSettingsKeeper(ReadingSettingsRepository(calls, services.tables), services.device, session)
    }

    /** Reports. */
    val reports: ReportRepository = ReportRepository(calls)

    /** The emergency number and helplines a report shows. */
    val safetyContacts: SafetyContactRepository = SafetyContactRepository(calls, services.connection)

    /** The help pages and questions. */
    val help: HelpRepository = HelpRepository(calls, services.connection)

    /** The notices staff put over every page. */
    val siteNotices: SiteNotices = SiteNotices(calls, services.connection)

    /** The interface texts the team changed after this version of the app was made. */
    val teamTexts: TeamTexts = TeamTexts(calls, services.device)

    /** What is checked before a member's words go out. */
    val postingRules: PostingRulesRepository = PostingRulesRepository(calls, services.tables)

    /** The member's own support requests. */
    val support: SupportRepository = SupportRepository(calls)

    /** What moderators decided about the member's posts, their own reports and appeals. */
    val statements: StatementRepository = StatementRepository(calls)

    /** The legal pages. */
    val legal: LegalRepository = LegalRepository(services.tables)

    /** New versions of the terms, waiting for the member's yes. */
    val legalUpdates: LegalUpdateRepository = LegalUpdateRepository(calls)

    /** The date of birth and the confirmed email an account still owes. */
    val finishAccount: FinishAccountRepository = FinishAccountRepository(calls)

    /** The first choices after joining, and what the member likes. */
    val firstChoices: FirstChoicesRepository = FirstChoicesRepository(calls, services.tables)

    /** The countries of "Popular in", and the reader's own. */
    val popularPlaces: PopularPlacesRepository = PopularPlacesRepository(calls, firstChoices, services.connection)

    /** What a selected word means (S1-E4-18b). */
    val wordMeanings: WordMeaningRepository = WordMeaningRepository(services.website)

    /** Bug reports. */
    val bugReports: BugReportRepository = BugReportRepository(services.website, services.auth, services.tables)

    /** The member's own names, words and stories. */
    val myProfile: MyProfileRepository = MyProfileRepository(calls, services.tables)

    /** The member's privacy, message and email settings. */
    val memberSettings: MemberSettingsRepository = MemberSettingsRepository(calls, services.tables)

    /**
     * Whether the account is closing, for every screen. Made on first use, because it follows the
     * sign-in state from then on.
     */
    val accountDeletion: AccountDeletionKeeper by lazy {
        AccountDeletionKeeper(AccountDeletionRepository(calls), session)
    }

    /** Tells the account which clock the phone follows. Made on first use, like [accountDeletion]. */
    val timeZone: TimeZoneKeeper by lazy { TimeZoneKeeper(calls, services.tables, session) }

    /** Notes that the member used the app today. Made on first use, like [accountDeletion]. */
    val memberMinutes: MemberMinutes by lazy { MemberMinutes(calls, session) }

    /** Who is online now. Made on first use, like [accountDeletion]. */
    val onlineStatus: OnlineStatusKeeper by lazy { OnlineStatusKeeper(calls, memberSettings, session) }

    /** The member's own stories, drafts and chapters. */
    val writing: WritingRepository = WritingRepository(calls, services.tables)

    /** Sends the member's own pictures. */
    val pictureUploads: PictureUploadRepository = PictureUploadRepository(services.uploads, calls, services.website)

    /** The pictures of the member's own chapters. */
    val chapterPictures: ChapterPictureRepository = ChapterPictureRepository(calls, pictureUploads)

    /** Starts, changes, deletes and restores the member's own stories. */
    val ownStories: OwnStoryRepository = OwnStoryRepository(calls, services.tables, pictureUploads, writing)

    /** The numbers of the member's own stories. */
    val storyStats: StoryStatsRepository = StoryStatsRepository(calls)

    /** The comments readers wrote under the member's own chapters. */
    val readerComments: ReaderCommentsRepository = ReaderCommentsRepository(calls)

    /** The member's writing days, the words of the month and the streak. */
    val writingDays: WritingDaysRepository = WritingDaysRepository(calls)

    /** The tags people already use. */
    val tags: TagsRepository = TagsRepository(services.tables)
    /** The earlier versions of the member's own chapters. */
    val chapterHistory: ChapterHistoryRepository = ChapterHistoryRepository(calls, services.tables)

    /** The languages of the member's own stories. */
    val storyLanguages: StoryLanguagesRepository = StoryLanguagesRepository(calls)

    /** Moves, unpublishes and deletes the member's own chapters. */
    val chapterList: ChapterListRepository = ChapterListRepository(calls)

    /** The Story Atlas of the member's own stories. */
    val atlas: AtlasRepository = AtlasRepository(calls)

    /** Changes what is already in the Story Atlas, and brings back what was just deleted (S1-E16-113). */
    val atlasChanges: AtlasChangeRepository = AtlasChangeRepository(calls)

    /** The plan beside each chapter (S1-E16-41). */
    val chapterPlans: ChapterPlanRepository = ChapterPlanRepository(calls)

    /** The writer's own details and the pictures on character sheets (S1-E16-41). */
    val characterDetails: CharacterDetailsRepository = CharacterDetailsRepository(calls, pictureUploads)

    /** The marketing notes of a story (S1-E16-41). */
    val marketing: MarketingRepository = MarketingRepository(calls)

    /** The member's own words, for files made on this phone (S1-E16-41). */
    val ownData: OwnDataRepository = OwnDataRepository(calls, services.accountFiles)

    /** The copies of the whole account (S1-E16-41). */
    val dataCopies: DataCopyRepository = DataCopyRepository(calls, services.tables, services.accountFiles)

    /** The member's own data requests (S1-E16-100). */
    val dataRequests: DataRequestRepository = DataRequestRepository(calls, services.accountFiles)

    /** What readers see of the member's own Atlas, and from which chapter. */
    val readerView: ReaderViewRepository = ReaderViewRepository(calls)

    /** What writers share of an Atlas with readers. */
    val storyWorld: StoryWorldRepository = StoryWorldRepository(calls)

    /** The member's own series. */
    val series: SeriesRepository = SeriesRepository(calls, services.tables)

    /** Whether the member can write now, and if not, why. */
    val writeAccess: WriteAccessRepository = WriteAccessRepository(calls, services.tables, legalUpdates, finishAccount)

    /**
     * Saves the chapters being written, for as long as the app runs: a save must not stop because
     * its screen closed. Made on first use, because it follows the sign-in state from then on.
     */
    val writingDesk: WritingDesk by lazy {
        WritingDesk(
            repository = writing,
            kept = KeptDrafts(services.device),
            session = session,
            publishing = PublishingRepository(calls, services.tables),
            history = chapterHistory,
            calls = calls,
        )
    }

    /** Blocks. */
    val blocks: BlockRepository = BlockRepository(calls)

    companion object {
        /** Builds the client for [config]. Call it once and keep the result for the app's life. */
        fun connect(config: BackendConfig): GhemotocBackend {
            // One set of answers: the reader's questions write it and every request reads it.
            val visitor = VisitorAnswers()
            // The country is asked for at once, so the first page can already send it (S1-E16-61).
            val connection = WebsiteConnectionSource()
            val country = ReaderCountry(connection, CoroutineScope(SupervisorJob() + Dispatchers.Default)).also { it.start() }
            val headers = RequestHeaders(visitor, country)
            val client = databaseClient(config, headers) { install(Auth) }
            val services = BackendServices(
                session = SupabaseSessionRepository(client),
                calls = SupabaseDatabaseCalls(client, headers),
                auth = SupabaseAuthCalls(client),
                files = SupabaseFileAddresses(client),
                connection = connection,
                leakedHashes = WebsiteLeakedHashSource(),
                tables = SupabaseTableReads(client),
                visitor = visitor,
                device = PhoneDeviceStore(),
                neverBackedUp = neverBackedUpStore(),
                website = SignedInWebsiteCalls(client),
                uploads = SupabaseFileUploads(client),
                accountFiles = SupabaseAccountFiles(client),
            )
            return GhemotocBackend(services).also {
                // Before any page shows, an address whose 30 days are over goes (S1-E16-66).
                it.waitingLink.start()
                // Text a member wrote without a connection goes to their account as soon as there is one.
                it.writingDesk.sendKeptDrafts()
            }
        }

        /**
         * The stand-in for a build with no database settings, or with settings BackendConfig
         * refused: every call answers DataProblem.ServerError, so each screen shows "could not
         * load" instead of the app crashing.
         */
        fun unavailable(): GhemotocBackend = forTesting(UnavailableSessionRepository, UnavailableDatabaseCalls)

        /** A backend over test doubles, for previews and tests; what isn't given can't be reached. */
        fun forTesting(
            session: SessionRepository,
            calls: DatabaseCalls,
            auth: AuthCalls = UnavailableAuthCalls,
            files: FileAddresses = UnavailableFileAddresses,
            tables: TableReads = UnavailableTableReads,
            website: WebsiteCalls = UnavailableWebsiteCalls,
            uploads: FileUploads = UnavailableFileUploads,
            accountFiles: AccountFiles = UnavailableAccountFiles,
            neverBackedUp: DeviceStore = MemoryDeviceStore(),
            connection: ConnectionSource = ConnectionSource { SignUpConnection() },
        ): GhemotocBackend {
            val services = BackendServices(
                session = session,
                calls = calls,
                auth = auth,
                files = files,
                connection = connection,
                leakedHashes = { null },
                tables = tables,
                website = website,
                uploads = uploads,
                accountFiles = accountFiles,
                neverBackedUp = neverBackedUp,
            )
            return GhemotocBackend(services)
        }
    }
}

/**
 * The client every question goes through. Its [headers] are set once for all of it: without the one that
 * says "an app asks", the database would take the app for the website (S1-E5-53). supabase-kt marks
 * httpConfig as internal, so an upgrade of it must look here; RequestHeadersTest fails when it stops working.
 *
 * @param more the sign-in, or a test's own engine.
 */
@OptIn(SupabaseInternal::class)
internal fun databaseClient(
    config: BackendConfig,
    headers: RequestHeaders,
    more: SupabaseClientBuilder.() -> Unit,
): SupabaseClient = createSupabaseClient(config.databaseUrl, config.publicKey) {
    defaultSerializer = KotlinXSerializer(DataJson)
    defaultLogLevel = LogLevel.NONE
    httpConfig { install(headersPlugin(headers)) }
    install(Postgrest)
    install(Storage)
    more()
}
