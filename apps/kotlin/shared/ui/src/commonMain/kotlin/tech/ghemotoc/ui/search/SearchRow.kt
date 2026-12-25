/*
 * A search field with its Search button (S1-E5-28; Robert, 25 Dec 2026: people should "wait until
 * they pressed search"). Nothing is searched while someone types, so the button says what to press.
 * Who calls it: SearchBar, and the search of the Help center.
 * What it calls next: whatever the screen passes; the keyboard's Search key does the same.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.search__form__submit
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The field, and "Search" after it once something is typed. An empty field keeps the whole width,
 * so its example can be read. At large text the button stands under the field.
 *
 * @param typed what is in the field.
 * @param onSearch searches for it.
 * @param field the field itself.
 */
@Composable
internal fun SearchRow(typed: String, onSearch: () -> Unit, field: @Composable () -> Unit) {
    val button = @Composable { modifier: Modifier ->
        if (typed.isNotBlank()) QuietButton(stringResource(Res.string.search__form__submit), onSearch, modifier)
    }
    if (hasLargeText()) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            field()
            button(Modifier.fillMaxWidth())
        }
        return
    }
    Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.weight(1f)) { field() }
        button(Modifier)
    }
}
