/*
 * The rating of one poem, higher than its book's or the same (S1-E16-35; board D18b of 28 Dec 2026).
 * Who calls it: ChapterMenu, in a book of poems.
 * What it calls next: OwnStoryRepository, for the book's rating and for the answer.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.ChapterRatingAnswer
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MyChapter
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.ratingsFor
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.ownstory.asGiven
import tech.ghemotoc.ui.ownstory.word
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appOwnStory__chapterRating
import tech.ghemotoc.ui.resources.editor__poem__ratingFailed
import tech.ghemotoc.ui.resources.editor__poem__ratingNote
import tech.ghemotoc.ui.resources.editor__poem__ratingSame
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The rating of the book, and how old its writer is. */
private class BookRating(val rating: StoryRating, val age: AgeBand)

/** What a poem can be rated in a book rated [book]: the same (null), or anything higher the writer may give. */
fun poemRatings(book: StoryRating, age: AgeBand): List<StoryRating?> =
    listOf(null) + ratingsFor(age).filter { it.ordinal > book.asGiven.ordinal }

/** The window. A tap on a rating saves it and closes. */
@Composable
internal fun ChapterRatingWindow(chapter: MyChapter, story: MyStory, onClose: () -> Unit) {
    val stories = LocalGhemotocBackend.current.ownStories
    val scope = rememberCoroutineScope()
    var isSaving by remember { mutableStateOf(false) }
    var hasFailed by remember { mutableStateOf(false) }
    var book by remember { mutableStateOf<BookRating?>(null) }
    var problem by remember { mutableStateOf<DataProblem?>(null) }
    var tries by remember { mutableStateOf(0) }
    LaunchedEffect(tries) {
        val age = stories.ageBand()
        when (val details = stories.details(story.slug)) {
            // A story without a rating yet counts as one for everyone.
            is DataResult.Success -> book = BookRating(details.value.labels.rating ?: StoryRating.ALL_AGES, age)
            is DataResult.Failure -> problem = details.problem
        }
    }
    val failed = stringResource(Res.string.editor__poem__ratingFailed).takeIf { hasFailed }
    val save = { rating: StoryRating? ->
        if (!isSaving) {
            isSaving = true
            hasFailed = false
            scope.launch {
                val saved = stories.setChapterRating(chapter.code, rating)
                isSaving = false
                hasFailed = (saved as? DataResult.Success)?.value != ChapterRatingAnswer.Saved
                if (!hasFailed) onClose()
            }
        }
    }
    WindowPage(stringResource(Res.string.appOwnStory__chapterRating, placeNameOf(chapter, story)), onClose, problem = failed) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            HintLine(stringResource(Res.string.editor__poem__ratingNote))
            problem?.let { CouldNotLoad(it, tries, onTryAgain = { problem = null; tries++ }) }
            book?.let { RatingChoices(it, chapter.ownRating, save) }
        }
    }
}

/** "Same as the book", then the higher ones. */
@Composable
private fun RatingChoices(book: BookRating, own: StoryRating?, onPick: (StoryRating?) -> Unit) {
    val same = stringResource(Res.string.editor__poem__ratingSame, stringResource(book.rating.word))
    val ratings = poemRatings(book.rating, book.age)
    // The place in the list stands for the rating, because "the same" is a choice too.
    ChoiceRows(
        ratings.indices.toList(),
        ratings.indexOf(own?.asGiven),
        nameOf = { place -> ratings[place]?.let { stringResource(it.word) } ?: same },
    ) { onPick(ratings[it]) }
}
