/*
 * The fields of the first choices: the county, what to read and write, and topics (S1-E16-37; on
 * the website LikesFields.tsx and RegionSelect.tsx).
 * Who calls it: FirstChoicesScreen for one step at a time, LikesScreen for all of them.
 * What it calls next: the shared chips and rows.
 */
package tech.ghemotoc.ui.firstchoices

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChoicesPage
import tech.ghemotoc.data.County
import tech.ghemotoc.data.FirstChoices
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__onboarding__likes__picked
import tech.ghemotoc.ui.resources.account__onboarding__likes__read
import tech.ghemotoc.ui.resources.account__onboarding__likes__topics
import tech.ghemotoc.ui.resources.account__onboarding__likes__write
import tech.ghemotoc.ui.resources.account__onboarding__name__regionHint
import tech.ghemotoc.ui.resources.account__onboarding__name__regionLabel
import tech.ghemotoc.ui.resources.account__onboarding__name__regionNone
import tech.ghemotoc.ui.story.categoryName
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The four kinds of writing, in the order of the website. */
private val categories = listOf("fiction", "poetry", "nonfiction_essays", "plays")

/** The county, only in a country that has a list of them. */
@Composable
internal fun CountyField(counties: List<County>, picked: String?, onPick: (String?) -> Unit) {
    if (counties.isEmpty()) return
    val isRomanian = interfaceLanguage() == "ro"
    val none = PickChoice<String?>(null, stringResource(Res.string.account__onboarding__name__regionNone))
    val choices = listOf(none) + counties
        .map { PickChoice<String?>(it.code, if (isRomanian) it.nameRo else it.nameEn) }
        .sortedBy { it.name }
    SettingsGroup(hint = stringResource(Res.string.account__onboarding__name__regionHint)) {
        row { PickRow(stringResource(Res.string.account__onboarding__name__regionLabel), choices, picked, onPick) }
    }
}

/** Chips for reading, writing and topics, and how many are picked. */
@Composable
internal fun LikesFields(page: ChoicesPage, picked: FirstChoices, onChange: ((FirstChoices) -> FirstChoices) -> Unit) {
    val kinds = categories.mapNotNull { slug -> categoryName(slug)?.let { slug to stringResource(it) } }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        ChipGroup(stringResource(Res.string.account__onboarding__likes__read), kinds, picked.readCategories) { slug ->
            onChange { it.copy(readCategories = it.readCategories.toggled(slug)) }
        }
        ChipGroup(stringResource(Res.string.account__onboarding__likes__write), kinds, picked.writeCategories) { slug ->
            onChange { it.copy(writeCategories = it.writeCategories.toggled(slug)) }
        }
        if (page.topics.isNotEmpty()) {
            val topics = page.topics.map { it.id to it.name }
            ChipGroup(stringResource(Res.string.account__onboarding__likes__topics), topics, picked.topicTagIds) { id ->
                onChange { it.copy(topicTagIds = it.topicTagIds.toggled(id)) }
            }
        }
        val count = picked.readCategories.size + picked.writeCategories.size + picked.topicTagIds.size
        HintLine(
            pluralStringResource(Res.plurals.account__onboarding__likes__picked, count, count),
            Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
    }
}

/** A heading and its chips. @param choices each with its key and its name. */
@Composable
private fun ChipGroup(name: String, choices: List<Pair<String, String>>, picked: Set<String>, onTap: (String) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        Text(name, Modifier.semantics { heading() }, style = GhemotocText.label, color = GhemotocTokens.colors.heading)
        ChipRow {
            choices.forEach { (key, words) ->
                // The same words stand under "read" and "write", so the spoken name says which.
                Chip(words, isOn = key in picked, spokenName = "$name: $words") { onTap(key) }
            }
        }
    }
}

/** The set with [value] put in, or taken out when it was there. */
private fun Set<String>.toggled(value: String): Set<String> = if (value in this) this - value else this + value
