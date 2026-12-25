/*
 * Characters, how they are connected, the world and the timeline, each on a tab (S1-E16-28; board
 * E35).
 * Who calls it: StoryWorldScreen.
 * What it calls next: the page of a character or an entry; the website for the drawn map.
 */
package tech.ghemotoc.ui.storyworld

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.SharedPart
import tech.ghemotoc.data.SharedSection
import tech.ghemotoc.data.SharedWorld
import tech.ghemotoc.ui.atlas.CastNames
import tech.ghemotoc.ui.atlas.EntryRow
import tech.ghemotoc.ui.atlas.MomentRow
import tech.ghemotoc.ui.atlas.PersonLine
import tech.ghemotoc.ui.atlas.characterLine
import tech.ghemotoc.ui.atlas.firstLineOf
import tech.ghemotoc.ui.atlas.relationshipSentence
import tech.ghemotoc.ui.atlas.sectionName
import tech.ghemotoc.ui.atlas.withoutLinkMarks
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__notShared
import tech.ghemotoc.ui.resources.appAtlas__onWebsite
import tech.ghemotoc.ui.resources.appAtlas__upToChapter
import tech.ghemotoc.ui.resources.atlas__connections__list__none
import tech.ghemotoc.ui.resources.atlas__publicPlan__areas__bible
import tech.ghemotoc.ui.resources.atlas__publicPlan__areas__characters
import tech.ghemotoc.ui.resources.atlas__publicPlan__areas__relationship_map
import tech.ghemotoc.ui.resources.atlas__publicPlan__areas__timeline
import tech.ghemotoc.ui.resources.atlas__publicPlan__cast__none
import tech.ghemotoc.ui.resources.atlas__publicPlan__timeline__none
import tech.ghemotoc.ui.resources.atlas__publicPlan__world__none
import tech.ghemotoc.ui.resources.reading__storyPage__world__areas__family_tree
import tech.ghemotoc.ui.resources.reading__storyPage__world__areas__relationship_map
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** One tab. @property parts the areas it shows; the writer opens each on the website. */
private enum class WorldTab(val title: StringResource, val parts: List<String>) {
    Characters(Res.string.atlas__publicPlan__areas__characters, listOf(SharedPart.CHARACTERS)),
    Map(Res.string.atlas__publicPlan__areas__relationship_map, listOf(SharedPart.MAP, SharedPart.FAMILY)),
    World(Res.string.atlas__publicPlan__areas__bible, listOf(SharedPart.WORLD)),
    Timeline(Res.string.atlas__publicPlan__areas__timeline, listOf(SharedPart.TIMELINE)),
}

/** The tabs the writer opened, and the one the reader picked. */
@Composable
internal fun WorldTabs(content: StoryWorldContent, storySlug: String, onReport: (ReportedPart) -> Unit) {
    val world = content.world
    val tabs = WorldTab.entries.filter { tab -> tab.parts.any { it in world.areas } }
    var pickedName by rememberSaveable { mutableStateOf<String?>(null) }
    val picked = tabs.firstOrNull { it.name == pickedName } ?: tabs.firstOrNull()
    if (picked == null) {
        StartPage { StartMessage(stringResource(Res.string.appAtlas__notShared)) }
        return
    }
    PageList {
        item(key = "tabs") {
            PageSection {
                Column {
                    if (tabs.size > 1) TabsRow(tabs.map { stringResource(it.title) }, tabs.indexOf(picked), onPick = { pickedName = tabs[it].name })
                    if (content.reached != null) ReachedLine(content.reached)
                }
            }
        }
        when (picked) {
            WorldTab.Characters -> characterRows(world, storySlug)
            WorldTab.Map -> mapRows(world, storySlug, onReport)
            WorldTab.World -> worldRows(world, storySlug, onReport)
            WorldTab.Timeline -> eventRows(world, onReport)
        }
    }
}

/** "Up to chapter 14": later parts stay out until the reader gets there. */
@Composable
private fun ReachedLine(chapter: Int) = Box(Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium), contentAlignment = Alignment.Center) {
    MetaText(stringResource(Res.string.appAtlas__upToChapter, chapter))
}

