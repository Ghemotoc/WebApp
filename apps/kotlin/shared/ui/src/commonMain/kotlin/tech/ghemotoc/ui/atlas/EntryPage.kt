/*
 * One entry of the story world: its text, its tags, what links to it and whether readers see it
 * (S1-E16-28; board X26).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository; the pages an entry is mentioned on.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Arrangement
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
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.datetime.number
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasChapter
import tech.ghemotoc.data.AtlasRepository
import tech.ghemotoc.data.AtlasWorld
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.Mention
import tech.ghemotoc.data.PlanVisibility
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.WorldEntry
import tech.ghemotoc.data.map
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WordChip
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.pagetext.PageMarkdown
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__noText
import tech.ghemotoc.ui.resources.appAtlas__titleMissing
import tech.ghemotoc.ui.resources.atlas__bible__entry__body
import tech.ghemotoc.ui.resources.atlas__bible__entry__delete__button
import tech.ghemotoc.ui.resources.atlas__bible__entry__delete__confirm
import tech.ghemotoc.ui.resources.atlas__bible__entry__delete__failed
import tech.ghemotoc.ui.resources.atlas__bible__entry__delete__keep
import tech.ghemotoc.ui.resources.atlas__bible__entry__edit
import tech.ghemotoc.ui.resources.atlas__bible__entry__more
import tech.ghemotoc.ui.resources.atlas__bible__entry__tags
import tech.ghemotoc.ui.resources.atlas__bible__entry__tagsHint
import tech.ghemotoc.ui.resources.atlas__bible__entry__title
import tech.ghemotoc.ui.resources.atlas__bible__heading
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__heading
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__loadFailed
import tech.ghemotoc.ui.resources.atlas__readers__item__entryHint
import tech.ghemotoc.ui.resources.atlas__readers__item__heading
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.atlas__series__join__kind__character
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__chapter
import tech.ghemotoc.ui.resources.manageChapters__save
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What the page shows. @property mentions what links to the entry, or null when that couldn't be read. */
private data class EntryContent(
    val world: AtlasWorld,
    val entry: WorldEntry?,
    val visibility: PlanVisibility,
    val mentions: List<Mention>?,
)

/** The database's limits for tags. */
private const val MOST_TAGS = 20
private const val LONGEST_TAG = 40

/** The window that is open. */
private enum class EntryWindow { Edit, Delete }

/** The page. */
@Composable
internal fun EntryPage(storySlug: String, entryId: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-entry-$entryId") { AtlasPageModel(backend) { readEntry(backend, storySlug, entryId) } }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val saving by model.saving.collectAsStateWithLifecycle()
    var window by rememberSaveable { mutableStateOf<EntryWindow?>(null) }
    val entry = (state as? ScreenState.Ready)?.value?.entry
    val lines = listOf(
        stringResource(Res.string.atlas__bible__entry__edit) to { window = EntryWindow.Edit },
        stringResource(Res.string.atlas__bible__entry__delete__button) to { window = EntryWindow.Delete },
    )
    AtlasFrame(
        model,
        entry?.title,
        stringResource(Res.string.atlas__bible__heading),
        modifier,
        notice = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed).takeIf { window == null },
        buttons = { if (entry != null) ItemMenu(stringResource(Res.string.atlas__bible__entry__more, entry.title), lines) },
    ) { content ->
        if (entry == null) {
            ItemGone(model.loader::tryAgain)
        } else {
            EntrySheet(entry, content, storySlug, model)
            window?.let { OpenWindow(it, entry, model) { window = null } }
        }
    }
}

/** Reads the entry, what readers see of it and what links to it. */
private suspend fun readEntry(backend: GhemotocBackend, storySlug: String, entryId: String): DataResult<EntryContent> =
    backend.atlas.world(storySlug).then { world ->
        val entry = world.entries.firstOrNull { it.id == entryId }
        backend.readerView.visibility(storySlug).map { visibility ->
            // The list of links is extra: without it the page still shows the entry.
            val mentions = entry?.let { (backend.atlas.mentionsOf(storySlug, it.id, it.title) as? DataResult.Success)?.value }
            EntryContent(world, entry, visibility, mentions)
        }
    }

/** The section, the text, the tags, the links and what readers see. */
@Composable
private fun EntrySheet(entry: WorldEntry, content: EntryContent, storySlug: String, model: AtlasPageModel<EntryContent>) {
    val section = content.world.sections.firstOrNull { it.id == entry.sectionId }
    PageList {
        item(key = "text") {
            PageSection {
                Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                    if (section != null) MetaText(sectionName(section.preset, section.name))
                    EntryText(entry)
                }
            }
        }
        mentionRows(content.mentions, storySlug)
        item(key = "readers") {
            PageSection(top = GhemotocSpace.section) {
                val heading = stringResource(Res.string.atlas__readers__item__heading)
                VisibilityRows(PlanItem(entry.id, storySlug), content.visibility, Res.string.atlas__readers__item__entryHint, { model.save(it) }, heading)
            }
        }
    }
}

