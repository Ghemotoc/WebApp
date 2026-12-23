/*
 * The filters and the order above a list of stories (APPS-HUB-5; boards A05, A06, A08 and X09).
 * Who calls it: Search's results and a full list.
 * What it calls next: whatever the screen passes as onChange, with the new request.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.CompletionStatus
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.Mood
import tech.ghemotoc.ui.components.MenuIcon
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__seeAll__sortBy
import tech.ghemotoc.ui.resources.search__filters__anyMood
import tech.ghemotoc.ui.resources.search__filters__mood
import tech.ghemotoc.ui.resources.writing__categories__poetry
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The category a search can be narrowed to with one tap (board A08). */
private const val POETRY = "poetry"

/** Everyone, Young Adult and Adult (S1-E3-15). A list never holds a story above the reader's age. */
private val offeredRatings = listOf(StoryRating.ALL_AGES, StoryRating.V16_PLUS, StoryRating.V18_PLUS)

/**
 * The filters and, under them, the mood and the order.
 *
 * @param moods the moods to offer; only Search passes them (S1-E5-16).
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun StoryListControls(
    request: StoryListRequest,
    onChange: (StoryListRequest) -> Unit,
    moods: List<Mood> = emptyList(),
) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        // One writer's stories are few: the order is enough (board C05).
        if (request.kind != StoryListKind.Writer) StoryFilters(request, onChange)
        // Side by side where the words leave room, one under the other where they don't.
        FlowRow(
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.section),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        ) {
            if (moods.isNotEmpty()) MoodMenu(request, moods, onChange)
            SortMenu(request, onChange)
        }
    }
}

/** One chip a filter; a second tap takes it off. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun StoryFilters(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    FlowRow(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        // Step 1: finished or still going. The Completed list holds only finished ones.
        if (request.kind != StoryListKind.Completed) {
            listOf(CompletionStatus.COMPLETED, CompletionStatus.ONGOING).forEach { choice ->
                val isOn = request.completion == choice
                FilterButton(stringResource(completionName(choice)), isOn) {
                    onChange(request.copy(completion = choice.takeUnless { isOn }))
                }
            }
        }
        // Step 2: one rating at a time.
        offeredRatings.forEach { choice ->
            val isOn = request.rating == choice
            FilterButton(stringResource(ratingName(choice)), isOn) {
                onChange(request.copy(rating = choice.takeUnless { isOn }))
            }
        }
        // Step 3: a search can keep to poems.
        if (request.kind == StoryListKind.Search) {
            val isOn = request.category == POETRY
            FilterButton(stringResource(Res.string.writing__categories__poetry), isOn) {
                onChange(request.copy(category = POETRY.takeUnless { isOn }))
            }
        }
    }
}

/** One chip; on, it has a tick as well as a colour. Material keeps 48 dp to tap around it. */
@Composable
private fun FilterButton(words: String, isOn: Boolean, onTap: () -> Unit) {
    val colors = GhemotocTokens.colors
    FilterChip(
        selected = isOn,
        onClick = onTap,
        label = { Text(words, style = GhemotocText.chip) },
        leadingIcon = if (isOn) ({ Icon(GhemotocIcons.Check, null, Modifier.size(GhemotocSize.iconSmall)) }) else null,
        shape = RoundedCornerShape(GhemotocRadii.field),
        colors = FilterChipDefaults.filterChipColors(
            labelColor = colors.heading,
            selectedContainerColor = colors.chipOn,
            selectedLabelColor = colors.chipOnText,
            selectedLeadingIconColor = colors.chipOnText,
        ),
        border = FilterChipDefaults.filterChipBorder(enabled = true, selected = isOn, borderColor = colors.controlBorder),
    )
}

/** "Mood", then the one picked or "Any mood"; it opens the list. Twelve chips would hide the results. */
@Composable
private fun MoodMenu(request: StoryListRequest, moods: List<Mood>, onChange: (StoryListRequest) -> Unit) {
    val language = interfaceLanguage()
    val anyMood = Choice<String?>(null, stringResource(Res.string.search__filters__anyMood))
    val choices = listOf(anyMood) + moods.map { Choice<String?>(it.slug, it.nameIn(language)) }
    ChoiceMenu(stringResource(Res.string.search__filters__mood), choices, request.mood) { onChange(request.copy(mood = it)) }
}

/** "Sort by", then the order in use; it opens the others. */
@Composable
internal fun SortMenu(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    val choices = sortsFor(request.kind).map { Choice(it, stringResource(sortName(it))) }
    ChoiceMenu(stringResource(Res.string.discovery__seeAll__sortBy), choices, request.sort) { onChange(request.copy(sort = it)) }
}

/** One line of a drop-down. @property name what the reader sees. */
private class Choice<Value>(val value: Value, val name: String)

/** A label and its drop-down, as wide as its words (DoD, drop-downs). @param picked the choice in use. */
@Composable
private fun <Value> ChoiceMenu(label: String, choices: List<Choice<Value>>, picked: Value, onPick: (Value) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val current = choices.first { it.value == picked }.name
    Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium), verticalAlignment = Alignment.CenterVertically) {
        // Screen readers get the label with the button, so the word alone isn't read twice.
        Text(
            label,
            Modifier.clearAndSetSemantics { },
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
        )
        Box {
            MenuButton(current, spokenName = "$label: $current", onOpen = { isOpen = true })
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
}

/** The closed drop-down. */
@Composable
private fun MenuButton(current: String, spokenName: String, onOpen: () -> Unit) {
    val colors = GhemotocTokens.colors
    OutlinedButton(
        onClick = onOpen,
        modifier = Modifier.heightIn(min = GhemotocSize.button).semantics { contentDescription = spokenName },
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = BorderStroke(GhemotocFixed.line, colors.controlBorder),
        colors = ButtonDefaults.outlinedButtonColors(contentColor = colors.heading),
        contentPadding = PaddingValues(horizontal = GhemotocSpace.buttonSides, vertical = GhemotocSpace.buttonEnds),
        content = {
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.CenterVertically) {
                Text(current, Modifier.weight(1f, fill = false), style = GhemotocText.body)
                DownChevron()
            }
        },
    )
}

/** The 14 dp arrow head every drop-down has; decoration. */
@Composable
private fun DownChevron() {
    val ink = GhemotocTokens.colors.heading
    Canvas(Modifier.size(GhemotocSize.iconArrow)) {
        val line = GhemotocFixed.lineIcon.toPx()
        val tip = Offset(size.width / 2, size.height * 0.68f)
        drawLine(ink, Offset(size.width * 0.1f, size.height * 0.32f), tip, line, StrokeCap.Round)
        drawLine(ink, Offset(size.width * 0.9f, size.height * 0.32f), tip, line, StrokeCap.Round)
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
