package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals

class DataProblemsTest {
    @Test
    fun statusCodesBecomeProblemsAMemberCanActOn() {
        assertEquals(DataProblem.SignedOut, problemFor(401))
        assertEquals(DataProblem.NotAllowed, problemFor(403))
        assertEquals(DataProblem.NotFound, problemFor(404))
        assertEquals(DataProblem.Refused, problemFor(409))
        assertEquals(DataProblem.TooMany, problemFor(429))
        assertEquals(DataProblem.ServerError, problemFor(503))
        assertEquals(DataProblem.Unknown, problemFor(418))
    }

    @Test
    fun onlyARefusalOrALimitKeepsItsHint() {
        assertEquals("name_taken", hintFor(DataProblem.Refused, "name_taken"))
        assertEquals("not_active", hintFor(DataProblem.NotAllowed, "not_active"))
        assertEquals("wait_minutes:12", hintFor(DataProblem.TooMany, "wait_minutes:12"))
        // PostgREST's own advice to a developer, and a refusal without a reason.
        assertEquals(null, hintFor(DataProblem.NotFound, "Perhaps you meant to call another function"))
        assertEquals(null, hintFor(DataProblem.Refused, " "))
        assertEquals(null, hintFor(DataProblem.Refused, null))
    }

    @Test
    fun aDatabaseCodeWinsOverTheStatus() {
        // PostgREST answers 401 or 403 for a policy refusal; 42501 says it was the rules.
        assertEquals(DataProblem.NotAllowed, problemFor(401, "42501"))
        assertEquals(DataProblem.NotFound, problemFor(406, "PGRST116"))
        assertEquals(DataProblem.SignedOut, problemFor(401, "PGRST301"))
        assertEquals(DataProblem.Refused, problemFor(409, "23505"))
        assertEquals(DataProblem.Refused, problemFor(400, "22023"))
        assertEquals(DataProblem.Refused, problemFor(400, "P0001"))
    }

    @Test
    fun anHourlyLimitAndAPauseAreToldApart() {
        assertEquals(DataProblem.TooMany, problemFor(500, "54000"))
        assertEquals(DataProblem.Paused, problemFor(500, "55000"))
    }

    @Test
    fun anUnknownDatabaseCodeFallsBackToTheStatus() {
        assertEquals(DataProblem.ServerError, problemFor(500, "XX000"))
    }
}
