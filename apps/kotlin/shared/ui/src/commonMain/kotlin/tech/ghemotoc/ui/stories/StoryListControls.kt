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
import androidx.compose.material3.MaterialTheme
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
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.CompletionStatus
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.ui.components.MenuIcon
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__seeAll__sortBy
import tech.ghemotoc.ui.resources.writing__categories__poetry
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The category a search can be narrowed to with one tap (board A08). */
private const val POETRY = "poetry"

/** Everyone, Young Adult and Adult (S1-E3-15). A list never holds a story above the reader's age. */
private val offeredRatings = listOf(StoryRating.ALL_AGES, StoryRating.V16_PLUS, StoryRating.V18_PLUS)

/** The filters and, under them, the order. */
@Composable
internal fun StoryListControls(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        // One writer's stories are few: the order is enough (board C05).
        if (request.kind != StoryListKind.Writer) StoryFilters(request, onChange)
        SortMenu(request, onChange)
    }
}

/** One chip a filter; a second tap takes it off. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun StoryFilters(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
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
        label = { Text(words, style = MaterialTheme.typography.labelMedium) },
        leadingIcon = if (isOn) ({ Icon(GhemotocIcons.Check, null, Modifier.size(16.dp)) }) else null,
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

/** "Sort by", then the order in use; it opens the others. As wide as its words (DoD, drop-downs). */
@Composable
internal fun SortMenu(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val label = stringResource(Res.string.discovery__seeAll__sortBy)
    val current = stringResource(sortName(request.sort))
    Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
        // Screen readers get the label with the button, so the word alone isn't read twice.
        Text(
            label,
            Modifier.clearAndSetSemantics { },
            style = MaterialTheme.typography.bodySmall,
            color = GhemotocTokens.colors.meta,
        )
        Box {
            SortButton(current, spokenName = "$label: $current", onOpen = { isOpen = true })
            DropdownMenu(isOpen, onDismissRequest = { isOpen = false }, containerColor = GhemotocTokens.colors.paper) {
                sortsFor(request.kind).forEach { choice ->
                    SortLine(choice, isCurrent = choice == request.sort) {
                        isOpen = false
                        onChange(request.copy(sort = choice))
                    }
                }
            }
        }
    }
}

/** The closed drop-down. */
@Composable
private fun SortButton(current: String, spokenName: String, onOpen: () -> Unit) {
    val colors = GhemotocTokens.colors
    OutlinedButton(
        onClick = onOpen,
        modifier = Modifier.heightIn(min = 48.dp).semantics { contentDescription = spokenName },
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = BorderStroke(1.dp, colors.controlBorder),
        colors = ButtonDefaults.outlinedButtonColors(contentColor = colors.heading),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
        content = {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(current, Modifier.weight(1f, fill = false), style = MaterialTheme.typography.bodyMedium)
                DownChevron()
            }
        },
    )
}

/** The 14 dp arrow head every drop-down has; decoration. */
@Composable
private fun DownChevron() {
    val ink = GhemotocTokens.colors.heading
    Canvas(Modifier.size(14.dp)) {
        val line = 1.75.dp.toPx()
        val tip = Offset(size.width / 2, size.height * 0.68f)
        drawLine(ink, Offset(size.width * 0.1f, size.height * 0.32f), tip, line, StrokeCap.Round)
        drawLine(ink, Offset(size.width * 0.9f, size.height * 0.32f), tip, line, StrokeCap.Round)
    }
}

/** One order in the menu, ticked when it is the one in use. */
@Composable
private fun SortLine(sort: StorySort, isCurrent: Boolean, onPick: () -> Unit) {
    DropdownMenuItem(
        text = { Text(stringResource(sortName(sort)), style = MaterialTheme.typography.bodyMedium) },
        onClick = onPick,
        modifier = Modifier.semantics { selected = isCurrent },
        trailingIcon = { if (isCurrent) MenuIcon(GhemotocIcons.Check) },
    )
}
