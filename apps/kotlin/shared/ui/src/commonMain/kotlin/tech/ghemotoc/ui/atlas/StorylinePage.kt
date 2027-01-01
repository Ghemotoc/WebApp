/*
 * The chapters of a story act by act, or the poems of a book in order (S1-E16-28; board E28).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository.storyline() and addAct(); ChapterPlanWindow.
 *
 * Moving a chapter is not here: the story's own page has it, with the question before a published
 * chapter changes its number.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ActChapters
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.AtlasChapter
import tech.ghemotoc.data.Storyline
import tech.ghemotoc.data.chapterNumbers
import tech.ghemotoc.data.chaptersByAct
import tech.ghemotoc.data.map
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__newAct
import tech.ghemotoc.ui.resources.atlas__nav__orderOfPoems
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__addFailed
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__addSubmit
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__name
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__nameRequired
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__nameTaken
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__tooMany
import tech.ghemotoc.ui.resources.atlas__storyline__board__empty
import tech.ghemotoc.ui.resources.atlas__storyline__board__noAct
import tech.ghemotoc.ui.resources.atlas__storyline__heading
import tech.ghemotoc.ui.story.isPoetry
import tech.ghemotoc.ui.theme.GhemotocIcons

/** What the page shows. @property isPoetry true when each chapter is a poem. */
private data class StorylineContent(val storyline: Storyline, val isPoetry: Boolean)

/** The page. */
@Composable
internal fun StorylinePage(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-storyline-$storySlug") {
        AtlasPageModel(backend) {
            backend.atlas.counts(storySlug).then { counts ->
                backend.atlas.storyline(storySlug).map { StorylineContent(it, counts.categorySlug == POETRY) }
            }
        }
    }
    val state by model.loader.state.collectAsStateWithLifecycle()
    var isAdding by rememberSaveable { mutableStateOf(false) }
    var planned by remember { mutableStateOf<AtlasChapter?>(null) }
    val isPoetry = (state as? ScreenState.Ready)?.value?.isPoetry == true
    val title = stringResource(if (isPoetry) Res.string.atlas__nav__orderOfPoems else Res.string.atlas__storyline__heading)
    AtlasFrame(
        model,
        title,
        title,
        modifier,
        buttons = { IconButton(GhemotocIcons.Plus, stringResource(Res.string.appAtlas__newAct), onClick = { isAdding = true }) },
    ) { content ->
        val parts = chaptersByAct(content.storyline)
        if (parts.isEmpty()) {
            StartPage { StartMessage(stringResource(Res.string.atlas__storyline__board__empty)) }
        } else {
            val numbers = chapterNumbers(content.storyline.chapters)
            PageList { parts.forEachIndexed { place, part -> actPart(place + 1, part, parts.size > 1, numbers, content.isPoetry) { planned = it } } }
        }
        if (isAdding) NewActWindow(storySlug, model, onClose = { isAdding = false })
        planned?.let { chapter ->
            val number = if (content.isPoetry) null else planNumber(chapter.kind, chapterNumbers(content.storyline.chapters)[chapter.code] ?: chapter.position)
            ChapterPlanWindow(PlanOf(chapter.code, storySlug, number), isInAtlas = true) {
                planned = null
                // The act, the kind and the date may have changed.
                model.loader.reloadAfterChange()
            }
        }
    }
}

/**
 * One act and its chapters.
 *
 * @param onOpen a chapter was tapped; its plan opens, as on the website's board (board X24).
 * @param hasActs true when the story has more than one part, so chapters in no act need a heading too.
 */
private fun LazyListScope.actPart(
    number: Int,
    part: ActChapters,
    hasActs: Boolean,
    numbers: Map<String, Int>,
    isPoetry: Boolean,
    onOpen: (AtlasChapter) -> Unit,
) {
    val act = part.act
    if (act != null || hasActs) {
        item(key = act?.id ?: "no-act") {
            PageSection {
                Column {
                    SectionTitle(if (act == null) stringResource(Res.string.atlas__storyline__board__noAct) else actHeading(number, act.name))
                    if (part.chapters.isEmpty()) HintLine(stringResource(Res.string.atlas__storyline__board__empty))
                }
            }
        }
    }
    pageRows(part.chapters, key = { it.code }) { chapter ->
        ListRow(
            atlasChapterName(chapter, numbers, isPoetry),
            line = null,
            titleLook(),
            onOpen = { onOpen(chapter) },
            end = RowEnd(chapterStatusName(chapter.status)),
        )
    }
}

/** Asks for the name of a new act, which goes after the last one. */
@Composable
private fun NewActWindow(storySlug: String, model: AtlasPageModel<StorylineContent>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val saving by model.saving.collectAsStateWithLifecycle()
    val close = {
        model.failureSeen()
        onClose()
    }
    val usual = when (saving.failure?.hint) {
        "name_taken" -> Res.string.atlas__storyline__board__acts__nameTaken
        "too_many_acts" -> Res.string.atlas__storyline__board__acts__tooMany
        else -> Res.string.atlas__storyline__board__acts__addFailed
    }
    NameWindow(
        NameWords(
            stringResource(Res.string.appAtlas__newAct),
            stringResource(Res.string.atlas__storyline__board__acts__name),
            stringResource(Res.string.atlas__storyline__board__acts__addSubmit),
            stringResource(Res.string.atlas__storyline__board__acts__nameRequired),
        ),
        start = "",
        LONGEST_NAME,
        saving,
        failureWords(saving.failure, usual),
        onSave = { name -> model.save({ atlas.addAct(storySlug, name) }) { close() } },
        onClose = close,
    )
}
