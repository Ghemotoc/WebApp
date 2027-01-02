/*
 * The plan of a chapter, over the page it was opened from (S1-E16-41; board X24 of 23 Dec 2026;
 * the website's ChapterPlanPanel.tsx).
 * Who calls it: ChapterEditorScreen, from its menu, and StorylinePage, from a chapter.
 * What it calls next: ChapterPlanModel, which saves each change by itself; PlanScenes.kt for the
 * scenes and PlanValueWindow for a number or a short text.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasChapter
import tech.ghemotoc.data.ChapterPlan
import tech.ghemotoc.data.PlanChange
import tech.ghemotoc.data.Teller
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.components.AddChip
import tech.ghemotoc.ui.components.CheckRow
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WordChip
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__plan__title
import tech.ghemotoc.ui.resources.appAtlas__plan__whatHappens
import tech.ghemotoc.ui.resources.appAtlas__series__changeFailed
import tech.ghemotoc.ui.resources.appWrite__openEditor
import tech.ghemotoc.ui.resources.atlas__chapterPlan__act
import tech.ghemotoc.ui.resources.atlas__chapterPlan__addCharacter
import tech.ghemotoc.ui.resources.atlas__chapterPlan__heading
import tech.ghemotoc.ui.resources.atlas__chapterPlan__kind
import tech.ghemotoc.ui.resources.atlas__chapterPlan__location
import tech.ghemotoc.ui.resources.atlas__chapterPlan__moreDetails
import tech.ghemotoc.ui.resources.atlas__chapterPlan__noCharacters
import tech.ghemotoc.ui.resources.atlas__chapterPlan__none
import tech.ghemotoc.ui.resources.atlas__chapterPlan__pov
import tech.ghemotoc.ui.resources.atlas__chapterPlan__present
import tech.ghemotoc.ui.resources.atlas__chapterPlan__status
import tech.ghemotoc.ui.resources.atlas__chapterPlan__wordTarget
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldDate
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldSort
import tech.ghemotoc.ui.resources.atlas__home__heading
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.resources.atlas__nav__characters
import tech.ghemotoc.ui.resources.editor__saveWord__saved
import tech.ghemotoc.ui.resources.editor__saveWord__unsaved
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSize

/**
 * Whose plan it is.
 *
 * @property number the chapter's number, or null for a prologue, another named part or a poem.
 */
internal class PlanOf(val chapterCode: String, val storySlug: String, val number: Int?)

/** The step of the window. */
internal sealed interface PlanStep {
    /** The plan itself. */
    data object Plan : PlanStep

    /** What the website keeps under "More details". */
    data object Details : PlanStep

    /** Who is in the chapter. */
    data object Characters : PlanStep

    /** One number or short text. */
    data class Value(val value: PlanValue) : PlanStep

    /** One scene. @property id "" for a new one. */
    data class Scene(val id: String) : PlanStep

    /** The question before a scene is deleted. */
    data class DeleteScene(val id: String) : PlanStep

    /** The step the arrow goes back to; null for the first. */
    val before: PlanStep?
        get() = when (this) {
            Plan -> null
            Details, Characters -> Plan
            is Value -> if (value.isDetail) Details else Plan
            is Scene, is DeleteScene -> Details
        }
}

/**
 * The window.
 *
 * @param isInAtlas true when it was opened from the Story Atlas: its last row then opens the
 *   chapter's text instead of the Atlas.
 */
@Composable
internal fun ChapterPlanWindow(chapter: PlanOf, isInAtlas: Boolean, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "plan-${chapter.chapterCode}") { ChapterPlanModel(backend, chapter.chapterCode) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    var step by remember { mutableStateOf<PlanStep>(PlanStep.Plan) }
    val close = {
        model.saveNow()
        model.failureSeen()
        onClose()
    }
    // The phone may stop an app in the background without asking, so the text goes out at once.
    LifecycleResumeEffect(model) { onPauseOrDispose { model.saveNow() } }
    val plan = (state as? ScreenState.Ready)?.value
    if (plan == null) {
        WaitingWindow(chapter, state, model.loader::tryAgain, close)
        return
    }
    val go: (PlanStep) -> Unit = {
        model.failureSeen()
        step = it
    }
    when (val open = step) {
        PlanStep.Plan -> PlanPage(chapter, plan, model, close, go) { LastPlanRow(chapter, isInAtlas, close) }
        PlanStep.Details -> DetailsPage(plan, model, close, go)
        PlanStep.Characters -> CharactersStep(plan, model, close, go)
        is PlanStep.Value -> PlanValueWindow(open.value, plan.plan, model, close) { go(open.before ?: PlanStep.Plan) }
        is PlanStep.Scene -> SceneWindow(open.id, plan, model, close) { go(PlanStep.Details) }
        is PlanStep.DeleteScene -> DeleteSceneWindow(open.id, plan, model) { go(PlanStep.Details) }
    }
}

