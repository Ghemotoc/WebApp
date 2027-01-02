/*
 * The first page of a story's Atlas: how much each part holds and what changed last
 * (S1-E16-28; boards E21, E38 and W01).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository.overview(), the other pages of the Atlas and the website.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.AtlasOverview
import tech.ghemotoc.data.AtlasWorld
import tech.ghemotoc.data.SharedWorld
import tech.ghemotoc.data.Storyline
import tech.ghemotoc.data.WorldSection
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SettingsRows
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.ownfiles.AtlasDownloadWindow
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__acts
import tech.ghemotoc.ui.resources.appAtlas__events
import tech.ghemotoc.ui.resources.appAtlas__onWebsite
import tech.ghemotoc.ui.resources.appAtlas__open
import tech.ghemotoc.ui.resources.appAtlas__readersSee
import tech.ghemotoc.ui.resources.appAtlas__readersSeeCounts
import tech.ghemotoc.ui.resources.appLinks__opens
import tech.ghemotoc.ui.resources.appLinks__share
import tech.ghemotoc.ui.resources.atlas__bible__heading
import tech.ghemotoc.ui.resources.atlas__bible__sections__entries
import tech.ghemotoc.ui.resources.atlas__characters__heading
import tech.ghemotoc.ui.resources.atlas__download__title
import tech.ghemotoc.ui.resources.atlas__glance__editedRecently
import tech.ghemotoc.ui.resources.atlas__home__heading
import tech.ghemotoc.ui.resources.atlas__ideas__heading
import tech.ghemotoc.ui.resources.atlas__nav__marketing
import tech.ghemotoc.ui.resources.atlas__nav__orderOfPoems
import tech.ghemotoc.ui.resources.atlas__poetry__parts__poems
import tech.ghemotoc.ui.resources.atlas__readers__areas__names__family_tree
import tech.ghemotoc.ui.resources.atlas__readers__areas__names__relationship_map
import tech.ghemotoc.ui.resources.atlas__readers__heading
import tech.ghemotoc.ui.resources.atlas__readers__side__characters
import tech.ghemotoc.ui.resources.atlas__readers__side__entries
import tech.ghemotoc.ui.resources.atlas__series__join__kind__character
import tech.ghemotoc.ui.resources.atlas__storyline__heading
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__heading
import tech.ghemotoc.ui.resources.atlas__storyline__views__lanes
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How many changes "Edited recently" shows. */
private const val RECENT_ITEMS = 3

/** The parts of an Atlas, as the database names them. */
private object AtlasArea {
    const val CHARACTERS = "characters"
    const val RELATIONSHIPS = "relationships"
    const val WORLD = "world"
    const val STORYLINE = "storyline"
}

/** The ready-made section whose entries stand on the first page of a book of poems. */
private const val THEMES = "themes"

/** The page. */
@Composable
internal fun AtlasHomePage(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-home-$storySlug") { AtlasPageModel(backend) { backend.atlas.overview(storySlug) } }
    var showsWebsite by rememberSaveable { mutableStateOf(false) }
    var isDownloading by rememberSaveable { mutableStateOf(false) }
    val title = stringResource(Res.string.atlas__home__heading)
    AtlasFrame(model, title, title, modifier) { overview ->
        val isPoetry = overview.counts.categorySlug == POETRY
        PageList {
            item(key = "story") { PageSection { StoryName(overview.cast.story.title) } }
            if (isPoetry) themes(overview, storySlug)
            item(key = "parts") {
                PageSection(top = if (isPoetry) GhemotocSpace.section else GhemotocSpace.small) {
                    PartsOfAtlas(overview, storySlug, isPoetry, onWebsite = { showsWebsite = true })
                }
            }
            recentChanges(overview, storySlug)
            item(key = "download") {
                PageSection(top = GhemotocSpace.section) {
                    SettingRow(stringResource(Res.string.atlas__download__title), { isDownloading = true })
                }
            }
        }
        if (isDownloading) AtlasDownloadWindow(storySlug, overview.cast.story.title) { isDownloading = false }
        if (showsWebsite) OnWebsiteWindow(storySlug, overview.counts.areas, onClose = { showsWebsite = false })
    }
}

