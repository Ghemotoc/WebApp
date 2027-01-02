/*
 * What readers see of one relationship or of one section of the story world: the three dots and the
 * window they open (S1-E16-106; ConnectionsMapView and BibleSectionRow have the same choices on the website).
 * Who calls it: CharacterPage and WorldPage.
 * What it calls next: VisibilityRows, which saves through ReaderViewRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.PlanVisibility
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__readers__characters__done
import tech.ghemotoc.ui.resources.atlas__readers__characters__keptPrivate
import tech.ghemotoc.ui.resources.atlas__readers__item__groupLabel
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The three dots that open the window, in line with the buttons of the bar above (Sasha, 2 Jan 2027).
 *
 * @param name what the choices are about; a screen reader says "What readers see of" it.
 */
@Composable
internal fun ReadersDots(name: String, onOpen: () -> Unit) {
    AtBarEdge { MoreOptionsButton(stringResource(Res.string.atlas__readers__item__groupLabel, name), onOpen) }
}

/** Puts the dots of a row under the buttons of the bar. */
@Composable
internal fun AtBarEdge(dots: @Composable () -> Unit) {
    // The bar keeps only a tiny gap at its edge, so the dots go out of the page's margin by the rest.
    Box(Modifier.offset(x = GhemotocSpace.medium - GhemotocSpace.tiny)) { dots() }
}

/**
 * The window: "Keep private" and, where the item can wait, the chapter it shows from.
 *
 * @param title the relationship in words, or the section's name.
 * @param canWait false for a section: "Keep private" holds back its entries too, and it never waits for a chapter.
 */
@Composable
internal fun <T> ReadersWindow(
    item: PlanItem,
    title: String,
    visibility: PlanVisibility,
    model: AtlasPageModel<T>,
    canWait: Boolean,
    onClose: () -> Unit,
) {
    val saving by model.saving.collectAsStateWithLifecycle()
    val done = stringResource(Res.string.atlas__readers__characters__done)
    val problem = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed)
    WindowPage(title, onClose, buttons = { MainButton(done, onClose) }, problem = problem) {
        VisibilityRows(item, visibility, hint = null, { model.save(it) }, canWait = canWait)
    }
}

/** [line] with "Kept private" after it, when readers never see the item. */
@Composable
internal fun withPrivacy(line: String, itemId: String, visibility: PlanVisibility): String =
    if (visibility.of(itemId).isPrivate) line + FACT_DOT + stringResource(Res.string.atlas__readers__characters__keptPrivate) else line