/** "Plan for chapter 4"; a prologue or a poem has no number to name. */
@Composable
private fun planTitle(chapter: PlanOf): String =
    if (chapter.number == null) stringResource(Res.string.atlas__chapterPlan__heading) else stringResource(Res.string.appAtlas__plan__title, chapter.number)

/** The plan is being read, or why it can't be. */
@Composable
private fun WaitingWindow(chapter: PlanOf, state: ScreenState<ChapterPlan>, onTryAgain: () -> Unit, onClose: () -> Unit) {
    val title = planTitle(chapter)
    WindowPage(title, onClose) {
        if (state is ScreenState.Problem) {
            CouldNotLoad(state.problem, failedTries = 0, onTryAgain, wholePage = false)
        } else {
            LoadingPlaceholder(title) { SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderList)) }
        }
    }
}

/** What happens, who is there, and the rows a writer needs most. */
@Composable
private fun PlanPage(
    chapter: PlanOf,
    plan: ChapterPlan,
    model: ChapterPlanModel,
    onClose: () -> Unit,
    onOpen: (PlanStep) -> Unit,
    lastRow: @Composable () -> Unit,
) {
    val fields = plan.plan
    PlanFrame(planTitle(chapter), model, onClose) {
        SummaryField(fields.summary, model)
        PresentCharacters(plan) { onOpen(PlanStep.Characters) }
        SettingsGroup {
            row {
                PickRow(stringResource(Res.string.atlas__chapterPlan__kind), kindChoices(), fields.kind) { kind ->
                    model.change(PlanChange.Kind(kind)) { copy(kind = kind) }
                }
            }
            row {
                PickRow(stringResource(Res.string.atlas__chapterPlan__status), statusChoices(), fields.status) { status ->
                    model.change(PlanChange.Status(status)) { copy(status = status) }
                }
            }
            row {
                val words = fields.wordTarget?.let { groupedNumber(it, interfaceLanguage()) }
                ValueRow(stringResource(Res.string.atlas__chapterPlan__wordTarget), words) { onOpen(PlanStep.Value(PlanValue.WordTarget)) }
            }
            row {
                val value = fields.worldSort?.let(::sortValueText)
                ValueRow(stringResource(Res.string.atlas__chapterPlan__worldSort), value) { onOpen(PlanStep.Value(PlanValue.WorldSort)) }
            }
            row { SettingRow(stringResource(Res.string.atlas__chapterPlan__moreDetails), onOpen = { onOpen(PlanStep.Details) }) }
            row(lastRow)
        }
    }
}

/** The window around a step whose picks save by themselves; why one didn't stands at its foot. */
@Composable
internal fun PlanFrame(
    title: String,
    model: ChapterPlanModel,
    onClose: () -> Unit,
    onBack: (() -> Unit)? = null,
    content: @Composable () -> Unit,
) {
    val saving by model.saving.collectAsStateWithLifecycle()
    val problem = failureWords(saving.failure, Res.string.appAtlas__series__changeFailed)
    WindowPage(title, onClose, onBack, foot = problem?.let { words -> { PlanProblem(words) } }) { content() }
}

/** What happens in the chapter. It has no button: the line under it says when it is safe. */
@Composable
private fun SummaryField(saved: String, model: ChapterPlanModel) {
    val typed by model.summary.collectTyped()
    val text = typed
    TextField(
        stringResource(Res.string.appAtlas__plan__whatHappens),
        text ?: saved,
        onValueChange = model::writeSummary,
        hint = when {
            text == null -> null
            text.trim() == saved -> stringResource(Res.string.editor__saveWord__saved)
            else -> stringResource(Res.string.editor__saveWord__unsaved)
        },
        minLines = 3,
    )
}