/** Which story this is, under the bar. */
@Composable
private fun StoryName(title: String) {
    Text(title, Modifier.fillMaxWidth(), style = GhemotocText.meta.centered(), color = GhemotocTokens.colors.meta)
}

/** The themes of a book of poems, each with its own page. */
private fun LazyListScope.themes(overview: AtlasOverview, storySlug: String) {
    val section = overview.world.sections.firstOrNull { it.preset == THEMES } ?: return
    val entries = overview.world.entries.filter { it.sectionId == section.id }
    if (entries.isEmpty()) return
    item(key = "themes") {
        val navigator = LocalAppNavigator.current
        PageSection {
            SettingsGroup(sectionName(section.preset, section.name)) {
                entries.forEach { entry ->
                    row { SettingRow(entry.title, onOpen = { navigator.open(AppRoute.Atlas(storySlug, AtlasPage.Entry, entry.id)) }) }
                }
            }
        }
    }
}

/** One row for each part this story uses. */
@Composable
private fun PartsOfAtlas(overview: AtlasOverview, storySlug: String, isPoetry: Boolean, onWebsite: () -> Unit) {
    val navigator = LocalAppNavigator.current
    val open = { page: AtlasPage, itemId: String? -> navigator.open(AppRoute.Atlas(storySlug, page, itemId)) }
    val areas = overview.counts.areas
    SettingsGroup(hint = readersSee(overview.shared)) {
        if (AtlasArea.CHARACTERS in areas) {
            row { CharactersRow(overview.cast.characters.size) { open(AtlasPage.Characters, null) } }
        }
        if (AtlasArea.WORLD in areas) worldRows(overview.world, isPoetry, open)
        if (AtlasArea.STORYLINE in areas) storylineRows(overview.storyline, isPoetry, open)
        row {
            val count = pluralStringResource(Res.plurals.appAtlas__open, overview.counts.ideas, overview.counts.ideas)
            SettingRow(stringResource(Res.string.atlas__ideas__heading), { open(AtlasPage.Notes, null) }, value = count)
        }
        row { SettingRow(stringResource(Res.string.atlas__readers__heading), { open(AtlasPage.Readers, null) }) }
        row { SettingRow(stringResource(Res.string.atlas__nav__marketing), { open(AtlasPage.Marketing, null) }) }
        row { SettingRow(stringResource(Res.string.appAtlas__onWebsite), onWebsite) }
    }
}

@Composable
private fun CharactersRow(count: Int, onOpen: () -> Unit) =
    SettingRow(stringResource(Res.string.atlas__characters__heading), onOpen, value = count.toString())

/** The story world as one row; in a book of poems each section with something in it has its own. */
private fun SettingsRows.worldRows(world: AtlasWorld, isPoetry: Boolean, open: (AtlasPage, String?) -> Unit) {
    if (isPoetry) {
        world.sections.sortedBy { it.position }.filter { it.preset != THEMES }.forEach { section ->
            val count = world.entries.count { it.sectionId == section.id }
            if (count > 0) row { SettingRow(sectionName(section.preset, section.name), { open(AtlasPage.World, section.id) }, value = count.toString()) }
        }
        // Without entries there is no section to open, so the way to the first entry stays.
        if (world.entries.isNotEmpty()) return
    }
    row {
        val count = pluralStringResource(Res.plurals.atlas__bible__sections__entries, world.entries.size, world.entries.size)
        SettingRow(stringResource(Res.string.atlas__bible__heading), { open(AtlasPage.World, null) }, value = count)
    }
}

/** The order of the chapters and the timeline; a book of poems has only the order. */
private fun SettingsRows.storylineRows(storyline: Storyline, isPoetry: Boolean, open: (AtlasPage, String?) -> Unit) {
    if (isPoetry) {
        row {
            val count = pluralStringResource(Res.plurals.atlas__poetry__parts__poems, storyline.chapters.size, storyline.chapters.size)
            SettingRow(stringResource(Res.string.atlas__nav__orderOfPoems), { open(AtlasPage.Storyline, null) }, value = count)
        }
        return
    }
    row {
        val count = pluralStringResource(Res.plurals.appAtlas__acts, storyline.acts.size, storyline.acts.size)
        SettingRow(stringResource(Res.string.atlas__storyline__heading), { open(AtlasPage.Storyline, null) }, value = count)
    }
    row {
        val count = pluralStringResource(Res.plurals.appAtlas__events, storyline.events.size, storyline.events.size)
        SettingRow(stringResource(Res.string.atlas__storyline__timeline__heading), { open(AtlasPage.Timeline, null) }, value = count)
    }
}

