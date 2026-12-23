/*
 * The top of a writer's page: the circle, the name, the numbers and what they say about themselves
 * (APPS-HUB-6; board C04).
 * Who calls it: WriterPage.
 * What it calls next: the phone's browser, for the writer's website.
 */
package tech.ghemotoc.ui.writer

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.pluralStringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__band__followers
import tech.ghemotoc.ui.resources.people__band__stories
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.groupedNumber
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The circle's size on the page (board C04). */
private val CIRCLE = 88.dp

/** Lines longer than this are hard to read on a wide window. */
private val WIDEST_TEXT = 560.dp

/** The band. */
@Composable
internal fun WriterHead(content: WriterContent) {
    val profile = content.profile
    Column(
        Modifier
            .fillMaxWidth()
            .background(GhemotocTokens.colors.cardPink)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = 24.dp, end = 24.dp, bottom = 20.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        InitialsCircle(profile.displayName)
        HeadLine(
            profile.displayName,
            MaterialTheme.typography.headlineMedium,
            Modifier.padding(top = 8.dp).semantics { heading() },
        )
        val numbers = writerNumbers(content)
        if (numbers.isNotEmpty()) HeadLine(numbers, MaterialTheme.typography.bodySmall)
        if (profile.headline.isNotBlank()) {
            HeadLine(profile.headline, MaterialTheme.typography.bodyMedium, Modifier.padding(top = 8.dp))
        }
        if (profile.bio.isNotBlank()) {
            HeadLine(profile.bio, MaterialTheme.typography.bodyMedium, Modifier.padding(top = 8.dp))
        }
        WebsiteLink(profile.websiteUrl)
    }
}

/** One centred line of the band. */
@Composable
private fun HeadLine(text: String, style: TextStyle, modifier: Modifier = Modifier) {
    Text(
        text,
        modifier = modifier.widthIn(max = WIDEST_TEXT),
        style = style,
        color = GhemotocTokens.colors.onCard,
        textAlign = TextAlign.Center,
    )
}

/** The initials; decoration, because the name stands under them. */
@Composable
private fun InitialsCircle(name: String) {
    val colors = GhemotocTokens.colors
    Box(
        Modifier.size(CIRCLE).background(colors.cardSky, CircleShape).clearAndSetSemantics { },
        contentAlignment = Alignment.Center,
    ) {
        Text(initialsOf(name), style = MaterialTheme.typography.headlineMedium, color = colors.onCard, maxLines = 1)
    }
}

/**
 * "@inkwolf · 6 stories · 1,284 followers"; the username only beside a pen name. A writer who shares
 * the profile with fewer people shows no numbers, as on the website (S1-E13-01).
 */
@Composable
private fun writerNumbers(content: WriterContent): String {
    val language = interfaceLanguage()
    val profile = content.profile
    val username = "@${profile.handle}".takeIf { profile.displayName != profile.handle }
    if (profile.isLimited) return username.orEmpty()
    val stories = profile.stories.size
    val followers = content.follow.followerCount
    // Someone the reader blocks shows no stories, so counting them would say something untrue.
    val storyWords = pluralStringResource(Res.plurals.people__band__stories, stories, groupedNumber(stories, language))
    return metaLine(
        username,
        storyWords.takeUnless { profile.iBlocked },
        pluralStringResource(Res.plurals.people__band__followers, followers, groupedNumber(followers, language)),
    )
}

/** The writer's own website, opened in the browser. */
@Composable
private fun WebsiteLink(address: String?) {
    val host = websiteHost(address) ?: return
    val browser = LocalUriHandler.current
    TextButton(onClick = { browser.openUri(address.orEmpty()) }, modifier = Modifier.heightIn(min = 48.dp)) {
        Text(
            host,
            style = MaterialTheme.typography.bodyMedium.copy(textDecoration = TextDecoration.Underline),
            color = GhemotocTokens.colors.onCard,
            textAlign = TextAlign.Center,
        )
    }
}
