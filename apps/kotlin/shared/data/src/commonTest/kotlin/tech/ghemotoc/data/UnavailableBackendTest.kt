package tech.ghemotoc.data

import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals

class UnavailableBackendTest {
    @Test
    fun aBuildWithoutSettingsShowsCouldNotLoadInsteadOfCrashing() = runTest {
        val backend = GhemotocBackend.unavailable()
        assertEquals(DataResult.Failure(DataProblem.ServerError), backend.stories.storyPage("under-the-lift"))
        assertEquals(DataResult.Failure(DataProblem.ServerError), backend.blocks.setBlock("inkwolf", true))
    }

    @Test
    fun itsSessionStaysSignedOut() = runTest {
        val session = GhemotocBackend.unavailable().session
        assertEquals(SignInState.SignedOut, session.signInState.first())
        assertEquals(DataResult.Failure(DataProblem.ServerError), session.signInWithEmail("a@example.com", "x"))
    }
}
