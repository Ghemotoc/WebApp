/*
 * Edit shelf: its name, who sees it, its stories, and deleting it (APPS-LIB-1; boards X20, X20b).
 * Who calls it: RouteScreen, for the route EditShelf.
 * What it calls next: EditShelfViewModel.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ChoiceRow
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__deleteShelf
import tech.ghemotoc.ui.resources.appLibrary__done
import tech.ghemotoc.ui.resources.appLibrary__editShelf
import tech.ghemotoc.ui.resources.appLibrary__removeStory
import tech.ghemotoc.ui.resources.appLibrary__stories
import tech.ghemotoc.ui.resources.library__lists__page__audienceHint
import tech.ghemotoc.ui.resources.library__lists__page__audienceLabel
import tech.ghemotoc.ui.resources.library__lists__page__emptyTitle
import tech.ghemotoc.ui.resources.library__lists__seenBy__onlyYou
import tech.ghemotoc.ui.resources.library__lists__seenBy__public
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The page.
 *
 * @param shelfId which shelf.
 * @param modifier size and padding from the frame.
 */
@Composable
fun EditShelfScreen(shelfId: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "edit-shelf-$shelfId") { EditShelfViewModel(backend, shelfId) }.model
    val content by model.loader.state.collectAsStateWithLifecycle()
    val form by model.state.collectAsStateWithLifecycle()
    LaunchedEffect(form.isClosed) { if (form.isClosed) navigator.back() }
    val title = stringResource(Res.string.appLibrary__editShelf)
    val done = stringResource(Res.string.appLibrary__done)
    PushedPage(
        modifier,
        title,
        buttons = { if (content is ScreenState.Ready) LinkButton(done, model::finish) },
    ) {
        LibraryPage(content, title, model.loader::tryAgain, { EditSkeleton() }) { EditPage(it, form, model) }
    }
}

/** The form, with one row for each story. */
@Composable
private fun EditPage(content: EditShelfContent, form: EditShelfState, model: EditShelfModel) {
    val shelf = content.shelf
    var isAsking by remember { mutableStateOf(false) }
    LazyColumn(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.none)) {
        item(key = "name") { NameOfShelf(shelf, form, model) }
        // Bookshelves are private under 18, so there is nothing to choose (SHELF-18).
        if (content.mayBePublic) item(key = "audience") { WhoSeesIt(shelf.isPublic, model::setPublic) }
        item(key = "stories") {
            SectionHeading(stringResource(Res.string.appLibrary__stories), Modifier.padding(top = GhemotocSpace.section))
            if (shelf.entries.isEmpty()) PageText(stringResource(Res.string.library__lists__page__emptyTitle))
        }
        items(shelf.entries, key = { it.slug }) { entry -> EntryRow(entry, onRemove = { model.remove(entry) }) }
        item(key = "delete") {
            Column(Modifier.padding(vertical = GhemotocSpace.section)) {
                RowsBox {
                    BoxRow(
                        GhemotocIcons.Bin,
                        stringResource(Res.string.appLibrary__deleteShelf),
                        onClick = { isAsking = true },
                        color = GhemotocTokens.colors.destructive,
                    )
                }
            }
        }
    }
    if (isAsking) {
        DeleteShelfQuestion(
            shelf.name,
            onDelete = {
                isAsking = false
                model.delete()
            },
            onKeep = { isAsking = false },
        )
    }
}

/** The name; Done in the bar and on the keyboard saves it. */
@Composable
private fun NameOfShelf(shelf: ShelfAnswer, form: EditShelfState, model: EditShelfModel) {
    val nameFocus = remember { FocusRequester() }
    LaunchedEffect(form.refusal) { if (form.refusal?.isAboutName == true) nameFocus.requestFocus() }
    Box(Modifier.padding(top = GhemotocSpace.large)) {
        ShelfNameField(
            name = form.name ?: shelf.name,
            onChange = model::typeName,
            refusal = form.refusal,
            onDone = model::finish,
            fieldModifier = Modifier.focusRequester(nameFocus),
        )
    }
}

/** Only you, or anyone with the link. */
@Composable
private fun WhoSeesIt(isPublic: Boolean, onPick: (Boolean) -> Unit) {
    Column(Modifier.padding(top = GhemotocSpace.section).selectableGroup()) {
        SectionHeading(stringResource(Res.string.library__lists__page__audienceLabel))
        ChoiceRow(stringResource(Res.string.library__lists__seenBy__onlyYou), isPicked = !isPublic) { onPick(false) }
        ChoiceRow(stringResource(Res.string.library__lists__seenBy__public), isPicked = isPublic) { onPick(true) }
        HintLine(stringResource(Res.string.library__lists__page__audienceHint))
    }
}

/** A story's title and the minus that takes it off. */
@Composable
private fun EntryRow(entry: ShelfEntryAnswer, onRemove: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column {
        Row(
            Modifier.fillMaxWidth().heightIn(min = GhemotocSize.rowShort),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            IconButton(onRemove) {
                val label = stringResource(Res.string.appLibrary__removeStory, entry.title)
                Icon(GhemotocIcons.Minus, contentDescription = label, tint = colors.destructive)
            }
            Text(
                entry.title,
                Modifier.weight(1f).padding(vertical = GhemotocSpace.small),
                style = GhemotocText.titleRow,
                color = colors.heading,
            )
        }
        HorizontalDivider(color = colors.border)
    }
}

/** Grey blocks in the shape of the title, the field and three stories. */
@Composable
private fun ColumnScope.EditSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth(0.5f).height(GhemotocSize.placeholderPageTitle))
    Spacer(Modifier.height(GhemotocSpace.section))
    SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.field))
    repeat(3) {
        Spacer(Modifier.height(GhemotocSpace.large))
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderRow))
    }
}
