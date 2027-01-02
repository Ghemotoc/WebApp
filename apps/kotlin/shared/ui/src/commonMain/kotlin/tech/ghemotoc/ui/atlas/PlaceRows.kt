/*
 * Where a character appears, and what links to a character or an entry; a tap opens the place
 * (S1-E16-28, S1-E16-114; CharacterWhereSection.tsx on the website).
 * Who calls it: CharacterPage and EntryPage.
 * What it calls next: the pages of the Atlas and the editor, through the navigator.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasChapter
import tech.ghemotoc.data.ChapterAppearance
import tech.ghemotoc.data.Mention
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__chapterPlan__appearsIn__heading
import tech.ghemotoc.ui.resources.atlas__chapterPlan__appearsIn__loadFailed
import tech.ghemotoc.ui.resources.atlas__chapterPlan__appearsIn__none
import tech.ghemotoc.ui.resources.atlas__chapterPlan__appearsIn__pov
import tech.ghemotoc.ui.resources.atlas__chapterPlan__appearsIn__povAndPresent
import tech.ghemotoc.ui.resources.atlas__chapterPlan__appearsIn__present
import tech.ghemotoc.ui.resources.atlas__chapterPlan__untitled
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__heading
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__kinds__chapter
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__kinds__character
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__kinds__entry
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__kinds__event
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__kinds__idea
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__kinds__scene
import tech.ghemotoc.ui.resources.atlas__links__mentionedIn__loadFailed
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.theme.GhemotocSpace

/** "Appears in", with the chapters whose plan has the character. @param chapters null when that couldn't be read. */
internal fun LazyListScope.appearanceRows(chapters: List<ChapterAppearance>?) {
    item(key = "appears-in") {
        val line = when {
            chapters == null -> Res.string.atlas__chapterPlan__appearsIn__loadFailed
            chapters.isEmpty() -> Res.string.atlas__chapterPlan__appearsIn__none
            else -> null
        }
        PlacesHeading(Res.string.atlas__chapterPlan__appearsIn__heading, line)
    }
    pageRows(chapters.orEmpty(), key = { "appears-${it.code}" }) { chapter ->
        val navigator = LocalAppNavigator.current
        val part = when {
            chapter.isPointOfView && chapter.isPresent -> Res.string.atlas__chapterPlan__appearsIn__povAndPresent
            chapter.isPointOfView -> Res.string.atlas__chapterPlan__appearsIn__pov
            else -> Res.string.atlas__chapterPlan__appearsIn__present
        }
        ListRow(numbered(chapter.position, chapter.title), asLine(part), titleLook(), onOpen = { navigator.open(AppRoute.ChapterEditor(chapter.code)) })
    }
}

/**
 * "Mentioned in", with what links here.
 *
 * @param mentions null when that couldn't be read.
 * @param none what it says when nothing links here, or null.
 */
internal fun LazyListScope.mentionRows(mentions: List<Mention>?, storySlug: String, none: StringResource?) {
    item(key = "mentions") {
        val line = if (mentions == null) Res.string.atlas__links__mentionedIn__loadFailed else none.takeIf { mentions.isEmpty() }
        PlacesHeading(Res.string.atlas__links__mentionedIn__heading, line)
    }
    pageRows(mentions.orEmpty(), key = { "${it.kind}-${it.ref}" }) { MentionRow(it, storySlug) }
}

@Composable
private fun PlacesHeading(title: StringResource, line: StringResource?) = PageSection(top = GhemotocSpace.section) {
    Column {
        SectionTitle(stringResource(title))
        if (line != null) HintLine(stringResource(line))
    }
}

/** One place; a kind this version doesn't know shows without its word and opens nothing. */
@Composable
private fun MentionRow(mention: Mention, storySlug: String) {
    val navigator = LocalAppNavigator.current
    val route = routeOf(mention, storySlug)
    val number = mention.number
    val name = if (mention.kind == "chapter" && number != null) {
        numbered(number, mention.title)
    } else {
        withoutLinkMarks(mention.title).ifBlank { stringResource(Res.string.atlas__chapterPlan__untitled) }
    }
    ListRow(name, kindOf(mention)?.let { asLine(it) }, titleLook(), onOpen = route?.let { { navigator.open(it) } })
}

/** Where the place opens. A note opens the page of notes, an event the timeline, a scene its chapter. */
internal fun routeOf(mention: Mention, storySlug: String): AppRoute? = when (mention.kind) {
    "character" -> AppRoute.Atlas(storySlug, AtlasPage.Character, mention.ref)
    "entry" -> AppRoute.Atlas(storySlug, AtlasPage.Entry, mention.ref)
    "chapter" -> AppRoute.ChapterEditor(mention.ref)
    "scene" -> mention.chapter?.let { AppRoute.ChapterEditor(it) }
    "idea" -> AppRoute.Atlas(storySlug, AtlasPage.Notes)
    "event" -> AppRoute.Atlas(storySlug, AtlasPage.Timeline)
    else -> null
}

private fun kindOf(mention: Mention): StringResource? = when (mention.kind) {
    "character" -> Res.string.atlas__links__mentionedIn__kinds__character
    "entry" -> Res.string.atlas__links__mentionedIn__kinds__entry
    "chapter" -> Res.string.atlas__links__mentionedIn__kinds__chapter
    "scene" -> Res.string.atlas__links__mentionedIn__kinds__scene
    "idea" -> Res.string.atlas__links__mentionedIn__kinds__idea
    "event" -> Res.string.atlas__links__mentionedIn__kinds__event
    else -> null
}

/** "4. Forty lamps", or "Chapter 3" without a title. */
@Composable
private fun numbered(number: Int, title: String): String = chapterTitle(AtlasChapter.NUMBERED, number, title.trim(), isPoetry = false)

/** The website's words stand inside a sentence; on a row of their own they start with a capital. */
@Composable
private fun asLine(words: StringResource): String = stringResource(words).replaceFirstChar { it.titlecase() }
