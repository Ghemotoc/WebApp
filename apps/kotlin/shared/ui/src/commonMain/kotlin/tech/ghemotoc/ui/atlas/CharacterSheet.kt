/*
 * What a character's sheet holds, for the writer and for readers (S1-E16-28; boards E23 and E37).
 * Who calls it: SharedCharacterPage; CharacterPage for the face; CharacterGroups for the lines.
 * What it calls next: the shared rows and text styles.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__characters__fields__age_or_born
import tech.ghemotoc.ui.resources.atlas__characters__fields__also_known_as
import tech.ghemotoc.ui.resources.atlas__characters__fields__appearance
import tech.ghemotoc.ui.resources.atlas__characters__fields__arc
import tech.ghemotoc.ui.resources.atlas__characters__fields__backstory
import tech.ghemotoc.ui.resources.atlas__characters__fields__distinguishing_marks
import tech.ghemotoc.ui.resources.atlas__characters__fields__fear_or_wound
import tech.ghemotoc.ui.resources.atlas__characters__fields__key_lines
import tech.ghemotoc.ui.resources.atlas__characters__fields__life_status
import tech.ghemotoc.ui.resources.atlas__characters__fields__needs
import tech.ghemotoc.ui.resources.atlas__characters__fields__notes
import tech.ghemotoc.ui.resources.atlas__characters__fields__occupation
import tech.ghemotoc.ui.resources.atlas__characters__fields__origin
import tech.ghemotoc.ui.resources.atlas__characters__fields__personality
import tech.ghemotoc.ui.resources.atlas__characters__fields__pronouns
import tech.ghemotoc.ui.resources.atlas__characters__fields__secrets
import tech.ghemotoc.ui.resources.atlas__characters__fields__species
import tech.ghemotoc.ui.resources.atlas__characters__fields__summary
import tech.ghemotoc.ui.resources.atlas__characters__fields__values_and_code
import tech.ghemotoc.ui.resources.atlas__characters__fields__voice
import tech.ghemotoc.ui.resources.atlas__characters__fields__wants
import tech.ghemotoc.ui.resources.atlas__characters__groups__inTheStory
import tech.ghemotoc.ui.resources.atlas__characters__groups__inside
import tech.ghemotoc.ui.resources.atlas__readers__characters__fromChapter
import tech.ghemotoc.ui.resources.atlas__series__join__pair__noLines
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** One line of the sheet. @property field its name in the database. */
internal class SheetField(val field: String, val name: StringResource)

/** How they look and speak; readers and the writer both know these lines without their names. */
internal val lookAndVoice = listOf(
    SheetField("appearance", Res.string.atlas__characters__fields__appearance),
    SheetField("distinguishing_marks", Res.string.atlas__characters__fields__distinguishing_marks),
    SheetField("voice", Res.string.atlas__characters__fields__voice),
)

/** Shown under the name, so only the join pages name it. */
internal val summaryLine = SheetField(AtlasCharacter.SUMMARY, Res.string.atlas__characters__fields__summary)

/** The short facts, each on one row. */
internal val basics = listOf(
    SheetField("also_known_as", Res.string.atlas__characters__fields__also_known_as),
    SheetField("species", Res.string.atlas__characters__fields__species),
    SheetField("pronouns", Res.string.atlas__characters__fields__pronouns),
    SheetField("age_or_born", Res.string.atlas__characters__fields__age_or_born),
    SheetField("life_status", Res.string.atlas__characters__fields__life_status),
    SheetField("origin", Res.string.atlas__characters__fields__origin),
    SheetField("occupation", Res.string.atlas__characters__fields__occupation),
)

internal val inside = listOf(
    SheetField("personality", Res.string.atlas__characters__fields__personality),
    SheetField("wants", Res.string.atlas__characters__fields__wants),
    SheetField("needs", Res.string.atlas__characters__fields__needs),
    SheetField("fear_or_wound", Res.string.atlas__characters__fields__fear_or_wound),
    SheetField("secrets", Res.string.atlas__characters__fields__secrets),
    SheetField("values_and_code", Res.string.atlas__characters__fields__values_and_code),
)

internal val inTheStory = listOf(
    SheetField("backstory", Res.string.atlas__characters__fields__backstory),
    SheetField("arc", Res.string.atlas__characters__fields__arc),
    SheetField("key_lines", Res.string.atlas__characters__fields__key_lines),
    SheetField("notes", Res.string.atlas__characters__fields__notes),
)

/** The name of any line of the sheet, or null for one this version doesn't know. */
internal fun sheetFieldName(field: String): StringResource? =
    (listOf(summaryLine) + basics + lookAndVoice + inside + inTheStory).firstOrNull { it.field == field }?.name

/** The face, a line about them and where they come in. */
@Composable
internal fun CharacterHead(character: AtlasCharacter, firstChapter: Int?) {
    Column(
        Modifier.fillMaxWidth(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        CharacterFace(character, GhemotocSize.portraitLarge, character.pictureAlt.ifEmpty { null })
        val line = characterLine(character)
        if (line.isNotEmpty()) {
            Text(
                line,
                Modifier.padding(top = GhemotocSpace.small),
                style = GhemotocText.body.centered(),
                color = GhemotocTokens.colors.heading,
            )
        }
        if (firstChapter != null) MetaText(stringResource(Res.string.atlas__readers__characters__fromChapter, firstChapter))
    }
}

/** The short facts that are filled in; nothing when none is. */
@Composable
internal fun CharacterFacts(character: AtlasCharacter) {
    val facts = basics.mapNotNull { line -> character.detail(line.field)?.let { line.name to it } }
    if (facts.isEmpty()) return
    PageSection {
        SettingsGroup {
            facts.forEach { (name, value) -> row { SettingRow(stringResource(name), onOpen = null, value = value) } }
        }
    }
}

/** The lines of [fields] that are filled in, one paragraph each; a hint when none is. */
@Composable
internal fun SheetText(character: AtlasCharacter, fields: List<SheetField>, hasNames: Boolean = false) {
    val filled = fields.mapNotNull { line -> character.detail(line.field)?.let { line.name to it } }
    if (filled.isEmpty()) HintLine(stringResource(Res.string.atlas__series__join__pair__noLines))
    Column(Modifier.padding(top = GhemotocSpace.tiny), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        filled.forEach { (name, value) ->
            Column {
                if (hasNames) FieldLabel(stringResource(name))
                Text(withoutLinkMarks(value), style = GhemotocText.body, color = GhemotocTokens.colors.body)
            }
        }
    }
}

/** The other parts of the sheet, only those with something in them. */
internal fun LazyListScope.moreOfSheet(character: AtlasCharacter) {
    val parts = listOf(
        Res.string.atlas__characters__groups__inside to inside,
        Res.string.atlas__characters__groups__inTheStory to inTheStory,
    )
    parts.filter { (_, fields) -> fields.any { character.detail(it.field) != null } }.forEach { (title, fields) ->
        item(key = title.key) {
            PageSection(top = GhemotocSpace.section) {
                Column {
                    SectionTitle(stringResource(title))
                    SheetText(character, fields, hasNames = true)
                }
            }
        }
    }
}
