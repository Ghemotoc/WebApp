/*
 * Checks a settings page whose choices save at once (APPS-ME-1).
 * Who calls it: Gradle (:androidApp:testDebugUnitTest).
 */
package tech.ghemotoc.android.settings

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.PrivacySettings
import tech.ghemotoc.data.PrivacySwitch
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.settings.SettingsPageModel
import tech.ghemotoc.ui.settings.profileSwitchesFor

class SettingsPageModelTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val offline = DataResult.Failure(DataProblem.Offline)
    private val saved = DataResult.Success(Unit)

    private fun model() = SettingsPageModel(scope, MutableStateFlow(SignInState.SignedIn)) {
        DataResult.Success(listOf("a"))
    }

    private fun shown(model: SettingsPageModel<List<String>>) = (model.state.value as ScreenState.Ready).value

    @Test
    fun aChangeShowsBeforeItIsSaved() {
        val answer = CompletableDeferred<DataResult<Unit>>()
        val model = model()
        model.change({ it + "b" }) { answer.await() }
        assertEquals(listOf("a", "b"), shown(model))
        answer.complete(saved)
        assertEquals(listOf("a", "b"), shown(model))
        assertFalse(model.hasFailed.value)
    }

    @Test
    fun onlyTheChangeThatFailedGoesBack() {
        val first = CompletableDeferred<DataResult<Unit>>()
        val model = model()
        model.change({ it + "b" }) { first.await() }
        model.change({ it + "c" }) { saved }
        first.complete(offline)
        assertEquals(listOf("a", "c"), shown(model))
        assertTrue(model.hasFailed.value)
    }

    @Test
    fun theNextChangeClearsTheProblem() {
        val model = model()
        model.change({ it + "b" }) { offline }
        assertTrue(model.hasFailed.value)
        model.change({ it + "c" }) { saved }
        assertFalse(model.hasFailed.value)
    }

    @Test
    fun aMemberUnder18IsNotOfferedWritingRightNow() {
        assertFalse(PrivacySwitch.WritingNow in profileSwitchesFor(PrivacySettings(isUnder18 = true)))
        assertTrue(PrivacySwitch.WritingNow in profileSwitchesFor(PrivacySettings(isUnder18 = false)))
    }

    @Test
    fun searchEnginesAreAskedAboutOnlyWhereTheDatabaseAllowsIt() {
        assertFalse(PrivacySwitch.StoriesInSearch in profileSwitchesFor(PrivacySettings()))
        assertTrue(PrivacySwitch.StoriesInSearch in profileSwitchesFor(PrivacySettings(canShowStoriesInSearch = true)))
    }
}
