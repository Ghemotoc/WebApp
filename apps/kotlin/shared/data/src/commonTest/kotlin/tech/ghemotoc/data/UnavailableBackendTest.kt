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
        val backend = GhemotocBackend.unavailable()
        assertEquals(SignInState.SignedOut, backend.session.signInState.first())
        assertEquals(
            SignInResult.Failed(DataProblem.ServerError),
            backend.signIn.withPassword("lia@example.com", "a password"),
        )
    }
}
