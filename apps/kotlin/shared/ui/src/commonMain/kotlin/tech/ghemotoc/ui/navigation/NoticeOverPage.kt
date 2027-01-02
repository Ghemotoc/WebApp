/*
 * The notice staff put over every page: its words, "Find out more" and a cross (S1-E16-101; the
 * website's NoticeStrip, stories S1-E11-10 and NOTICE-1).
 * Who calls it: TabRoot, SearchRoot and RouteScreen, around each screen.
 * What it calls next: SiteNotices; the link opens in the app when it has that page.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.NoticeKind
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.SiteNotice
import tech.ghemotoc.data.noticeForPage
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.byItsLetters
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.pagetext.brandedWords
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__website__noticeClose
import tech.ghemotoc.ui.resources.common__website__noticeLabel
import tech.ghemotoc.ui.resources.common__website__noticeMore
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * Draws [page], with the live notice over it when there is one.
 *
 * @param modifier size and padding from the frame.
 * @param isHome true for Home, where a notice for Home only shows too.
 * @param page the screen, in the room that is left.
 */
@Composable
internal fun NoticeOverPage(modifier: Modifier, isHome: Boolean = false, page: @Composable (Modifier) -> Unit) {
    val backend = LocalGhemotocBackend.current
    val notices = backend.siteNotices
    val language = interfaceLanguage()
    val scope = rememberCoroutineScope()
    LifecycleResumeEffect(notices, language) {
        scope.launch { notices.refresh(language) }
        onPauseOrDispose { }
    }
    val live by notices.live.collectAsStateWithLifecycle()
    val closed by notices.closed.collectAsStateWithLifecycle()
    val signIn by backend.session.signInState.collectAsState(SignInState.Checking)
    val notice = noticeForPage(live, closed, isHome, isMember = signIn == SignInState.SignedIn)
    Column(modifier.fillMaxSize()) {
        if (notice != null) NoticeStrip(notice, onClose = { notices.close(notice) })
        // The strip already stands clear of the clock. The page keeps its place in the tree, and so
        // what was typed or scrolled, when a notice comes or goes.
        val top = WindowInsets.safeDrawing.only(WindowInsetsSides.Top)
        Box(Modifier.weight(1f).then(if (notice == null) Modifier else Modifier.consumeWindowInsets(top))) { page(Modifier) }
    }
}

/** The strip. Its color says what it is about, and its words say it too. */
@Composable
private fun NoticeStrip(notice: SiteNotice, onClose: () -> Unit) {
    val look = lookOf(notice.kind)
    val open = openSitePage()
    val name = stringResource(Res.string.common__website__noticeLabel)
    Column(Modifier.fillMaxWidth().background(look.background)) {
        Row(
            Modifier
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))
                .padding(start = GhemotocSpace.pageMargin),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            FlowRow(
                Modifier.weight(1f).semantics { contentDescription = name },
                horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
                itemVerticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    brandedWords(notice.text),
                    Modifier.padding(vertical = GhemotocSpace.small),
                    style = GhemotocText.body.byItsLetters(),
                    color = look.words,
                )
                notice.link?.let { link -> LinkButton(stringResource(Res.string.common__website__noticeMore), { open(link) }, color = look.words) }
            }
            IconButtonBox(onClose) {
                AppIcon(GhemotocIcons.Close, stringResource(Res.string.common__website__noticeClose), size = GhemotocSize.icon, tint = look.words)
            }
        }
        HorizontalDivider(color = look.edge)
    }
}

/** The colors of a strip. */
private data class StripLook(val background: Color, val words: Color, val edge: Color)

/** Plum for news, gold for contests and blush for what is important, as on the website. */
@Composable
private fun lookOf(kind: NoticeKind): StripLook {
    val colors = GhemotocTokens.colors
    return when (kind) {
        NoticeKind.News -> StripLook(colors.pillPlumBg, colors.pillPlumText, colors.pillPlumBorder)
        NoticeKind.Contest -> StripLook(colors.pillGoldBg, colors.pillGoldText, colors.pillGoldBorder)
        NoticeKind.Important -> StripLook(colors.pillBlushBg, colors.pillBlushText, colors.pillBlushBorder)
    }
}