/** The characters in the chapter, and the way to pick others. */
@Composable
private fun PresentCharacters(plan: ChapterPlan, onChange: () -> Unit) = Column {
    FieldLabel(stringResource(Res.string.atlas__nav__characters))
    ChipRow {
        plan.characters.filter { it.id in plan.presentIds }.forEach { WordChip(it.name) }
        AddChip(stringResource(Res.string.atlas__ideas__add__button), stringResource(Res.string.atlas__chapterPlan__addCharacter), onChange)
    }
}

/** A row that opens one value; "None" while there is none. */
@Composable
private fun ValueRow(name: String, value: String?, onOpen: () -> Unit) =
    SettingRow(name, onOpen, value = value?.ifBlank { null } ?: stringResource(Res.string.atlas__chapterPlan__none))

/** The way to the Story Atlas, or from the Atlas to the chapter's text. */
@Composable
private fun LastPlanRow(chapter: PlanOf, isInAtlas: Boolean, onClose: () -> Unit) {
    val navigator = LocalAppNavigator.current
    val open = { route: AppRoute ->
        onClose()
        navigator.open(route)
    }
    if (isInAtlas) {
        SettingRow(stringResource(Res.string.appWrite__openEditor), onOpen = { open(AppRoute.ChapterEditor(chapter.chapterCode)) })
    } else {
        SettingRow(stringResource(Res.string.atlas__home__heading), onOpen = { open(AppRoute.Atlas(chapter.storySlug)) })
    }
}

/** Ticks who is in the chapter; each tick saves at once. */
@Composable
private fun CharactersStep(plan: ChapterPlan, model: ChapterPlanModel, onClose: () -> Unit, onOpen: (PlanStep) -> Unit) =
    PlanFrame(stringResource(Res.string.atlas__chapterPlan__present), model, onClose, onBack = { onOpen(PlanStep.Plan) }) {
        if (plan.characters.isEmpty()) HintLine(stringResource(Res.string.atlas__chapterPlan__noCharacters))
        SettingsGroup {
            plan.characters.forEach { character ->
                row {
                    CheckRow(character.name, line = null, character.id in plan.presentIds) { isPresent ->
                        model.setPresent(character.id, isPresent)
                    }
                }
            }
        }
    }

/** Who tells it, its act, when and where it happens, and its scenes. */
@Composable
private fun DetailsPage(plan: ChapterPlan, model: ChapterPlanModel, onClose: () -> Unit, onOpen: (PlanStep) -> Unit) {
    val fields = plan.plan
    PlanFrame(stringResource(Res.string.atlas__chapterPlan__moreDetails), model, onClose, onBack = { onOpen(PlanStep.Plan) }) {
        SettingsGroup {
            row {
                val tellers = tellerChoices(plan.characters, hasNarrator = true)
                PickRow(stringResource(Res.string.atlas__chapterPlan__pov), tellers, fields.teller) { teller ->
                    model.change(PlanChange.ToldBy(teller)) {
                        copy(povCharacterId = (teller as? Teller.Character)?.id, isToldByNarrator = teller == Teller.Narrator)
                    }
                }
            }
            row { ActRow(plan, model) }
            row {
                ValueRow(stringResource(Res.string.atlas__chapterPlan__worldDate), fields.worldDate) { onOpen(PlanStep.Value(PlanValue.WorldDate)) }
            }
            row {
                ValueRow(stringResource(Res.string.atlas__chapterPlan__location), fields.location) { onOpen(PlanStep.Value(PlanValue.Location)) }
            }
        }
        SceneList(plan, model, onOpen)
    }
}

/** The act it belongs to. */
@Composable
private fun ActRow(plan: ChapterPlan, model: ChapterPlanModel) {
    val none = PickChoice<String?>(null, stringResource(Res.string.atlas__chapterPlan__none))
    val acts = listOf(none) + plan.acts.map { PickChoice(it.id, actHeading(it.position, it.name)) }
    PickRow(stringResource(Res.string.atlas__chapterPlan__act), acts, plan.plan.actId) { act ->
        model.change(PlanChange.Act(act)) { copy(actId = act) }
    }
}

/** The number a plan's title names. @param kind only a plain chapter has one. */
internal fun planNumber(kind: String, number: Int): Int? = number.takeIf { kind == AtlasChapter.NUMBERED }
