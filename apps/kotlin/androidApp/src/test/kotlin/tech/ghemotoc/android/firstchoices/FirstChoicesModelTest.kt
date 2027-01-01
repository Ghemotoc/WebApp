/* The first choices after joining, and the same on one page of Settings (S1-E16-37). Unconfined runs each call at once. */
package tech.ghemotoc.android.firstchoices

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.settings.FakeAccount
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.firstchoices.ChoiceStep
import tech.ghemotoc.ui.firstchoices.FirstChoicesModel

class FirstChoicesModelTest {
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.SignedIn)
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val account = FakeAccount().apply { answers["onboarding_topics"] = """[{"tag_id":"t1","name":"Dragons"}]""" }

    private fun model(ageBand: String): FirstChoicesModel {
        account.answers["my_onboarding"] =
            """{"outcome":"ok","is_due":true,"has_handle":true,"age_band":"$ageBand","country_code":"RO","read_categories":["plays"]}"""
        return FirstChoicesModel(CoroutineScope(Job() + Dispatchers.Unconfined), GhemotocBackend.forTesting(session, account), "en")
    }

    private fun wasSent(name: String) = account.sent.any { it.startsWith(name) }

    @Test
    fun anAdultHasTwoSteps() {
        val model = model("18_plus")
        model.next()
        assertEquals(ChoiceStep.Likes, model.state.value.step)
        model.change { it.copy(readCategories = setOf("poetry")) }
        model.next()
        assertTrue(wasSent("save_my_preferences"))
        assertTrue(model.state.value.isDone)
    }

    @Test
    fun underEighteenTheStepsEndWithStayingSafe() {
        val model = model("16_to_17")
        model.next()
        model.next()
        assertEquals(ChoiceStep.Safety, model.state.value.step)
        model.letAdultsWrite(true)
        assertTrue(wasSent("set_adults_may_message true"))
        assertFalse(model.state.value.isDone)
        model.next()
        assertTrue(model.state.value.isDone)
    }

    @Test
    fun aSkippedStepSavesNothing() {
        val model = model("18_plus")
        model.next()
        model.change { it.copy(readCategories = setOf("poetry")) }
        model.skip()
        assertFalse(wasSent("save_my_preferences"))
        assertTrue(model.state.value.isDone)
    }

    @Test
    fun aStepThatIsNotSavedStaysWithItsChoices() {
        val model = model("18_plus")
        model.next()
        model.change { it.copy(topicTagIds = setOf("t1")) }
        account.failures["save_my_preferences"] = DataResult.Failure(DataProblem.Offline)
        model.next()
        assertTrue(model.state.value.hasFailed)
        assertEquals(ChoiceStep.Likes, model.state.value.step)
        assertEquals(setOf("t1"), model.state.value.picked?.topicTagIds)
    }

    @Test
    fun backGoesOneStepAndLeavesFromTheFirst() {
        val model = model("18_plus")
        model.next()
        assertTrue(model.back())
        assertEquals(ChoiceStep.Language, model.state.value.step)
        assertFalse(model.back())
    }

    @Test
    fun settingsSavesTheChoicesWithoutFinishingTheSteps() {
        val model = model("18_plus")
        model.change { it.copy(writeCategories = setOf("poetry")) }
        model.saveAll()
        assertTrue(model.state.value.hasSaved)
        assertFalse(model.state.value.isDone)
        assertEquals(setOf("poetry"), model.loader.content?.mine?.writeCategories)
    }
}
