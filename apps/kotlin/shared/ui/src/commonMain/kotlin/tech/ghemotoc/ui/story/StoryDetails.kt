/*
 * The Details window of a story: the whole blurb, the writer's content note, the facts and the
 * tags (S1-E16-18c; board B01c; it replaces the About this story page of APPS-HUB-2).
 * Who calls it: StoryFrame, over the story page.
 * What it calls next: storyFacts for the rows; the list of a tag.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPromptAnswer
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.LinkChip
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.prompts.WEEKLY_PROMPT
import tech.ghemotoc.ui.prompts.promptNumberOf
import tech.ghemotoc.ui.prompts.promptTag
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__details
import tech.ghemotoc.ui.resources.reading__storyPage__campaignPrompt
import tech.ghemotoc.ui.resources.reading__storyPage__contentNoteHeading
import tech.ghemotoc.ui.resources.reading__storyPage__promptTagLabel
import tech.ghemotoc.ui.resources.reading__storyPage__weeklyPrompt
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The window.
 *
 * @param onOpenTag opens the stories with that tag.
 * @param onOpenPrompt opens the page of the prompt this story was started from.
 */
@Composable
internal fun StoryDetails(
    story: StoryPageAnswer,
    onOpenTag: (String) -> Unit,
    onOpenPrompt: (AppRoute) -> Unit,
    onClose: () -> Unit,
) {
    WindowPage(stringResource(Res.string.appStory__details), onClose) {
        if (story.blurb.isNotBlank()) WriterWords(story.blurb, story.languageCode)
        val note = story.labels.contentNote.trim()
        if (note.isNotEmpty()) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                SectionTitle(stringResource(Res.string.reading__storyPage__contentNoteHeading))
                WriterWords(note, story.languageCode)
            }
        }
        FactRows(storyFacts(story))
        val prompt = story.writingPrompt
        if (prompt == null && story.tags.isEmpty()) return@WindowPage
        ChipRow {
            if (prompt != null) PromptChip(prompt) { onOpenPrompt(pageOfPrompt(prompt)) }
            story.tags.forEach { tag -> LinkChip(tag, { onOpenTag(tag) }) }
        }
    }
}

/** A prompt of the library has a page of its own; a weekly one stands among the earlier prompts (S1-E16-83). */
internal fun pageOfPrompt(prompt: StoryPromptAnswer): AppRoute =
    prompt.address?.let(::promptNumberOf)?.let { AppRoute.LibraryPrompt(it) } ?: AppRoute.EarlierPrompts(prompt.promptId)

/** The tag of the writing prompt the story was started from: its short name, or what it is (S1-E16-31). */
@Composable
private fun PromptChip(prompt: StoryPromptAnswer, onOpen: () -> Unit) {
    val isWeekly = prompt.promptKind == WEEKLY_PROMPT
    val kind = if (isWeekly) Res.string.reading__storyPage__weeklyPrompt else Res.string.reading__storyPage__campaignPrompt
    val name = promptTag(prompt.names, interfaceLanguage()) ?: stringResource(kind)
    LinkChip(name, onOpen, spokenName = stringResource(Res.string.reading__storyPage__promptTagLabel, name))
}

/** A paragraph in the writer's words. */
@Composable
private fun WriterWords(text: String, languageCode: String) =
    Text(text.trim(), Modifier.fillMaxWidth(), style = GhemotocText.body.inLanguage(languageCode), color = GhemotocTokens.colors.body)

/** The facts under each other, with a fine line between them. */
@Composable
private fun FactRows(facts: List<StoryFact>) {
    Column {
        facts.forEachIndexed { index, fact ->
            FactRow(fact)
            if (index < facts.lastIndex) HorizontalDivider(color = GhemotocTokens.colors.border)
        }
    }
}

/** The label and its value side by side, or one under the other when they don't fit. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun FactRow(fact: StoryFact) {
    FlowRow(
        Modifier
            .fillMaxWidth()
            .semantics(mergeDescendants = true) { }
            .heightIn(min = GhemotocSize.rowShort)
            .padding(vertical = GhemotocSpace.rowEnds),
        horizontalArrangement = Arrangement.SpaceBetween,
        itemVerticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            stringResource(fact.label),
            Modifier.padding(end = GhemotocSpace.large),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.heading,
        )
        FactValue(fact)
    }
}

/** The value, as a link when it has an address. */
@Composable
private fun FactValue(fact: StoryFact) {
    if (fact.address == null) {
        FactsText(fact.value, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        return
    }
    val look = TextLinkStyles(SpanStyle(GhemotocTokens.colors.link, textDecoration = TextDecoration.Underline))
    val link = buildAnnotatedString { withLink(LinkAnnotation.Url(fact.address, look)) { append(fact.value) } }
    Text(link, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}
