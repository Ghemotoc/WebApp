/*
 * Loads the plan of a chapter and saves each change as it is made (S1-E16-41).
 * Who calls it: ChapterPlanWindow.
 * What it calls next: ChapterPlanRepository; LibraryPageLoader for the reading.
 *
 * There is no Save button on the plan itself: a pick saves at once, and what happens in the chapter
 * saves a moment after the last letter and when the window closes.
 */
package tech.ghemotoc.ui.atlas

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import tech.ghemotoc.data.ChapterPlan
import tech.ghemotoc.data.ChapterPlanFields
import tech.ghemotoc.data.ChapterPlanRepository
import tech.ghemotoc.data.ChapterScene
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.PlanChange
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.library.LibraryPageLoader

/** How long after the last letter the text is saved. */
internal const val PLAN_SAVE_AFTER_MILLIS = 1_000L

/** The longest text of what happens, in the chapter or in a scene (the database's limit). */
internal const val LONGEST_SUMMARY = 5000

/** Keeps the plan while the phone turns. @param code the chapter. */
class ChapterPlanModel(backend: GhemotocBackend, private val code: String) : ViewModel() {
    private val plans: ChapterPlanRepository = backend.chapterPlans
    private val current = MutableStateFlow(AtlasSaving())
    private val typed = MutableStateFlow<String?>(null)

    // One change after the other, so the plan never ends up with an older pick.
    private val oneAtATime = Mutex()
    private var waiting: Job? = null

    // The plan as the account last sent it, for when a pick doesn't save, and the changes on their way.
    private var known: ChapterPlan? = null
    private var onTheirWay = 0

    /** Loads the plan. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { plans.plan(code) }

    /** The change on its way, and why the last one didn't save. */
    val saving: StateFlow<AtlasSaving> = current.asStateFlow()

    /** What happens, as the writer types it; null until the first letter. */
    val summary: StateFlow<String?> = typed.asStateFlow()

    /**
     * Changes one field.
     *
     * @param shown the same change for the page, which shows it before the database has answered.
     */
    fun change(change: PlanChange, shown: ChapterPlanFields.() -> ChapterPlanFields) {
        show { it.copy(plan = it.plan.shown()) }
        save({ plans.change(code, change) })
    }

    /** Puts a character in the chapter or takes them out. */
    fun setPresent(characterId: String, isPresent: Boolean) {
        show { it.copy(presentIds = if (isPresent) it.presentIds + characterId else it.presentIds - characterId) }
        save({ plans.setPresent(code, characterId, isPresent) })
    }

    /** Saves [scene]; one without an ID is new and goes after the last. */
    fun saveScene(scene: ChapterScene, onSaved: () -> Unit) = save(
        {
            if (scene.id.isNotEmpty()) {
                plans.saveScene(scene)
            } else {
                plans.addScene(code, scene.title).then { id -> plans.saveScene(scene.copy(id = id)) }
            }
        },
        onSaved,
    )

    /** Moves a scene one place. @param step -1 for earlier, 1 for later. */
    fun moveScene(scene: ChapterScene, step: Int) = save({ plans.moveScene(scene.id, scene.position + step) })

    /** Deletes a scene for good. */
    fun deleteScene(sceneId: String, onSaved: () -> Unit) = save({ plans.deleteScene(sceneId) }, onSaved)

    /** The writer typed in "What happens". */
    fun writeSummary(text: String) {
        typed.value = text.take(LONGEST_SUMMARY)
        waiting?.cancel()
        waiting = viewModelScope.launch {
            delay(PLAN_SAVE_AFTER_MILLIS)
            saveSummary()
        }
    }

    /** The window closes, or the app goes to the background: the text goes out now. */
    fun saveNow() {
        waiting?.cancel()
        saveSummary()
    }

    /** The writer has seen why it didn't save. */
    fun failureSeen() {
        current.value = current.value.copy(failure = null)
    }

    /** Sends the text, unless the account has it already. */
    private fun saveSummary() {
        val text = typed.value?.trim() ?: return
        if (text == loader.content?.plan?.summary) return
        save({ plans.change(code, PlanChange.Summary(text)) }) { loader.update { it.withSummary(text) } }
    }

    /** Shows a pick before the database has answered. */
    private fun show(change: (ChapterPlan) -> ChapterPlan) {
        if (onTheirWay == 0) known = loader.content
        loader.update(change)
    }

    /**
     * Sends one change, then reads the plan again, so the page shows what the database holds. While
     * more changes wait their turn it isn't read, or their picks would jump back for a moment.
     */
    private fun save(change: suspend () -> DataResult<Unit>, onSaved: () -> Unit = {}) {
        onTheirWay += 1
        viewModelScope.launch {
            oneAtATime.withLock {
                current.value = AtlasSaving(isBusy = true)
                // A change that has started is finished, also when the page closes meanwhile.
                val answer = withContext(NonCancellable) { change() }
                current.value = AtlasSaving(failure = answer as? DataResult.Failure)
                if (answer is DataResult.Success) onSaved() else known?.let { before -> loader.update { before } }
                onTheirWay -= 1
                if (onTheirWay == 0) loader.reloadAfterChange()
            }
        }
    }
}

private fun ChapterPlan.withSummary(text: String): ChapterPlan = copy(plan = plan.copy(summary = text))
