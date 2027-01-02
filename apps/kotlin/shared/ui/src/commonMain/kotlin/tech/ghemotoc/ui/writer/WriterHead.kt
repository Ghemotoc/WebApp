/*
 * The top of a writer's page: the circle, the name, the numbers and what they say about themselves
 * (APPS-HUB-6; board C04).
 * Who calls it: WriterPage.
 * What it calls next: the phone's browser, for the writer's website.
 */
package tech.ghemotoc.ui.writer

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextAlign
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.byItsLetters
import tech.ghemotoc.ui.components.headTop
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.profile.PersonCircle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__band__followers
import tech.ghemotoc.ui.resources.people__band__online
import tech.ghemotoc.ui.resources.people__band__stories
import tech.ghemotoc.ui.stories.keptTogether
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The band. @param isOnline the writer shows as online to the reader. */
@Composable
internal fun WriterHead(content: WriterContent, isOnline: Boolean) {
    val profile = content.profile
    Column(
        Modifier
            .fillMaxWidth()
            .background(GhemotocTokens.colors.cardPink)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = GhemotocSpace.headEdge, end = GhemotocSpace.headEdge, top = headTop(), bottom = GhemotocSpace.headFoot),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        PersonCircle(profile.displayName, profile.handle, content.circleColour, GhemotocSize.portraitLarge)
        HeadLine(
            profile.displayName,
            GhemotocText.titleStory,
            Modifier.padding(top = GhemotocSpace.small).semantics { heading() },
        )
        val numbers = writerNumbers(content, isOnline)
        if (numbers.isNotEmpty()) HeadLine(numbers, GhemotocText.meta)
        if (profile.headline.isNotBlank()) {
            HeadLine(profile.headline, GhemotocText.body, Modifier.padding(top = GhemotocSpace.small))
        }
        if (profile.bio.isNotBlank()) {
            HeadLine(profile.bio, GhemotocText.body, Modifier.padding(top = GhemotocSpace.small))
        }
        WebsiteLink(profile.websiteUrl)
    }
}

/** One centred line of the band. */
@Composable
private fun HeadLine(text: String, style: TextStyle, modifier: Modifier = Modifier) {
    FactsText(
        text,
        modifier = modifier.widthIn(max = GhemotocSize.widestText),
        style = style.byItsLetters(),
        color = GhemotocTokens.colors.onCard,
        textAlign = TextAlign.Center,
    )
}

/**
 * "Online · @inkwolf · 6 stories · 1,284 followers"; the username only beside a pen name. A writer who
 * shares the profile with fewer people shows no numbers, as on the website (S1-E13-01).
 */
@Composable
private fun writerNumbers(content: WriterContent, isOnline: Boolean): String {
    val language = interfaceLanguage()
    val profile = content.profile
    val username = "@${profile.handle}".takeIf { profile.displayName != profile.handle }
    val online = if (isOnline) stringResource(Res.string.people__band__online) else null
    if (profile.isLimited) return metaLine(online, username)
    val stories = profile.stories.size
    val followers = content.follow.followerCount
    // Someone the reader blocks shows no stories, so counting them would say something untrue.
    val storyWords = pluralStringResource(Res.plurals.people__band__stories, stories, groupedNumber(stories, language))
    return metaLine(
        online,
        username,
        storyWords.keptTogether().takeUnless { profile.iBlocked },
        pluralStringResource(Res.plurals.people__band__followers, followers, groupedNumber(followers, language)).keptTogether(),
    )
}

/** The writer's own website, opened in the browser. */
@Composable
private fun WebsiteLink(address: String?) {
    val host = websiteHost(address) ?: return
    val browser = LocalUriHandler.current
    LinkButton(host, onClick = { browser.openUri(address.orEmpty()) }, color = GhemotocTokens.colors.onCard)
}
