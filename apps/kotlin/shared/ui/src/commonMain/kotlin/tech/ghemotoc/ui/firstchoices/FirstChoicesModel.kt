/*
 * The first choices after joining, step by step, and the same choices on one page of Settings
 * (S1-E16-37; on the website src/features/onboarding/, story S1-E2-06).
 * Who calls it: FirstChoicesScreen and LikesScreen. FirstChoicesModelTest covers it.
 * What it calls next: FirstChoicesRepository, and MemberSettingsRepository for messages from adults.
 */
package tech.ghemotoc.ui.firstchoices

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.ChoicesPage
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.FirstChoices
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.library.LibraryPageLoader

/** A step. Adults have the first two. */
enum class ChoiceStep { Language, Likes, Safety }

/**
 * The page.
 *
 * @property step the step that shows.
 * @property picked the choices with what was changed since the last save, or null before any change.
 * @property isDone the steps are finished, so the page can close.
 */
data class ChoicesState(
    val step: ChoiceStep = ChoiceStep.Language,
    val picked: FirstChoices? = null,
    val isSaving: Boolean = false,
    val hasFailed: Boolean = false,
    val hasSaved: Boolean = false,
    val isDone: Boolean = false,
)

/** Keeps the step and the choices while the phone turns. @param language names the topics. */
class FirstChoicesViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    /** The steps. */
    val model = FirstChoicesModel(viewModelScope, backend, language)
}

/** The steps, and the one page of Settings. @param language names the topics; step 1 can change it. */
class FirstChoicesModel(private val scope: CoroutineScope, private val backend: GhemotocBackend, private var language: String) {
    private val repository = backend.firstChoices

    /** The saved choices and what there is to pick. */
    val loader = LibraryPageLoader(scope, backend.session.signInState) { repository.page(language) }

    private val current = MutableStateFlow(ChoicesState())

    /** What the page draws beside [loader]. */
    val state: StateFlow<ChoicesState> = current.asStateFlow()

    /** The app changed to [newLanguage]: the topics are read again and the choices stay. */
    fun speak(newLanguage: String) {
        if (newLanguage == language) return
        language = newLanguage
        loader.refreshQuietly()
    }

    /** Shows a choice; it is saved with the step. */
    fun change(apply: (FirstChoices) -> FirstChoices) {
        val saved = loader.content?.mine ?: return
        current.update { if (it.isSaving) it else it.copy(picked = apply(it.picked ?: saved), hasFailed = false, hasSaved = false) }
    }

    /** Saves the step that shows, then goes to the next one or finishes. */
    fun next() = run { page, picked ->
        when (current.value.step) {
            ChoiceStep.Language -> saveCounty(page, picked)
            ChoiceStep.Likes -> saveLikes(page, picked)
            // The switch on this step saved itself.
            ChoiceStep.Safety -> true
        } && goOn(page)
    }

    /** Drops what was changed on this step, then goes on. */
    fun skip() = run { page, _ ->
        current.update { it.copy(picked = null) }
        goOn(page)
    }

    /** One step back. @return false on the first step, where Back leaves the page. */
    fun back(): Boolean {
        val step = current.value.step
        if (step == ChoiceStep.Language || current.value.isSaving) return false
        current.update { it.copy(step = ChoiceStep.entries[step.ordinal - 1], hasFailed = false) }
        return true
    }

    /** At 16 and 17: messages from adults, saved at once. */
    fun letAdultsWrite(isAllowed: Boolean) = run { page, picked ->
        val isSaved = backend.memberSettings.setAdultsMayMessage(isAllowed) is DataResult.Success
        if (isSaved) keep(page, picked.copy(adultsMayMessage = isAllowed))
        isSaved
    }

    /** Settings › What you like: saves the county and the likes together. */
    fun saveAll() = run { page, picked ->
        val isSaved = saveCounty(page, picked) && saveLikes(page, picked)
        current.update { it.copy(hasSaved = isSaved) }
        isSaved
    }

    /** Does [work] once at a time; its false says that something wasn't saved. */
    private fun run(work: suspend (ChoicesPage, FirstChoices) -> Boolean) {
        val page = loader.content ?: return
        if (current.value.isSaving) return
        current.update { it.copy(isSaving = true, hasFailed = false, hasSaved = false) }
        scope.launch {
            val isSaved = work(page, current.value.picked ?: page.mine)
            current.update { it.copy(isSaving = false, hasFailed = !isSaved) }
        }
    }

    private suspend fun saveCounty(page: ChoicesPage, picked: FirstChoices): Boolean {
        // A county of another country isn't offered, so it goes when the member moves (COUNTRY-2).
        val county = picked.regionCode?.takeIf { code -> page.counties.any { it.code == code } }
        if (county == page.mine.regionCode) return true
        val isSaved = repository.saveCounty(county) is DataResult.Success
        if (isSaved) keep(page, page.mine.copy(regionCode = county))
        return isSaved
    }

    private suspend fun saveLikes(page: ChoicesPage, picked: FirstChoices): Boolean {
        val isSaved = repository.saveLikes(picked) is DataResult.Success
        if (isSaved) keep(page, picked)
        return isSaved
    }

    /** What was saved is what the next step starts from. */
    private fun keep(page: ChoicesPage, saved: FirstChoices) = loader.update { page.copy(mine = saved) }

    /** The next step, or the end. */
    private suspend fun goOn(page: ChoicesPage): Boolean {
        val steps = stepsFor(page.mine)
        val next = steps.getOrNull(steps.indexOf(current.value.step) + 1)
        if (next != null) {
            current.update { it.copy(step = next) }
            return true
        }
        val isFinished = repository.finish() is DataResult.Success
        current.update { it.copy(isDone = isFinished) }
        return isFinished
    }
}

/** The steps of this member: staying safe only under 18. */
fun stepsFor(member: FirstChoices): List<ChoiceStep> =
    if (member.isUnder18) ChoiceStep.entries else listOf(ChoiceStep.Language, ChoiceStep.Likes)
