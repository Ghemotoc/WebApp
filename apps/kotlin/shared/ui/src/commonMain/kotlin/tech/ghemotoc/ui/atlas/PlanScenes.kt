/*
 * The scenes of a chapter's plan (S1-E16-41; the website's ChapterScenes.tsx).
 * Who calls it: ChapterPlanWindow, under "More details".
 * What it calls next: ChapterPlanModel.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterPlan
import tech.ghemotoc.data.ChapterScene
import tech.ghemotoc.data.Teller
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__plan__whatHappens
import tech.ghemotoc.ui.resources.appAtlas__series__changeFailed
import tech.ghemotoc.ui.resources.atlas__bible__entry__more
import tech.ghemotoc.ui.resources.atlas__chapterPlan__pov
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__add
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__addFailed
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__confirm
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__delete
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__deleteFailed
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__down
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__heading
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__keep
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__none
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__title
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__titleRequired
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__up
import tech.ghemotoc.ui.resources.atlas__chapterPlan__scenes__yes
import tech.ghemotoc.ui.resources.atlas__chapterPlan__status
import tech.ghemotoc.ui.resources.atlas__characters__details__save
import tech.ghemotoc.ui.stories.metaLine

/** The scenes in their order, and "Add scene". */
@Composable
internal fun SceneList(plan: ChapterPlan, model: ChapterPlanModel, onOpen: (PlanStep) -> Unit) = Column {
    SettingsGroup(stringResource(Res.string.atlas__chapterPlan__scenes__heading)) {
        if (plan.scenes.isEmpty()) row { HintLine(stringResource(Res.string.atlas__chapterPlan__scenes__none)) }
        plan.scenes.forEach { scene -> row { SceneRow(scene, plan, model, onOpen) } }
        row { SettingRow(stringResource(Res.string.atlas__chapterPlan__scenes__add), onOpen = { onOpen(PlanStep.Scene("")) }) }
    }
}

/** "The porter's lodge", how far it is and who tells it, with what can be done with it. */
@Composable
private fun SceneRow(scene: ChapterScene, plan: ChapterPlan, model: ChapterPlanModel, onOpen: (PlanStep) -> Unit) {
    val lines = buildList {
        if (scene != plan.scenes.first()) add(stringResource(Res.string.atlas__chapterPlan__scenes__up) to { model.moveScene(scene, step = -1) })
        if (scene != plan.scenes.last()) add(stringResource(Res.string.atlas__chapterPlan__scenes__down) to { model.moveScene(scene, step = 1) })
        add(stringResource(Res.string.atlas__chapterPlan__scenes__delete) to { onOpen(PlanStep.DeleteScene(scene.id)) })
    }
    ListRow(
        scene.title,
        metaLine(
            statusChoices().firstOrNull { it.value == scene.status }?.name,
            plan.characters.firstOrNull { it.id == scene.povCharacterId }?.name,
        ),
        titleLook(),
        onOpen = { onOpen(PlanStep.Scene(scene.id)) },
        after = { ItemMenu(stringResource(Res.string.atlas__bible__entry__more, scene.title), lines) },
    )
}

/** One scene: its title, what happens, how far it is and who tells it. @param id "" for a new one. */
@Composable
internal fun SceneWindow(id: String, plan: ChapterPlan, model: ChapterPlanModel, onClose: () -> Unit, onBack: () -> Unit) {
    val saving by model.saving.collectAsStateWithLifecycle()
    var scene by remember(id) { mutableStateOf(plan.scenes.firstOrNull { it.id == id } ?: ChapterScene("")) }
    var isMissing by remember(id) { mutableStateOf(false) }
    val focus = remember { FocusRequester() }
    val isNew = id.isEmpty()
    val save: () -> Unit = {
        isMissing = scene.title.isBlank()
        if (isMissing) focus.requestFocus() else model.saveScene(scene.copy(title = scene.title.trim(), summary = scene.summary.trim()), onBack)
    }
    val number = if (isNew) plan.scenes.size + 1 else scene.position
    WindowPage(
        if (isNew) stringResource(Res.string.atlas__chapterPlan__scenes__add) else plan.scenes.firstOrNull { it.id == id }?.title.orEmpty(),
        onClose,
        onBack,
        buttons = {
            val words = if (isNew) Res.string.atlas__chapterPlan__scenes__add else Res.string.atlas__characters__details__save
            MainButton(stringResource(words), save, isResting = saving.isBusy)
        },
        problem = failureWords(
            saving.failure,
            if (isNew) Res.string.atlas__chapterPlan__scenes__addFailed else Res.string.appAtlas__series__changeFailed,
        ),
    ) {
        TextField(
            stringResource(Res.string.atlas__chapterPlan__scenes__title, number),
            scene.title,
            onValueChange = {
                scene = scene.copy(title = it.take(LONGEST_TITLE))
                isMissing = false
            },
            fieldModifier = Modifier.focusRequester(focus),
            problem = if (isMissing) stringResource(Res.string.atlas__chapterPlan__scenes__titleRequired) else null,
        )
        TextField(
            stringResource(Res.string.appAtlas__plan__whatHappens),
            scene.summary,
            onValueChange = { scene = scene.copy(summary = it.take(LONGEST_SUMMARY)) },
            minLines = 3,
        )
        SceneRows(scene, plan) { scene = it }
    }
}

/** The two picks of a scene; a scene has no narrator from outside the story. */
@Composable
private fun SceneRows(scene: ChapterScene, plan: ChapterPlan, onChange: (ChapterScene) -> Unit) = SettingsGroup {
    row {
        PickRow(stringResource(Res.string.atlas__chapterPlan__status), statusChoices(), scene.status) { onChange(scene.copy(status = it)) }
    }
    row {
        val teller = scene.povCharacterId?.let(Teller::Character) ?: Teller.Unknown
        PickRow(stringResource(Res.string.atlas__chapterPlan__pov), tellerChoices(plan.characters, hasNarrator = false), teller) { picked ->
            onChange(scene.copy(povCharacterId = (picked as? Teller.Character)?.id))
        }
    }
}

/** "Delete “The porter's lodge”? No undo." */
@Composable
internal fun DeleteSceneWindow(id: String, plan: ChapterPlan, model: ChapterPlanModel, onBack: () -> Unit) {
    val saving by model.saving.collectAsStateWithLifecycle()
    val title = plan.scenes.firstOrNull { it.id == id }?.title.orEmpty()
    DeleteWindow(
        DeleteWords(
            stringResource(Res.string.atlas__chapterPlan__scenes__confirm, title),
            stringResource(Res.string.atlas__chapterPlan__scenes__yes),
            stringResource(Res.string.atlas__chapterPlan__scenes__keep),
        ),
        saving,
        failureWords(saving.failure, Res.string.atlas__chapterPlan__scenes__deleteFailed),
        onDelete = { model.deleteScene(id, onBack) },
        onKeep = onBack,
    )
}
