/*
 * The filters and the order above a list of stories (APPS-HUB-5; boards A05, A06, A08 and X09).
 * Who calls it: Search's results and a full list.
 * What it calls next: whatever the screen passes as onChange, with the new request.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.layout.Box
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.CompletionStatus
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.Mood
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.MenuChip
import tech.ghemotoc.ui.components.MenuIcon
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__seeAll__sortBy
import tech.ghemotoc.ui.resources.search__filters__anyMood
import tech.ghemotoc.ui.resources.search__filters__mood
import tech.ghemotoc.ui.resources.writing__categories__poetry
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The category a search can be narrowed to with one tap (board A08). */
private const val POETRY = "poetry"

/** Everyone, Young Adult and Adult (S1-E3-15). A list never holds a story above the reader's age. */
private val offeredRatings = listOf(StoryRating.ALL_AGES, StoryRating.V16_PLUS, StoryRating.V18_PLUS)

/**
 * The order, the mood and the filters, all chips on one flowing line.
 *
 * @param moods the moods to offer; only Search passes them (S1-E5-16).
 */
@Composable
internal fun StoryListControls(
    request: StoryListRequest,
    onChange: (StoryListRequest) -> Unit,
    moods: List<Mood> = emptyList(),
) {
    ChipRow {
        SortMenu(request, onChange)
        if (moods.isNotEmpty()) MoodMenu(request, moods, onChange)
        // One writer's stories are few: the order is enough (board C05).
        if (request.kind != StoryListKind.Writer) StoryFilters(request, onChange)
    }
}

/** One chip a filter; a second tap takes it off. */
@Composable
private fun StoryFilters(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    // Step 1: finished or still going. The Completed list holds only finished ones.
    if (request.kind != StoryListKind.Completed) {
        listOf(CompletionStatus.COMPLETED, CompletionStatus.ONGOING).forEach { choice ->
            val isOn = request.completion == choice
            Chip(stringResource(completionName(choice)), isOn) {
                onChange(request.copy(completion = choice.takeUnless { isOn }))
            }
        }
    }
    // Step 2: one rating at a time.
    offeredRatings.forEach { choice ->
        val isOn = request.rating == choice
        Chip(stringResource(ratingName(choice)), isOn) {
            onChange(request.copy(rating = choice.takeUnless { isOn }))
        }
    }
    // Step 3: a search can keep to poems.
    if (request.kind == StoryListKind.Search) {
        val isOn = request.category == POETRY
        Chip(stringResource(Res.string.writing__categories__poetry), isOn) {
            onChange(request.copy(category = POETRY.takeUnless { isOn }))
        }
    }
}

/** The mood picked, or "Any mood"; it opens the list. Twelve chips would hide the results. */
@Composable
private fun MoodMenu(request: StoryListRequest, moods: List<Mood>, onChange: (StoryListRequest) -> Unit) {
    val language = interfaceLanguage()
    val anyMood = Choice<String?>(null, stringResource(Res.string.search__filters__anyMood))
    val choices = listOf(anyMood) + moods.map { Choice<String?>(it.slug, it.nameIn(language)) }
    ChoiceMenu(stringResource(Res.string.search__filters__mood), choices, request.mood, isOn = request.mood != null) { onChange(request.copy(mood = it)) }
}

/** The order in use; it opens the others. */
@Composable
internal fun SortMenu(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    val choices = sortsFor(request.kind).map { Choice(it, stringResource(sortName(it))) }
    ChoiceMenu(stringResource(Res.string.discovery__seeAll__sortBy), choices, request.sort) { onChange(request.copy(sort = it)) }
}

/** One line of a drop-down. @property name what the reader sees. */
private class Choice<Value>(val value: Value, val name: String)

/**
 * A chip with the choice in use, which opens the others.
 *
 * @param label what is chosen; only screen readers need it, as the choices say it themselves.
 * @param picked the choice in use.
 * @param isOn true when the choice makes the list shorter.
 */
@Composable
private fun <Value> ChoiceMenu(label: String, choices: List<Choice<Value>>, picked: Value, isOn: Boolean = false, onPick: (Value) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val current = choices.first { it.value == picked }.name
    Box {
        MenuChip(current, spokenName = "$label: $current", isOn) { isOpen = true }
        DropdownMenu(isOpen, onDismissRequest = { isOpen = false }, containerColor = GhemotocTokens.colors.paper) {
            choices.forEach { choice ->
                MenuLine(choice.name, isCurrent = choice.value == picked) {
                    isOpen = false
                    onPick(choice.value)
                }
            }
        }
    }
}

/** One choice in the menu, ticked when it is the one in use. */
@Composable
private fun MenuLine(name: String, isCurrent: Boolean, onPick: () -> Unit) {
    DropdownMenuItem(
        text = { Text(name, style = GhemotocText.body) },
        onClick = onPick,
        modifier = Modifier.semantics { selected = isCurrent },
        trailingIcon = { if (isCurrent) MenuIcon(GhemotocIcons.Check) },
    )
}
