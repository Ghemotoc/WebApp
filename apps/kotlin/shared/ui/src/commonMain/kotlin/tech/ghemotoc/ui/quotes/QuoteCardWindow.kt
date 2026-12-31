/*
 * "Quote card": chosen words of a chapter as a picture to share or save (S1-E16-39; board X14; the
 * website's S1-E4-07).
 *
 * Each chapter gives one card, so nobody shares a chapter bit by bit. The first Share or Save counts
 * it; the same card can then be shared and saved again until the window closes.
 * Who calls it: the reader, from Quote in the bar on chosen words.
 * What it calls next: QuoteCardRepository, QuoteCard for the picture and the phone's own windows.
 */
package tech.ghemotoc.ui.quotes

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.rememberCopyText
import tech.ghemotoc.ui.platform.BookSaveOutcome
import tech.ghemotoc.ui.platform.PhoneFile
import tech.ghemotoc.ui.platform.bookFolder
import tech.ghemotoc.ui.platform.rememberBookWindows
import tech.ghemotoc.ui.platform.rememberShareFile
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__notSaved
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.resources.sharing__button__quoteTooLong
import tech.ghemotoc.ui.resources.sharing__limit__body
import tech.ghemotoc.ui.resources.sharing__limit__copied
import tech.ghemotoc.ui.resources.sharing__limit__copyLink
import tech.ghemotoc.ui.resources.sharing__limit__title
import tech.ghemotoc.ui.resources.sharing__quote__failed
import tech.ghemotoc.ui.resources.sharing__quote__fileName
import tech.ghemotoc.ui.resources.sharing__quote__notFound
import tech.ghemotoc.ui.resources.sharing__quote__rateLimited
import tech.ghemotoc.ui.resources.sharing__quote__saveImage
import tech.ghemotoc.ui.resources.sharing__quote__savedImage
import tech.ghemotoc.ui.resources.sharing__quote__switchedOff
import tech.ghemotoc.ui.resources.sharing__quote__title
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The window over the reader.
 *
 * @param quoted the chosen words and where they come from.
 * @param calls the database.
 * @param onClose the reader is done.
 */
@Composable
fun QuoteCardWindow(quoted: QuotedChapter, calls: DatabaseCalls, onClose: () -> Unit) {
    val length = quoteLength(quoted.passage)
    if (length > LONGEST_QUOTE) {
        WindowPage(stringResource(Res.string.sharing__quote__title), onClose) {
            WindowWords(stringResource(Res.string.sharing__button__quoteTooLong, length))
        }
        return
    }
    val repository = remember(calls) { QuoteCardRepository(calls) }
    // This window's own card is counted, so turning the phone doesn't bring the limit.
    var isRecorded by rememberSaveable { mutableStateOf(false) }
    var hasReachedLimit by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(repository) {
        if (!isRecorded && repository.isAlreadyMade(quoted.storySlug, quoted.chapterCode)) hasReachedLimit = true
    }
    if (hasReachedLimit) {
        OneCardWindow(quoted.link, onClose)
        return
    }
    CardWindow(quoted, onClose) {
        val refusal = if (isRecorded) null else repository.record(quoted.storySlug, quoted.chapterCode)
        when (refusal) {
            null -> isRecorded = true
            QuoteRefusal.ALREADY_MADE -> hasReachedLimit = true
            else -> Unit
        }
        refusal
    }
}

/**
 * The card, its four colors and the buttons.
 *
 * @param mayMake counts the card, and answers why there can't be one.
 */
@Composable
private fun CardWindow(quoted: QuotedChapter, onClose: () -> Unit, mayMake: suspend () -> QuoteRefusal?) {
    var colorName by rememberSaveable { mutableStateOf(QuoteColor.PINK.name) }
    var isWorking by remember { mutableStateOf(false) }
    var isSaved by remember { mutableStateOf(false) }
    var problem by remember { mutableStateOf<StringResource?>(null) }
    val layer = rememberGraphicsLayer()
    val folder = bookFolder()
    val fileName = "${stringResource(Res.string.sharing__quote__fileName)}.jpg"
    val scope = rememberCoroutineScope()

    /** Counts the card, makes the picture and hands it to [use]. */
    fun withPicture(use: (PhoneFile) -> Unit) {
        if (isWorking) return
        isWorking = true
        isSaved = false
        problem = null
        scope.launch {
            val refusal = mayMake()
            val file = if (refusal == null) quoteCardFile(layer, folder, fileName) else null
            if (file != null) use(file) else problem = wordsFor(refusal ?: QuoteRefusal.FAILED)
            isWorking = false
        }
    }
    WindowPage(
        stringResource(Res.string.sharing__quote__title),
        onClose,
        problem = problem?.let { stringResource(it) },
        buttons = {
            CardButtons(isWorking, ::withPicture) { outcome ->
                isSaved = outcome == BookSaveOutcome.SAVED
                if (!isSaved) problem = Res.string.appDownload__notSaved
            }
        },
    ) {
        QuoteCard(quoted, QuoteColor.valueOf(colorName), layer)
        QuoteColors(QuoteColor.valueOf(colorName)) { colorName = it.name }
        if (isSaved) WindowWords(stringResource(Res.string.sharing__quote__savedImage))
    }
}

/** Share and Save image; on an iPhone one button, because Apple's share window also saves. */
@Composable
private fun CardButtons(isWorking: Boolean, withPicture: ((PhoneFile) -> Unit) -> Unit, onSaved: (BookSaveOutcome) -> Unit) {
    val share = rememberShareFile()
    val windows = rememberBookWindows(onSaved)
    MainButton(stringResource(Res.string.sharing__button__button), { withPicture(share) }, isResting = isWorking)
    if (windows.hasSaveWindow) {
        QuietButton(stringResource(Res.string.sharing__quote__saveImage), { withPicture(windows::save) })
    }
}

/** The limit: this chapter gave its card, the link still works. */
@Composable
private fun OneCardWindow(link: String, onClose: () -> Unit) {
    val copy = rememberCopyText()
    var isCopied by remember { mutableStateOf(false) }
    WindowPage(
        stringResource(Res.string.sharing__limit__title),
        onClose,
        buttons = {
            MainButton(stringResource(Res.string.sharing__limit__copyLink), {
                copy(link)
                isCopied = true
            })
        },
    ) {
        WindowWords(stringResource(if (isCopied) Res.string.sharing__limit__copied else Res.string.sharing__limit__body))
    }
}

/** A sentence in the middle of the window, read out when it changes. */
@Composable
private fun WindowWords(words: String) {
    Text(
        words,
        Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
        textAlign = TextAlign.Center,
    )
}

/** What to say when there is no card. */
private fun wordsFor(refusal: QuoteRefusal): StringResource = when (refusal) {
    QuoteRefusal.ALREADY_MADE -> Res.string.sharing__limit__title
    QuoteRefusal.SWITCHED_OFF -> Res.string.sharing__quote__switchedOff
    QuoteRefusal.NOT_FOUND -> Res.string.sharing__quote__notFound
    QuoteRefusal.TOO_MANY -> Res.string.sharing__quote__rateLimited
    QuoteRefusal.FAILED -> Res.string.sharing__quote__failed
}
