/*
 * One character or one entry as readers see it (S1-E16-28; boards E36 and E37).
 * Who calls it: StoryWorldScreen.
 * What it calls next: the same pieces as the writer's pages, without anything to change.
 */
package tech.ghemotoc.ui.storyworld

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.SharedWorld
import tech.ghemotoc.data.ShowsFrom
import tech.ghemotoc.data.WorldEntry
import tech.ghemotoc.data.moreEntries
import tech.ghemotoc.ui.atlas.CastNames
import tech.ghemotoc.ui.atlas.CharacterFacts
import tech.ghemotoc.ui.atlas.CharacterHead
import tech.ghemotoc.ui.atlas.EntryRow
import tech.ghemotoc.ui.atlas.PersonLine
import tech.ghemotoc.ui.atlas.SheetText
import tech.ghemotoc.ui.atlas.guardLine
import tech.ghemotoc.ui.atlas.lookAndVoice
import tech.ghemotoc.ui.atlas.moreOfSheet
import tech.ghemotoc.ui.atlas.relationshipSentence
import tech.ghemotoc.ui.atlas.withoutLinkMarks
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.pagetext.PageMarkdown
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__noText
import tech.ghemotoc.ui.resources.atlas__characters__groups__lookAndVoice
import tech.ghemotoc.ui.resources.atlas__connections__heading
import tech.ghemotoc.ui.resources.atlas__publicPlan__world__more
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** A character: the face, the facts, the text and how they are connected. */
@Composable
internal fun SharedCharacterPage(character: AtlasCharacter, world: SharedWorld, place: SharedPlace) = PageList {
    item(key = "face") { PageSection { CharacterHead(character, world.chapterNumber(character.firstAppearance)) } }
    guard(character.showsFrom)
    item(key = "basics") { CharacterFacts(character) }
    if (lookAndVoice.any { character.detail(it.field) != null }) {
        item(key = "look") {
            PageSection(top = GhemotocSpace.section) {
                Column {
                    SectionTitle(stringResource(Res.string.atlas__characters__groups__lookAndVoice))
                    SheetText(character, lookAndVoice)
                }
            }
        }
    }
    moreOfSheet(character)
    connectionRows(character, world, place)
}

/** The chapter the page waits for, in the writer's preview only. */
private fun LazyListScope.guard(showsFrom: ShowsFrom?) {
    if (showsFrom != null) item(key = "guard") { PageSection { HintLine(guardLine(showsFrom).orEmpty()) } }
}

/** The people this reader may see who are connected to the character. */
private fun LazyListScope.connectionRows(character: AtlasCharacter, world: SharedWorld, place: SharedPlace) {
    val names = CastNames(world.characters)
    val links = world.relationships.filter { link ->
        (link.from == character.id || link.to == character.id) && names.find(link.from) != null && names.find(link.to) != null
    }
    if (links.isEmpty()) return
    item(key = "relationships") {
        PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.atlas__connections__heading)) }
    }
    pageRows(links, key = { it.id }) { link ->
        val navigator = LocalAppNavigator.current
        val other = names.find(if (link.from == character.id) link.to else link.from) ?: return@pageRows
        PersonLine(other, relationshipSentence(link, character.id, names)) { navigator.open(place.pageOf(other.id)) }
    }
}

/** An entry: its text, then others to read. */
@Composable
internal fun SharedEntryPage(entry: WorldEntry, world: SharedWorld, place: SharedPlace) = PageList {
    guard(entry.showsFrom)
    item(key = "text") {
        PageSection {
            if (entry.body.isBlank()) {
                HintLine(stringResource(Res.string.appAtlas__noText))
            } else {
                PageMarkdown(withoutLinkMarks(entry.body), interfaceLanguage())
            }
        }
    }
    val more = moreEntries(world.sections, entry.id)
    if (more.isNotEmpty()) {
        item(key = "more") {
            PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.atlas__publicPlan__world__more)) }
        }
    }
    pageRows(more, key = { it.id }) { other ->
        val navigator = LocalAppNavigator.current
        EntryRow(other.title, line = null) { navigator.open(place.pageOf(other.id)) }
    }
}
