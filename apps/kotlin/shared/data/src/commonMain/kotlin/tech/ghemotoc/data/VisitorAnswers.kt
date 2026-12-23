/*
 * What a visitor who isn't signed in answered on a story's age or historical-document question
 * (APPS-LIB-1, for the reader; the website's visitorAdult.ts, visitorMature.ts and
 * visitorHistorical.ts).
 * Who calls it: the reader's questions, through GhemotocBackend.visitor.
 * What it calls next: SupabaseDatabaseCalls sends the answers with each database call, where
 * visitor_said_adult(), visitor_said_mature() and visitor_said_historical() read them. The
 * database ignores them for a signed-in member: their own age decides.
 *
 * Kept only while the app runs, never saved and never logged: which works a person opens can
 * reveal opinions (GDPR art. 9; LEGAL, 18 Dec 2026).
 */
package tech.ghemotoc.data

import kotlin.concurrent.Volatile

/** The visitor's answers so far; each is false until they say yes. */
class VisitorAnswers {
    /** They said they are 18 or over. */
    @Volatile
    var saidAdult: Boolean = false
        private set

    /** They agreed to see mature content. */
    @Volatile
    var saidMature: Boolean = false
        private set

    /** They accepted the wording on historical documents. */
    @Volatile
    var acceptedHistorical: Boolean = false
        private set

    /** "I'm 18 or over". */
    fun sayAdult() {
        saidAdult = true
    }

    /** The mature-content question, which also says "18 or over". */
    fun sayMature() {
        saidAdult = true
        saidMature = true
    }

    /** The historical-document question, which also says "18 or over". */
    fun acceptHistorical() {
        saidAdult = true
        acceptedHistorical = true
    }

    /** The headers for a database call: one for each yes, none for the rest. */
    internal fun headers(): Map<String, String> = buildMap {
        if (saidAdult) put("X-Visitor-Adult", YES)
        if (saidMature) put("X-Visitor-Mature", YES)
        if (acceptedHistorical) put("X-Visitor-Historical", YES)
    }

    private companion object {
        /** The one value the database reads as an answer. */
        const val YES = "yes"
    }
}
