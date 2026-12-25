/*
 * The chips on the pages of the four genres people cook and make things from (S1-E16-26; board
 * K06b; the website's src/features/discovery/lib/cookbookChips.ts).
 * Who calls it: StoryListScreen.
 * What it calls next: whatever the screen passes as onChange, with the new request.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__cookbooks__chipsLabel
import tech.ghemotoc.ui.resources.discovery__cookbooks__chips__how_to
import tech.ghemotoc.ui.resources.discovery__cookbooks__chips__quick
import tech.ghemotoc.ui.resources.discovery__cookbooks__chips__recipes
import tech.ghemotoc.ui.resources.discovery__cookbooks__chips__vegetarian
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The genres with the chips, in the order Browse lists them; "food_writing" is Food and drink. */
val COOKBOOK_GENRES = listOf("cookery", "crafts_and_making", "home_and_garden", "food_writing")

/** What a book must hold, in the board's order. @property key the database's word for it. */
enum class CookbookChip(val key: String, internal val title: StringResource) {
    Recipes("recipes", Res.string.discovery__cookbooks__chips__recipes),
    HowTo("how_to", Res.string.discovery__cookbooks__chips__how_to),
    Vegetarian("vegetarian", Res.string.discovery__cookbooks__chips__vegetarian),
    Quick("quick", Res.string.discovery__cookbooks__chips__quick),
}

/** True for the list of one of the four genres. */
val StoryListRequest.hasCookbookChips: Boolean get() = kind == StoryListKind.Genre && key in COOKBOOK_GENRES

/** The list with [chip] turned on, or off when it was on. */
fun StoryListRequest.toggled(chip: CookbookChip): StoryListRequest =
    copy(cookbookChips = if (chip in cookbookChips) cookbookChips - chip else cookbookChips + chip)

/** The chips on one line that scrolls sideways; with large text under each other, so that none hides. */
@Composable
internal fun CookbookChipLine(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    val label = stringResource(Res.string.discovery__cookbooks__chipsLabel)
    val line = Modifier
        .fillMaxWidth()
        .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
        .semantics { contentDescription = label }
    val edges = Modifier.padding(horizontal = GhemotocSpace.pageMargin)
    val chips = @Composable {
        CookbookChip.entries.forEach { chip ->
            // As wide as its words: on a line without an end, a chip would shrink to one letter.
            Box(Modifier.width(IntrinsicSize.Max)) {
                Chip(stringResource(chip.title).keptTogether(), chip in request.cookbookChips) { onChange(request.toggled(chip)) }
            }
        }
    }
    if (hasLargeText()) {
        ChipRow(line.then(edges), chips = chips)
    } else {
        Row(line.horizontalScroll(rememberScrollState()).then(edges), Arrangement.spacedBy(GhemotocSpace.small)) { chips() }
    }
}
