/*
 * One writing guide, on the reader's own paper (S1-E16-27; boards A13 and A13b).
 * Who calls it: RouteScreen for the route Guide.
 * What it calls next: GuidesViewModel for the guide; ReadingPaperPage and GuidePage to draw it; the
 * text window over it.
 */
package tech.ghemotoc.ui.guides

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.UriHandler
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.reader.PaperLook
import tech.ghemotoc.ui.reader.ReaderSkeleton
import tech.ghemotoc.ui.reader.ReadingPaperPage
import tech.ghemotoc.ui.reader.TextSheet
import tech.ghemotoc.ui.reader.onceSettled
import tech.ghemotoc.ui.reader.textLook
import tech.ghemotoc.ui.reader.textSheetActions
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.guides__guides__notFound
import tech.ghemotoc.ui.resources.guides__guides__notFoundHeading
import tech.ghemotoc.ui.resources.guides__guides__title

/**
 * The guide.
 *
 * @param key its address, such as "how-to-start-a-story".
 * @param modifier size and padding from the frame.
 */
@Composable
fun GuideScreen(key: String, modifier: Modifier = Modifier) {
    val loader = guidesLoader()
    val state by loader.state.collectAsStateWithLifecycle()
    ReadingPaperPage(modifier) { look -> GuideBody(onceSettled(state), loader::tryAgain, key, look) }
}

/** The guide in each state. */
@Composable
private fun GuideBody(state: ScreenState<List<GuideArea>>, onTryAgain: () -> Unit, key: String, look: PaperLook) {
    val areas = (state as? ScreenState.Ready)?.value.orEmpty()
    val guide = areas.flatMap { it.guides }.find { it.key == key }
    if (guide != null) {
        OpenGuide(guide, nextGuides(guide, areas), look)
        return
    }
    val pageName = stringResource(Res.string.guides__guides__title)
    Column {
        ScreenTopBar(background = look.pageColour)
        ListPageState(state, pageName, onTryAgain, { ReaderSkeleton() }) { GuideMissing() }
    }
}

/** An address with no live guide: taken down, or mistyped in a link. */
@Composable
private fun GuideMissing() {
    val navigator = LocalAppNavigator.current
    StartPage {
        StartMessage(stringResource(Res.string.guides__guides__notFoundHeading), stringResource(Res.string.guides__guides__notFound)) {
            ButtonGroup { MainButton(stringResource(Res.string.guides__guides__title), { navigator.open(AppRoute.Guides) }) }
        }
    }
}

/** The page and the text window over it. */
@Composable
private fun OpenGuide(guide: Guide, next: List<Guide>, look: PaperLook) {
    var isTextOpen by rememberSaveable { mutableStateOf(false) }
    val words = textLook(look.settings, guide.languageCode, onFootnote = {}, onReportPicture = null)
    OpeningSitePagesInTheApp { GuidePage(guide, next, words, look, onText = { isTextOpen = true }) }
    if (isTextOpen) TextSheet(look.settings, look.couldNotSave, textSheetActions(look) { isTextOpen = false })
}

/** A link to one of our own pages opens the app's screen for it; any other goes to the browser. */
@Composable
private fun OpeningSitePagesInTheApp(content: @Composable () -> Unit) {
    val browser = LocalUriHandler.current
    val openSite = openSitePage()
    val handler = remember(browser, openSite) {
        object : UriHandler {
            override fun openUri(uri: String) {
                val path = uri.removePrefix(GhemotocBrand.siteUrl)
                if (path != uri && path.startsWith("/")) openSite(path) else browser.openUri(uri)
            }
        }
    }
    CompositionLocalProvider(LocalUriHandler provides handler, content = content)
}
