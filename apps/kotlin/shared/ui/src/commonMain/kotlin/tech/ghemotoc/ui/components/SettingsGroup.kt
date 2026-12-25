/*
 * A heading with its rows, the part every settings page is made of (S1-E16-18e; "G" on the boards
 * of 23 Dec 2026).
 * Who calls it: every page of Settings, Help and Legal, and Edit shelf.
 * What it calls next: the rows it is given: SettingRow, PickRow, SwitchRow and ChoiceRows.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Collects the rows of one group, so that the group knows which one is the last. */
class SettingsRows internal constructor() {
    internal val rows = mutableListOf<@Composable () -> Unit>()

    /** Adds one row, or one set of ChoiceRows. */
    fun row(content: @Composable () -> Unit) {
        rows += content
    }
}

/**
 * The group.
 *
 * @param title its heading, or null for a page that is one list.
 * @param hint a small line under the rows, in line with them.
 * @param rows adds each row with row { }.
 */
@Composable
fun SettingsGroup(title: String? = null, hint: String? = null, modifier: Modifier = Modifier, rows: SettingsRows.() -> Unit) {
    val added = SettingsRows().apply(rows).rows
    Column(modifier.fillMaxWidth()) {
        if (title != null) SectionTitle(title, Modifier.padding(bottom = GhemotocSpace.tiny))
        added.forEachIndexed { place, row -> RowInGroup(isLast = place == added.lastIndex, row) }
        if (hint != null) HintLine(hint, Modifier.padding(top = GhemotocSpace.small))
    }
}

/** One row of a group; the last has no line under it (Sasha's rules, 23 Dec 2026). */
@Composable
internal fun RowInGroup(isLast: Boolean, row: @Composable () -> Unit) {
    // Said both ways: a set of choices may itself be the last row of its group.
    CompositionLocalProvider(LocalHasLineUnder provides !isLast, content = row)
}
