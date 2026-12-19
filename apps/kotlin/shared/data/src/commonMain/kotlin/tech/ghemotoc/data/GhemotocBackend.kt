/*
 * The apps' one connection to the database (APPS-3).
 * Who calls it: the Android and iPhone frames, once at start-up:
 *   val backend = GhemotocBackend.connect(BackendConfig.of(url, publicKey))
 * and the view models, which take the repositories they need from it.
 * What it calls next: supabase-kt (Auth and Postgrest) with the JSON settings in DataJson.
 *
 * One client for the whole app: it holds the session, refreshes it and stores it on the device.
 * Logging is off, so no email, token or user text reaches a log (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.createSupabaseClient
import io.github.jan.supabase.logging.LogLevel
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.serializer.KotlinXSerializer

/** The repositories every screen reads from, over one Supabase client. */
class GhemotocBackend private constructor(
    /** Sign in, sign out and the sign-in state. */
    val session: SessionRepository,
    /** Database functions, for repositories area builders add. */
    val calls: DatabaseCalls,
) {
    /** Story pages and chapters. */
    val stories: StoryRepository = StoryRepository(calls)

    /** Reports. */
    val reports: ReportRepository = ReportRepository(calls)

    /** Blocks. */
    val blocks: BlockRepository = BlockRepository(calls)

    companion object {
        /** Builds the client for [config]. Call it once and keep the result for the app's life. */
        fun connect(config: BackendConfig): GhemotocBackend {
            val client = createSupabaseClient(config.databaseUrl, config.publicKey) {
                defaultSerializer = KotlinXSerializer(DataJson)
                defaultLogLevel = LogLevel.NONE
                install(Auth)
                install(Postgrest)
            }
            return GhemotocBackend(SupabaseSessionRepository(client), SupabaseDatabaseCalls(client))
        }

        /**
         * The stand-in for a build with no database settings, or with settings BackendConfig
         * refused: every call answers DataProblem.ServerError, so each screen shows "could not
         * load" instead of the app crashing.
         */
        fun unavailable(): GhemotocBackend = GhemotocBackend(UnavailableSessionRepository, UnavailableDatabaseCalls)

        /** A backend over test doubles, for previews and tests. */
        fun forTesting(session: SessionRepository, calls: DatabaseCalls): GhemotocBackend =
            GhemotocBackend(session, calls)
    }
}