/** "Readers see 4 characters and 2 entries."; null while they see neither. */
@Composable
private fun readersSee(shared: SharedWorld?): String? {
    val people = shared?.characters?.size ?: 0
    val entries = shared?.entries?.size ?: 0
    val peopleWords = pluralStringResource(Res.plurals.atlas__readers__side__characters, people, people)
    val entryWords = pluralStringResource(Res.plurals.atlas__readers__side__entries, entries, entries)
    return when {
        people > 0 && entries > 0 -> stringResource(Res.string.appAtlas__readersSeeCounts, peopleWords, entryWords)
        people > 0 -> stringResource(Res.string.appAtlas__readersSee, peopleWords)
        entries > 0 -> stringResource(Res.string.appAtlas__readersSee, entryWords)
        else -> null
    }
}

/** A character or an entry that was changed. @property changedAt when, as the database writes it. */
private class RecentItem(val id: String, val name: String, val page: AtlasPage, val section: WorldSection?, val changedAt: String)

/** The newest changes first. */
private fun recentItems(overview: AtlasOverview): List<RecentItem> {
    val sections = overview.world.sections.associateBy { it.id }
    val people = overview.cast.characters.map { RecentItem(it.id, it.name, AtlasPage.Character, null, it.updatedAt.orEmpty()) }
    val entries = overview.world.entries.map { RecentItem(it.id, it.title, AtlasPage.Entry, sections[it.sectionId], it.updatedAt.orEmpty()) }
    return (people + entries).filter { it.changedAt.isNotEmpty() }.sortedByDescending { it.changedAt }.take(RECENT_ITEMS)
}

/** "Edited recently", or nothing in a new Atlas. */
private fun LazyListScope.recentChanges(overview: AtlasOverview, storySlug: String) {
    val items = recentItems(overview)
    if (items.isEmpty()) return
    item(key = "recent") { PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.atlas__glance__editedRecently)) } }
    pageRows(items, key = { it.id }) { item ->
        val navigator = LocalAppNavigator.current
        val kind = item.section?.let { sectionName(it.preset, it.name) } ?: stringResource(Res.string.atlas__series__join__kind__character)
        ListRow(
            item.name,
            kind,
            titleLook(),
            onOpen = { navigator.open(AppRoute.Atlas(storySlug, item.page, item.id)) },
            end = timeAtEnd(item.changedAt),
        )
    }
}

/** What the apps leave to the website; each line opens it in the browser. */
@Composable
private fun OnWebsiteWindow(storySlug: String, areas: List<String>, onClose: () -> Unit) {
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    val address = AtlasAddress.home(storySlug)
    WindowPage(
        stringResource(Res.string.appAtlas__onWebsite),
        onClose,
        buttons = { QuietButton(stringResource(Res.string.appLinks__share), onClick = { share(address) }) },
    ) {
        WindowText(stringResource(Res.string.appLinks__opens))
        SettingsGroup {
            websiteLines(address, areas).forEach { (name, page) ->
                row { SettingRow(stringResource(name), onOpen = { browser.openUri(page) }) }
            }
        }
    }
}

/** Where an Atlas is on the website. */
internal object AtlasAddress {
    private const val PLAN = "${GhemotocBrand.siteUrl}/plan"

    fun home(storySlug: String): String = "$PLAN/s/$storySlug"

    /** A series' own Atlas, which its books share. */
    fun series(seriesSlug: String): String = "$PLAN/series/$seriesSlug"
}

/** The lines that fit this story. */
private fun websiteLines(address: String, areas: List<String>): List<Pair<StringResource, String>> = buildList {
    if (AtlasArea.RELATIONSHIPS in areas) {
        add(Res.string.atlas__readers__areas__names__relationship_map to "$address/connections")
        add(Res.string.atlas__readers__areas__names__family_tree to "$address/connections")
    }
    if (AtlasArea.STORYLINE in areas) add(Res.string.atlas__storyline__views__lanes to "$address/storyline")
    add(Res.string.atlas__home__heading to address)
}
