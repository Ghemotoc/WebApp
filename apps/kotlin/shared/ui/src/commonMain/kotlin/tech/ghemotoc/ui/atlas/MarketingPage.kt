/*
 * The marketing notes of a story, which only its writer sees (S1-E16-41; the website's
 * MarketingPage.tsx, S1-E17-29). The back cover and the QR code stay on the website.
 * Who calls it: AtlasScreen.
 * What it calls next: MarketingRepository; MarketingWindows; OwnStoryRepository for the blurb.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.MarketingNotes
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HeadingWithLink
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__bible__entry__edit
import tech.ghemotoc.ui.resources.atlas__marketing__details__add
import tech.ghemotoc.ui.resources.atlas__marketing__fields__back_cover_blurb
import tech.ghemotoc.ui.resources.atlas__marketing__fields__comparable_titles
import tech.ghemotoc.ui.resources.atlas__marketing__fields__hooks_keywords
import tech.ghemotoc.ui.resources.atlas__marketing__fields__launch_notes
import tech.ghemotoc.ui.resources.atlas__marketing__fields__query_pitch
import tech.ghemotoc.ui.resources.atlas__marketing__hints__comparable_titles
import tech.ghemotoc.ui.resources.atlas__marketing__hints__hooks_keywords
import tech.ghemotoc.ui.resources.atlas__marketing__hints__launch_notes
import tech.ghemotoc.ui.resources.atlas__marketing__hints__query_pitch
import tech.ghemotoc.ui.resources.atlas__marketing__useOnStoryPage__button
import tech.ghemotoc.ui.resources.atlas__marketing__useOnStoryPage__done
import tech.ghemotoc.ui.resources.atlas__marketing__useOnStoryPage__empty
import tech.ghemotoc.ui.resources.atlas__marketing__useOnStoryPage__failed
import tech.ghemotoc.ui.resources.atlas__marketing__useOnStoryPage__hint
import tech.ghemotoc.ui.resources.atlas__nav__marketing
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The longest blurb the story page takes, so the note can always go there. */
internal const val LONGEST_BLURB = 500

/**
 * A ready-made note.
 *
 * @property field its name in the database.
 * @property hint what belongs in it; null for the blurb, whose window counts its characters instead.
 * @property longest how many characters it takes.
 */
internal enum class MarketingNote(val field: String, val title: StringResource, val hint: StringResource?, val longest: Int) {
    Blurb("back_cover_blurb", Res.string.atlas__marketing__fields__back_cover_blurb, null, LONGEST_BLURB),
    Titles("comparable_titles", Res.string.atlas__marketing__fields__comparable_titles, Res.string.atlas__marketing__hints__comparable_titles, 1000),
    Hooks("hooks_keywords", Res.string.atlas__marketing__fields__hooks_keywords, Res.string.atlas__marketing__hints__hooks_keywords, 1000),
    Pitch("query_pitch", Res.string.atlas__marketing__fields__query_pitch, Res.string.atlas__marketing__hints__query_pitch, 3000),
    Launch("launch_notes", Res.string.atlas__marketing__fields__launch_notes, Res.string.atlas__marketing__hints__launch_notes, 5000),
}

/** What stands for "a new note" where a window needs the ID of one. */
internal const val NEW_DETAIL = "new"

/** The page. */
@Composable
internal fun MarketingPage(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-marketing-$storySlug") { AtlasPageModel(backend) { backend.marketing.notes(storySlug) } }
    val saving by model.saving.collectAsStateWithLifecycle()
    var note by rememberSaveable { mutableStateOf<MarketingNote?>(null) }
    var detailId by rememberSaveable { mutableStateOf<String?>(null) }
    val title = stringResource(Res.string.atlas__nav__marketing)
    val isWindowOpen = note != null || detailId != null
    // On the page itself only the blurb is sent somewhere.
    val notice = failureWords(saving.failure, Res.string.atlas__marketing__useOnStoryPage__failed).takeIf { !isWindowOpen }
    AtlasFrame(model, title, title, modifier, notice) { notes ->
        PageList {
            readyMadeNotes(notes, storySlug, model) { note = it }
            ownNotes(notes) { detailId = it }
        }
        note?.let { open ->
            MarketingNoteWindow(open, notes.notes[open.field].orEmpty(), storySlug, model) {
                model.failureSeen()
                note = null
            }
        }
        detailId?.let { id ->
            MarketingDetailWindow(notes.ownDetails.firstOrNull { it.id == id }, storySlug, model) {
                model.failureSeen()
                detailId = null
            }
        }
    }
}

private fun LazyListScope.readyMadeNotes(
    notes: MarketingNotes,
    storySlug: String,
    model: AtlasPageModel<MarketingNotes>,
    onEdit: (MarketingNote) -> Unit,
) {
    MarketingNote.entries.forEach { note ->
        item(key = note.field) {
            val text = notes.notes[note.field].orEmpty()
            val empty = stringResource(note.hint ?: Res.string.atlas__marketing__useOnStoryPage__empty)
            NoteOnPage(stringResource(note.title), text, empty, onEdit = { onEdit(note) }) {
                if (note == MarketingNote.Blurb && text.isNotEmpty()) UseOnStoryPage(text, storySlug, model)
            }
        }
    }
}

/** The writer's own notes, then the button for one more. */
private fun LazyListScope.ownNotes(notes: MarketingNotes, onOpen: (String) -> Unit) {
    notes.ownDetails.forEach { detail ->
        item(key = detail.id) { NoteOnPage(detail.name, detail.text, empty = null, onEdit = { onOpen(detail.id) }) }
    }
    item(key = "add") {
        PageSection(top = GhemotocSpace.section) {
            ButtonGroup { QuietButton(stringResource(Res.string.atlas__marketing__details__add), onClick = { onOpen(NEW_DETAIL) }) }
        }
    }
}

/** A note with its text. @param empty what stands there while nothing is written. */
@Composable
private fun NoteOnPage(title: String, text: String, empty: String?, onEdit: () -> Unit, more: @Composable () -> Unit = {}) {
    val edit = stringResource(Res.string.atlas__bible__entry__edit)
    PageSection(top = GhemotocSpace.section) {
        Column {
            HeadingWithLink(title, edit, "$edit: $title", onEdit)
            if (text.isNotEmpty()) Text(text, style = GhemotocText.body, color = GhemotocTokens.colors.body)
            if (text.isEmpty() && empty != null) HintLine(empty)
            more()
        }
    }
}

/** Copies the blurb to the story page, and says so when it is there. */
@Composable
private fun UseOnStoryPage(blurb: String, storySlug: String, model: AtlasPageModel<MarketingNotes>) {
    val ownStories = LocalGhemotocBackend.current.ownStories
    val saving by model.saving.collectAsStateWithLifecycle()
    var usedBlurb by rememberSaveable { mutableStateOf<String?>(null) }
    val isUsed = usedBlurb == blurb
    if (!isUsed) {
        val use = { model.save({ ownStories.setBlurb(storySlug, blurb) }) { usedBlurb = blurb } }
        LinkButton(stringResource(Res.string.atlas__marketing__useOnStoryPage__button), use, isResting = saving.isBusy)
    }
    HintLine(
        stringResource(if (isUsed) Res.string.atlas__marketing__useOnStoryPage__done else Res.string.atlas__marketing__useOnStoryPage__hint),
        Modifier.padding(top = GhemotocSpace.tiny).semantics { liveRegion = LiveRegionMode.Polite },
    )
}
