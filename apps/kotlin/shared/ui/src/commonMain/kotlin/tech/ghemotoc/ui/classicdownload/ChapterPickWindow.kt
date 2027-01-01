/*
 * Picks the one chapter to download, in a book that can have a thousand of them (S1-E16-32;
 * board B29e).
 * Who calls it: ClassicDownloadWindow, in the place of its choices.
 * What it calls next: FullWindowPage; the search waits for Search or its button, as every search
 * in the apps (Robert, 25 Dec 2026).
 */
package tech.ghemotoc.ui.classicdownload

import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.ImeAction
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.ui.components.ChoiceRow
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.FullWindowPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.RowInGroup
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__chapterSearch
import tech.ghemotoc.ui.resources.appDownload__noMatch
import tech.ghemotoc.ui.search.SearchRow
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.chapterKindName
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.story.isPoetry
import tech.ghemotoc.ui.story.publishedChapters

/**
 * The list, opened at the chapter that is picked.
 *
 * @param onClose goes back to the choices and changes nothing.
 */
@Composable
internal fun ChapterPickWindow(story: StoryPageAnswer, picked: String, onClose: () -> Unit, onPick: (chapterCode: String) -> Unit) {
    val chapters = remember(story) { story.publishedChapters }
    var searched by rememberSaveable { mutableStateOf("") }
    val kindNames = namesOfKinds(chapters)
    val found = remember(chapters, searched, kindNames) { chaptersMatching(chapters, searched, kindNames) }
    // One row before the picked one, so the reader sees that there is more above it.
    val list = rememberLazyListState((chapters.indexOfFirst { it.code == picked } - 1).coerceAtLeast(0))
    LaunchedEffect(searched) { if (searched.isNotEmpty()) list.scrollToItem(0) }
    FullWindowPage(
        chapterWord(story.isPoetry),
        onClose = onClose,
        onBack = onClose,
        // A thousand rows are drawn as they come into sight.
        scroll = null,
        head = { ChapterSearch(onSearch = { searched = it }) },
    ) {
        if (found.isEmpty()) {
            HintLine(stringResource(Res.string.appDownload__noMatch, searched.trim()))
        } else {
            ChapterChoices(found, story.isPoetry, picked, list, onPick)
        }
    }
}

/** The field. An emptied one shows every chapter again. */
@Composable
private fun ChapterSearch(onSearch: (String) -> Unit) {
    var typed by rememberSaveable { mutableStateOf("") }
    val label = stringResource(Res.string.appDownload__chapterSearch)
    val search = { onSearch(typed) }
    SearchRow(typed, search) {
        FieldBox(
            typed,
            onValueChange = {
                typed = it
                if (it.isBlank()) onSearch("")
            },
            spokenName = label,
            typing = FieldTyping(KeyboardOptions(imeAction = ImeAction.Search), onKeyboardDone = search),
            placeholder = label,
        )
    }
}

/** The rows; a tap picks one and closes the list. */
@Composable
private fun ChapterChoices(
    chapters: List<StoryPageChapterAnswer>,
    isPoetry: Boolean,
    picked: String,
    list: LazyListState,
    onPick: (chapterCode: String) -> Unit,
) {
    LazyColumn(Modifier.selectableGroup(), state = list) {
        itemsIndexed(chapters, key = { _, chapter -> chapter.code }) { place, chapter ->
            RowInGroup(isLast = place == chapters.lastIndex) {
                ChoiceRow(chapterTitle(chapter, isPoetry), isPicked = chapter.code == picked) { onPick(chapter.code) }
            }
        }
    }
}

/** "Prologue" and the other names in use, so that a search finds them too. */
@Composable
private fun namesOfKinds(chapters: List<StoryPageChapterAnswer>): Map<String, String> {
    val kinds = remember(chapters) { chapters.mapNotNull { it.kind }.distinct() - NUMBERED_CHAPTER }
    val names = mutableMapOf<String, String>()
    for (kind in kinds) names[kind] = stringResource(chapterKindName(kind))
    return names
}