/** The text with its tags. Only the writer sees tags, as on the website. */
@Composable
private fun EntryText(entry: WorldEntry) {
    if (entry.body.isBlank()) {
        HintLine(stringResource(Res.string.appAtlas__noText))
    } else {
        PageMarkdown(withoutLinkMarks(entry.body), interfaceLanguage())
    }
    if (entry.tags.isNotEmpty()) ChipRow { entry.tags.forEach { WordChip(it) } }
}

/** "Mentioned in", with what links to the entry; nothing when nothing does. */
private fun LazyListScope.mentionRows(mentions: List<Mention>?, storySlug: String) {
    if (mentions?.isEmpty() == true) return
    item(key = "mentions") {
        PageSection(top = GhemotocSpace.section) {
            Column {
                SectionTitle(stringResource(Res.string.atlas__links__mentionedIn__heading))
                if (mentions == null) HintLine(stringResource(Res.string.atlas__links__mentionedIn__loadFailed))
            }
        }
    }
    pageRows(mentions.orEmpty(), key = { "${it.kind}-${it.ref}" }) { MentionRow(it, storySlug) }
}

/** One place that links to the entry; a tap opens it. */
@Composable
private fun MentionRow(mention: Mention, storySlug: String) {
    val navigator = LocalAppNavigator.current
    val (kind, route) = when (mention.kind) {
        "character" -> Res.string.atlas__series__join__kind__character to AppRoute.Atlas(storySlug, AtlasPage.Character, mention.ref)
        "chapter" -> Res.string.atlas__storyline__timeline__chapter to AppRoute.ChapterEditor(mention.ref)
        else -> Res.string.atlas__bible__heading to AppRoute.Atlas(storySlug, AtlasPage.Entry, mention.ref)
    }
    val number = mention.number
    val name = if (mention.kind == "chapter" && number != null) {
        chapterTitle(AtlasChapter.NUMBERED, number, mention.title.trim(), isPoetry = false)
    } else {
        mention.title
    }
    ListRow(name, stringResource(kind), titleLook(), onOpen = { navigator.open(route) })
}

/** The window the writer opened. */
@Composable
private fun OpenWindow(window: EntryWindow, entry: WorldEntry, model: AtlasPageModel<EntryContent>, onClosed: () -> Unit) {
    val close = {
        model.failureSeen()
        onClosed()
    }
    when (window) {
        EntryWindow.Edit -> EditEntryWindow(entry, model, close)
        EntryWindow.Delete -> DeleteEntryWindow(entry, model, close)
    }
}

/** "stairs, night" as separate tags, inside the database's limits. */
fun tagsFrom(typed: String): List<String> =
    typed.split(',').map { it.trim().take(LONGEST_TAG) }.filter { it.isNotEmpty() }.distinct().take(MOST_TAGS)

/** Title, text and tags. */
@Composable
private fun EditEntryWindow(entry: WorldEntry, model: AtlasPageModel<EntryContent>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val saving by model.saving.collectAsStateWithLifecycle()
    var title by rememberSaveable { mutableStateOf(entry.title) }
    var body by rememberSaveable { mutableStateOf(entry.body) }
    var tags by rememberSaveable { mutableStateOf(entry.tags.joinToString(", ")) }
    var isMissing by rememberSaveable { mutableStateOf(false) }
    val focus = remember { FocusRequester() }
    val save: () -> Unit = {
        isMissing = title.isBlank()
        if (isMissing) focus.requestFocus() else model.save({ atlas.saveEntry(entry.id, title.trim(), body, tagsFrom(tags)) }) { onClose() }
    }
    WindowPage(
        stringResource(Res.string.atlas__bible__entry__edit),
        onClose,
        buttons = { MainButton(stringResource(Res.string.manageChapters__save), save, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed),
    ) {
        TextField(
            stringResource(Res.string.atlas__bible__entry__title),
            title,
            onValueChange = {
                title = it.take(LONGEST_TITLE)
                isMissing = false
            },
            fieldModifier = Modifier.focusRequester(focus),
            problem = if (isMissing) stringResource(Res.string.appAtlas__titleMissing) else null,
        )
        TextField(stringResource(Res.string.atlas__bible__entry__body), body, onValueChange = { body = it }, minLines = 5)
        TextField(
            stringResource(Res.string.atlas__bible__entry__tags),
            tags,
            onValueChange = { tags = it },
            hint = stringResource(Res.string.atlas__bible__entry__tagsHint),
        )
    }
}

@Composable
private fun DeleteEntryWindow(entry: WorldEntry, model: AtlasPageModel<EntryContent>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val navigator = LocalAppNavigator.current
    val saving by model.saving.collectAsStateWithLifecycle()
    val words = DeleteWords(
        stringResource(Res.string.atlas__bible__entry__delete__confirm, entry.title),
        stringResource(Res.string.atlas__bible__entry__delete__button),
        stringResource(Res.string.atlas__bible__entry__delete__keep),
    )
    DeleteWindow(
        words,
        saving,
        failureWords(saving.failure, Res.string.atlas__bible__entry__delete__failed),
        onDelete = {
            model.save({ atlas.deleteEntry(entry.id) }) {
                onClose()
                navigator.back()
            }
        },
        onKeep = onClose,
    )
}