/** Said on a tab with nothing on it yet. */
private fun LazyListScope.nothingYet(words: StringResource) = item(key = "none") { PageSection { WindowText(stringResource(words)) } }

private fun LazyListScope.characterRows(world: SharedWorld, storySlug: String) {
    if (world.characters.isEmpty()) nothingYet(Res.string.atlas__publicPlan__cast__none)
    pageRows(world.characters, key = { it.id }) { character ->
        val navigator = LocalAppNavigator.current
        PersonLine(character, characterLine(character)) { navigator.open(AppRoute.StoryWorld(storySlug, character.id)) }
    }
}

/** Each relationship as a sentence; the drawn map stays on the website. */
private fun LazyListScope.mapRows(world: SharedWorld, storySlug: String, onReport: (ReportedPart) -> Unit) {
    val names = CastNames(world.characters)
    if (world.relationships.isEmpty()) nothingYet(Res.string.atlas__connections__list__none)
    pageRows(world.relationships, key = { it.id }) { link ->
        val sentence = relationshipSentence(link, link.from, names)
        ListRow(
            sentence,
            line = null,
            RowLook(GhemotocText.body, GhemotocTokens.colors.heading, GhemotocText.meta),
            onOpen = null,
            after = { ReportButton(ReportedPart(link.id, sentence), onReport) },
        )
    }
    item(key = "drawn") { DrawnMaps(world, storySlug) }
}

/** The map and the family tree as the website draws them. */
@Composable
private fun DrawnMaps(world: SharedWorld, storySlug: String) {
    val browser = LocalUriHandler.current
    PageSection(top = GhemotocSpace.section) {
        SettingsGroup(stringResource(Res.string.appAtlas__onWebsite)) {
            if (SharedPart.MAP in world.areas) {
                row {
                    val name = stringResource(Res.string.reading__storyPage__world__areas__relationship_map)
                    SettingRow(name, onOpen = { browser.openUri(sharedPage(storySlug, "map")) })
                }
            }
            if (SharedPart.FAMILY in world.areas) {
                row {
                    val name = stringResource(Res.string.reading__storyPage__world__areas__family_tree)
                    SettingRow(name, onOpen = { browser.openUri(sharedPage(storySlug, "family-tree")) })
                }
            }
        }
    }
}

/** A readers' page of the Atlas on the website. */
private fun sharedPage(storySlug: String, page: String): String = "${GhemotocBrand.siteUrl}/s/$storySlug/atlas/$page"

private fun LazyListScope.worldRows(world: SharedWorld, storySlug: String, onReport: (ReportedPart) -> Unit) {
    val filled = world.sections.filter { it.entries.isNotEmpty() }
    if (filled.isEmpty()) nothingYet(Res.string.atlas__publicPlan__world__none)
    filled.forEach { section ->
        item(key = section.id) { SectionHead(section, onReport) }
        pageRows(section.entries, key = { it.id }) { entry ->
            val navigator = LocalAppNavigator.current
            EntryRow(entry.title, firstLineOf(entry.body)) { navigator.open(AppRoute.StoryWorld(storySlug, entry.id)) }
        }
    }
}

/** A section's name; one the writer named has a flag beside it. */
@Composable
private fun SectionHead(section: SharedSection, onReport: (ReportedPart) -> Unit) = PageSection {
    val name = sectionName(section.preset, section.name)
    Row(verticalAlignment = Alignment.CenterVertically) {
        SectionTitle(name, Modifier.weight(1f))
        if (!section.name.isNullOrBlank()) ReportButton(ReportedPart(section.id, name), onReport)
    }
}

private fun LazyListScope.eventRows(world: SharedWorld, onReport: (ReportedPart) -> Unit) {
    if (world.events.isEmpty()) nothingYet(Res.string.atlas__publicPlan__timeline__none)
    pageRows(world.events, key = { it.id }) { event ->
        MomentRow(
            event.title,
            withoutLinkMarks(event.description),
            event.displayDate,
            after = { ReportButton(ReportedPart(event.id, event.title), onReport) },
            onOpen = null,
        )
    }
}
