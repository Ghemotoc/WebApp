/*
 * Pieces the pages of the Story Atlas share (S1-E16-28).
 * Who calls it: every page in ui/atlas.
 * What it calls next: the shared templates, windows and rows.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__limit
import tech.ghemotoc.ui.resources.atlas__readers__item__keepPrivate
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.WriteSkeleton

/** The longest name of a character, an act and the longest title of an entry (the database's limits). */
internal const val LONGEST_NAME = 120
internal const val LONGEST_TITLE = 200

/**
 * A page under a bar: loading, could not load, or the page.
 *
 * @param title the page's name in the bar, or null while it isn't known yet.
 * @param pageName what a screen reader hears while it loads.
 * @param notice why a change didn't save, for a page that says it over its foot; a window says it itself.
 * @param buttons what stands at the end of the bar, once the page is there.
 * @param foot the bar at the foot, or null.
 */
@Composable
internal fun <T> AtlasFrame(
    model: AtlasPageModel<T>,
    title: String?,
    pageName: String,
    modifier: Modifier,
    notice: String? = null,
    buttons: @Composable RowScope.() -> Unit = {},
    foot: (@Composable () -> Unit)? = null,
    page: @Composable (T) -> Unit,
) {
    val state by model.loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val isReady = state is ScreenState.Ready
    val bar: @Composable () -> Unit = {
        // On iPhone Apple's own bar has Back, so an empty bar here would only take room.
        if (title != null || LocalDrawsBackButton.current) ScreenTopBar(title, buttons = { if (isReady) buttons() })
    }
    Box(modifier) {
        ListPage(Modifier.imePadding(), bar, foot = foot.takeIf { isReady }) {
            ListPageState(state, pageName, model.loader::tryAgain, { WriteSkeleton() }, ready = page)
        }
        Notice(notice, model::failureSeen, Modifier.align(Alignment.BottomCenter))
    }
}

/** The character or entry is gone, for example deleted on another device. */
@Composable
internal fun ItemGone(onTryAgain: () -> Unit) {
    StartPage { CouldNotLoad(DataProblem.NotFound, failedTries = 0, onTryAgain) }
}

/** Why a change didn't save. @param usual the words when there is nothing better to say. */
@Composable
internal fun failureWords(failure: DataResult.Failure?, usual: StringResource): String? = when {
    failure == null -> null
    // The plan's limit, without a price or a way to buy (Robert, 4 Dec 2026: none in the apps).
    failure.hint == FREE_LIMIT -> stringResource(Res.string.appAtlas__limit)
    else -> stringResource(usual)
}

/** The database's word for a plan that holds no more. */
private const val FREE_LIMIT = "free_limit"

/**
 * A heading with a link beside it, such as "Look and voice" and "Edit". At large text the link
 * stands under the heading.
 *
 * @param spoken what a screen reader says for the link when its words alone aren't enough.
 */
@Composable
internal fun HeadingWithLink(title: String, link: String, spoken: String = link, onOpen: () -> Unit) {
    val button = @Composable { LinkButton(link, onOpen, Modifier.semantics { contentDescription = spoken }) }
    if (hasLargeText()) {
        Column {
            SectionTitle(title)
            button()
        }
    } else {
        Row(verticalAlignment = Alignment.CenterVertically) {
            SectionTitle(title, Modifier.weight(1f))
            button()
        }
    }
}

/** The words of a window that asks for one name. @property missing what it says while the field is empty. */
internal class NameWords(val title: String, val label: String, val button: String, val missing: String)

/**
 * A window with one field.
 *
 * @param start what stands in the field at first.
 * @param longest how many letters it takes.
 * @param problem why the last try didn't save.
 * @param more what stands under the field, such as another choice.
 */
@Composable
internal fun NameWindow(
    words: NameWords,
    start: String,
    longest: Int,
    saving: AtlasSaving,
    problem: String?,
    onSave: (String) -> Unit,
    onClose: () -> Unit,
    more: @Composable () -> Unit = {},
) {
    var name by rememberSaveable { mutableStateOf(start) }
    var isMissing by rememberSaveable { mutableStateOf(false) }
    val focus = remember { FocusRequester() }
    val save: () -> Unit = {
        isMissing = name.isBlank()
        if (isMissing) focus.requestFocus() else onSave(name.trim())
    }
    WindowPage(
        words.title,
        onClose,
        buttons = { MainButton(words.button, save, isResting = saving.isBusy) },
        problem = problem,
    ) {
        TextField(
            words.label,
            name,
            onValueChange = {
                name = it.take(longest)
                isMissing = false
            },
            fieldModifier = Modifier.focusRequester(focus),
            typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Done), save),
            problem = words.missing.takeIf { isMissing },
        )
        more()
    }
}

/** The words of a question before something is deleted. */
internal class DeleteWords(val title: String, val confirm: String, val keep: String)

/** Asks before something is deleted for good. @param problem why the last try didn't work. */
@Composable
internal fun DeleteWindow(words: DeleteWords, saving: AtlasSaving, problem: String?, onDelete: () -> Unit, onKeep: () -> Unit) {
    WindowPage(
        words.title,
        onKeep,
        buttons = {
            MainButton(words.confirm, onDelete, isResting = saving.isBusy)
            QuietButton(words.keep, onKeep)
        },
        problem = problem,
    ) { }
}

/** The three dots of a character or an entry. @param lines each line's words and what it does. */
@Composable
internal fun ItemMenu(name: String, lines: List<Pair<String, () -> Unit>>) {
    var isOpen by rememberSaveable { mutableStateOf(false) }
    Box {
        MoreOptionsButton(name) { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = { isOpen = false }, containerColor = GhemotocTokens.colors.paper) {
            lines.forEach { (words, onPick) -> MenuLine(words, onClose = { isOpen = false }, onPick = onPick) }
        }
    }
}

/** "Keep private", with what readers see while it is off. */
@Composable
internal fun KeepPrivateSwitch(hint: StringResource, isPrivate: Boolean, onChange: (Boolean) -> Unit) {
    LastRow {
        SwitchRow(stringResource(Res.string.atlas__readers__item__keepPrivate), stringResource(hint), isPrivate, onChange)
    }
}
