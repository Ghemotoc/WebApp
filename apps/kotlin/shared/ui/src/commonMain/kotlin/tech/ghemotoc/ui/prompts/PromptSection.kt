/*
 * One writing prompt with its stories in one row (S1-E16-31; the website's PromptSection.tsx).
 *
 * This week's prompt stands in the sky card with the page's one main button and the days left.
 * Every other prompt has its days, its words and a quiet button; a campaign also leads to its page
 * on the website while that page is open.
 * Who calls it: PromptsScreen.
 * What it calls next: ShelfCovers; the website for a new story, which the apps don't make yet.
 *
 * The team writes the prompts, so they have no Report button; every story has one on its own page.
 */
package tech.ghemotoc.ui.prompts

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.dayNamed
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.data.daysUntil
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.dayAndMonth
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.hub__hub__campaign__openPage
import tech.ghemotoc.ui.resources.hub__hub__campaign__until
import tech.ghemotoc.ui.resources.hub__hub__prompt__earlierEyebrow
import tech.ghemotoc.ui.resources.hub__hub__prompt__endsIn
import tech.ghemotoc.ui.resources.hub__hub__prompt__endsToday
import tech.ghemotoc.ui.resources.hub__hub__prompt__eyebrow
import tech.ghemotoc.ui.resources.hub__hub__prompt__write
import tech.ghemotoc.ui.resources.hub__hub__spotlight__works
import tech.ghemotoc.ui.resources.hub__promptsPage__empty
import tech.ghemotoc.ui.stories.ShelfCovers
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import kotlin.time.Clock

/** A new story on the website with the prompt in sight; the prompt's ID follows. */
private const val NEW_STORY_PAGE = "/write/new?prompt="

/** A campaign's page on the website; its name follows. */
private const val CAMPAIGN_PAGE = "/c/"

/** The prompt and its stories. @param isOfTheWeek true for the one prompt in the sky card. */
@Composable
internal fun PromptSection(prompt: PromptAnswer, isOfTheWeek: Boolean) {
    val navigator = LocalAppNavigator.current
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PageSection(top = GhemotocSpace.section) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                SectionTitle(promptName(prompt))
                if (isOfTheWeek) PromptOfTheWeek(prompt) else OtherPrompt(prompt)
                if (prompt.stories.isEmpty()) Fact(stringResource(Res.string.hub__promptsPage__empty))
            }
        }
        if (prompt.stories.isNotEmpty()) ShelfCovers(prompt.stories, onOpen = { navigator.open(AppRoute.Story(it.slug)) })
    }
}

/** The prompt's short name; one from before the short names is called by what it is. */
@Composable
private fun promptName(prompt: PromptAnswer): String = prompt.tagName ?: stringResource(
    if (prompt.isCurrent) Res.string.hub__hub__prompt__eyebrow else Res.string.hub__hub__prompt__earlierEyebrow,
)

/** The sky card, and how many stories there are under it. */
@Composable
private fun PromptOfTheWeek(prompt: PromptAnswer) {
    val ink = GhemotocTokens.colors.onCard
    ContentCard(color = GhemotocTokens.colors.cardSky, gap = GhemotocSpace.medium) {
        Text(prompt.words, style = GhemotocText.titleCard.inLanguage(prompt.wordsLanguage), color = ink)
        ButtonGroup { MainButton(stringResource(Res.string.hub__hub__prompt__write), writeFrom(prompt)) }
        Text(daysLeft(prompt), style = GhemotocText.meta, color = ink)
    }
    Fact(storyCount(prompt))
}

/** A campaign or an earlier prompt. */
@Composable
private fun OtherPrompt(prompt: PromptAnswer) {
    val openSite = openSitePage()
    Fact(metaLine(daysOf(prompt), storyCount(prompt)))
    Text(prompt.words, style = GhemotocText.body.inLanguage(prompt.wordsLanguage), color = GhemotocTokens.colors.body)
    ButtonGroup { QuietButton(stringResource(Res.string.hub__hub__prompt__write), writeFrom(prompt)) }
    if (prompt.campaignSlug != null) {
        LinkButton(stringResource(Res.string.hub__hub__campaign__openPage), { openSite(CAMPAIGN_PAGE + prompt.campaignSlug) })
    }
}

/** A line of facts; nothing when there are none. */
@Composable
private fun Fact(words: String) {
    if (words.isNotEmpty()) Text(words, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}

/** Opens a new story from [prompt]; a visitor joins first. */
@Composable
private fun writeFrom(prompt: PromptAnswer): () -> Unit {
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    val navigator = LocalAppNavigator.current
    val openSite = openSitePage()
    return { if (signIn == SignInState.SignedOut) navigator.open(AppRoute.Join) else openSite(NEW_STORY_PAGE + prompt.promptId) }
}

/** "3 stories", or an empty text for none: the page never says "0". */
@Composable
private fun storyCount(prompt: PromptAnswer): String =
    if (prompt.total == 0) "" else pluralStringResource(Res.plurals.hub__hub__spotlight__works, prompt.total, prompt.total)

/** "Ends in 3 days". The words are written to follow a dot, so here they get a capital of their own. */
@Composable
private fun daysLeft(prompt: PromptAnswer): String {
    val days = dayNamed(prompt.endsOn)?.let { daysUntil(it, Clock.System.now()) } ?: 0
    val words = if (days == 0) {
        stringResource(Res.string.hub__hub__prompt__endsToday)
    } else {
        pluralStringResource(Res.plurals.hub__hub__prompt__endsIn, days, days)
    }
    return words.replaceFirstChar { it.uppercase() }
}

/** The last day of a prompt that still runs, or both days of one that is over, with the year once it is another one. */
@Composable
private fun daysOf(prompt: PromptAnswer): String {
    val first = dayNamed(prompt.startsOn)
    val last = dayNamed(prompt.endsOn)
    if (first == null || last == null) return ""
    if (prompt.isCurrent) return stringResource(Res.string.hub__hub__campaign__until, dayAndMonth(last))
    val isThisYear = last.year == dayOf(Clock.System.now()).year
    return if (isThisYear) "${dayAndMonth(first)} – ${dayAndMonth(last)}" else "${longDate(first)} – ${longDate(last)}"
}
