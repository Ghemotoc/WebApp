/*
 * The search field on the lilac bar (APPS-HUB-5; boards A07 and A08).
 * Who calls it: SearchScreen.
 * What it calls next: LocalAppNavigator for Back; whatever the screen passes for the rest.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.plainBarColour
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__placeholder
import tech.ghemotoc.ui.resources.appStory__back
import tech.ghemotoc.ui.resources.search__form__clearLabel
import tech.ghemotoc.ui.resources.search__page__heading
import tech.ghemotoc.ui.resources.search__page__tooShort
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What the field can do. */
class SearchFieldActions(val type: (String) -> Unit, val search: () -> Unit, val clear: () -> Unit)

/**
 * The bar with the field.
 *
 * @param typed what is in the field.
 * @param isTooShort the reader searched for a single letter; the line under the field says so.
 * @param modifier for the field itself, so the screen can put the focus there.
 */
@Composable
internal fun SearchBar(typed: String, isTooShort: Boolean, actions: SearchFieldActions, modifier: Modifier = Modifier) {
    Box(
        Modifier
            .fillMaxWidth()
            .background(plainBarColour())
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.medium),
    ) {
        val fieldName = stringResource(Res.string.search__page__heading)
        OutlinedTextField(
            value = typed,
            onValueChange = { actions.type(it.take(LONGEST_TERM)) },
            modifier = modifier.fillMaxWidth().semantics { contentDescription = fieldName },
            textStyle = GhemotocText.body,
            placeholder = { Text(stringResource(Res.string.appSearch__placeholder), style = GhemotocText.body) },
            leadingIcon = { LeadingButton() },
            trailingIcon = if (typed.isEmpty()) null else ({ ClearButton(actions.clear) }),
            supportingText = if (isTooShort) ({ Text(stringResource(Res.string.search__page__tooShort)) }) else null,
            isError = isTooShort,
            singleLine = true,
            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
            keyboardActions = KeyboardActions(onSearch = { actions.search() }),
            shape = RoundedCornerShape(GhemotocRadii.field),
            colors = OutlinedTextFieldDefaults.colors(
                focusedContainerColor = GhemotocTokens.colors.paper,
                unfocusedContainerColor = GhemotocTokens.colors.paper,
                errorContainerColor = GhemotocTokens.colors.paper,
                unfocusedBorderColor = GhemotocTokens.colors.controlBorder,
            ),
        )
    }
}

/** Back on Android; on iPhone, where Search is a tab of its own, only the search icon. */
@Composable
private fun LeadingButton() {
    if (!LocalDrawsBackButton.current) {
        Icon(GhemotocIcons.Search, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.meta)
        return
    }
    val navigator = LocalAppNavigator.current
    IconButton(onClick = navigator::back) {
        val back = stringResource(Res.string.appStory__back)
        Icon(GhemotocIcons.ArrowLeft, back, Modifier.size(GhemotocSize.iconLarge), tint = GhemotocTokens.colors.heading)
    }
}

/** Empties the field and goes back to the first page. */
@Composable
private fun ClearButton(onClear: () -> Unit) {
    IconButton(onClick = onClear) { CrossIcon(stringResource(Res.string.search__form__clearLabel)) }
}

/** A cross: the plus of the icon set, turned. */
@Composable
internal fun CrossIcon(spokenName: String) {
    Icon(GhemotocIcons.Plus, spokenName, Modifier.size(GhemotocSize.iconLarge).rotate(45f), tint = GhemotocTokens.colors.heading)
}
