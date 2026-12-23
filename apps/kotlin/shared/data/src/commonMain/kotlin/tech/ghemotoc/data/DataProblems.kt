/*
 * Turns HTTP status codes and Postgres error codes into a DataProblem (APPS-3).
 * Who calls it: runCatchingData() in SupabaseCalls.kt, for every failed call.
 * What it calls next: nothing; plain rules, so the JVM tests cover each one.
 */
package tech.ghemotoc.data

/**
 * The problem for a failed call, from its HTTP [statusCode] and, when the database answered,
 * its Postgres or PostgREST [databaseCode]. The database code wins: it is more precise.
 */
fun problemFor(statusCode: Int, databaseCode: String? = null): DataProblem =
    problemForDatabaseCode(databaseCode) ?: problemForStatus(statusCode)

/** The problem for an HTTP status code. */
internal fun problemForStatus(statusCode: Int): DataProblem =
    when (statusCode) {
        401 -> DataProblem.SignedOut
        403 -> DataProblem.NotAllowed
        404, 406 -> DataProblem.NotFound
        400, 409, 422 -> DataProblem.Refused
        429 -> DataProblem.TooMany
        in 500..599 -> DataProblem.ServerError
        else -> DataProblem.Unknown
    }

/**
 * The problem for a Postgres SQLSTATE or PostgREST code, or null when the code says nothing
 * more than the status does. Codes: postgresql.org/docs/current/errcodes-appendix.html and
 * PostgREST's error list (PGRST…).
 */
internal fun problemForDatabaseCode(code: String?): DataProblem? =
    when {
        code == null -> null
        // insufficient_privilege: a row-level security policy or a function's own check.
        code == "42501" -> DataProblem.NotAllowed
        // no_data_found, and PostgREST's "no rows" for a single-row read.
        code == "P0002" || code == "PGRST116" -> DataProblem.NotFound
        // An expired or broken sign-in token.
        code == "PGRST301" || code == "PGRST303" -> DataProblem.SignedOut
        // Class 22 (bad data) and 23 (a constraint such as unique or check) are refusals.
        code.startsWith("22") || code.startsWith("23") -> DataProblem.Refused
        // program_limit_exceeded: a function's own "so many an hour" (S1-E10-01, S1-E10-12).
        code == "54000" -> DataProblem.TooMany
        // object_not_in_prerequisite_state: a pause on reporting or commenting (S1-E10-06).
        code == "55000" -> DataProblem.Paused
        // raise_exception from a function's own rule.
        code == "P0001" -> DataProblem.Refused
        else -> null
    }
