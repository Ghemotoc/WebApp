/*
 * The search field in the quiet bar, with its Search button (APPS-HUB-5; S1-E5-28; boards A07 and
 * A08).
 * On an iPhone's Search tab the field is Apple's own, so there only its problem line is drawn (S1-E16-65).
 * Who calls it: SearchScreen, and the searches of the forums and spaces.
 * What it calls next: LocalAppNavigator for Back; whatever the screen passes for the rest.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.input.ImeAction
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.plainBar
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.navigation.LocalIsMenuPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__back
import tech.ghemotoc.ui.resources.search__form__clearLabel
import tech.ghemotoc.ui.resources.search__form__submit
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the field is called.
 *
 * @property name for screen readers.
 * @property placeholder the example in the empty field.
 * @property tooShort what to say about a search for a single letter.
 */
class SearchFieldWords(val name: String, val placeholder: String, val tooShort: String) {
    /** The name and the example, said once where they are the same words. */
    internal fun nameWithExample(): String = listOf(name, placeholder).distinct().joinToString()
}

/** What the field can do. */
class SearchFieldActions(val type: (String) -> Unit, val search: () -> Unit, val clear: () -> Unit)

/**
 * The top of the Search page: the bar with our field, or on an iPhone only what is wrong, because Apple's
 * field stands at the foot. The parameters are those of [SearchBar].
 */
@Composable
fun SearchHead(words: SearchFieldWords, typed: String, isTooShort: Boolean, actions: SearchFieldActions, modifier: Modifier = Modifier) {
    val appleSearch = LocalAppleSearch.current ?: return SearchBar(words, typed, isTooShort, actions, modifier)
    SideEffect { appleSearch.connect(words.placeholder, actions) }
    if (isTooShort) PageSection { ProblemLine(words.tooShort) }
}

/**
 * The bar with the field.
 *
 * @param words what the field is called.
 * @param typed what is in the field.
 * @param isTooShort the reader searched for a single letter; the line under the field says so.
 * @param modifier for the field itself, so the screen can put the focus there.
 */
@Composable
internal fun SearchBar(
    words: SearchFieldWords,
    typed: String,
    isTooShort: Boolean,
    actions: SearchFieldActions,
    modifier: Modifier = Modifier,
) {
    Box(
        Modifier
            .fillMaxWidth()
            .plainBar()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.medium),
        contentAlignment = Alignment.TopCenter,
    ) {
        val isLarge = hasLargeText()
        val tooShort = words.tooShort.takeIf { isTooShort }
        Column(Modifier.widthIn(max = GhemotocSize.columnMax), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
            SearchRow(typed, actions.search) {
                FieldBox(
                    typed,
                    onValueChange = { actions.type(it.take(LONGEST_TERM)) },
                    if (isLarge) words.nameWithExample() else words.name,
                    modifier,
                    FieldTyping(KeyboardOptions(imeAction = ImeAction.Search), onKeyboardDone = actions.search),
                    problem = tooShort,
                    // Large text has room for one word, so the example goes into the spoken name (Sasha, 1 January 2027).
                    placeholder = if (isLarge) stringResource(Res.string.search__form__submit) else words.placeholder,
                    leading = { LeadingButton() },
                    trailing = if (typed.isEmpty()) null else ({ ClearButton(actions.clear) }),
                )
            }
            if (tooShort != null) ProblemLine(tooShort)
        }
    }
}

/** Back on Android; the search icon alone where Search is a page of the menu or an iPhone's tab. */
@Composable
private fun LeadingButton() {
    if (!LocalDrawsBackButton.current || LocalIsMenuPage.current) {
        AppIcon(GhemotocIcons.Search, spokenName = null, tint = GhemotocTokens.colors.meta)
        return
    }
    val navigator = LocalAppNavigator.current
    IconButton(GhemotocIcons.ArrowLeft, stringResource(Res.string.appStory__back), navigator::back)
}

/** Empties the field and goes back to the first page. */
@Composable
private fun ClearButton(onClear: () -> Unit) {
    IconButtonBox(onClear) { CrossIcon(stringResource(Res.string.search__form__clearLabel)) }
}

/** The cross that takes something away. */
@Composable
internal fun CrossIcon(spokenName: String) {
    AppIcon(GhemotocIcons.Close, spokenName, size = GhemotocSize.iconLarge, tint = GhemotocTokens.colors.heading)
}
