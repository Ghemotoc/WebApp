/*
 * Legal: the documents, and one document with its short version and the full text under it
 * (S1-E16-22; boards X37 and J08; story S1-E14-01 on the website).
 * Who calls it: SettingsPartScreen, RouteScreen, and every link to a legal page inside the app.
 * What it calls next: LegalRepository. Versions, dates and words come from the live pages.
 */
package tech.ghemotoc.ui.legal

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.LegalVersion
import tech.ghemotoc.data.liveVersion
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickLink
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.pagetext.OpenPageModel
import tech.ghemotoc.ui.pagetext.PageMarkdown
import tech.ghemotoc.ui.pagetext.brandedMarkdown
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHelp__closeTextOf
import tech.ghemotoc.ui.resources.appHelp__fullTextOf
import tech.ghemotoc.ui.resources.appLibrary__close
import tech.ghemotoc.ui.resources.appLinks__opens
import tech.ghemotoc.ui.resources.common__language__settingsHeading
import tech.ghemotoc.ui.resources.legal__country__agesHeading
import tech.ghemotoc.ui.resources.legal__documents__accessibility__name
import tech.ghemotoc.ui.resources.legal__documents__contact__name
import tech.ghemotoc.ui.resources.legal__documents__guidelines__name
import tech.ghemotoc.ui.resources.legal__documents__privacy__name
import tech.ghemotoc.ui.resources.legal__documents__terms__name
import tech.ghemotoc.ui.resources.legal__fallbackLanguage
import tech.ghemotoc.ui.resources.legal__fullText
import tech.ghemotoc.ui.resources.legal__sideHeading
import tech.ghemotoc.ui.resources.legal__status__version
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.settings.appLanguageName
import tech.ghemotoc.ui.signin.legalPage
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The document that names the ages to join by country; the website draws that list under it. */
private const val TERMS = "terms"

/** The list. @param modifier size and padding from the frame. */
@Composable
internal fun LegalListScreen(modifier: Modifier) {
    val legal = LocalGhemotocBackend.current.legal
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguage()
    val model = viewModel(key = "legal-$language") { OpenPageModel { legal.documents(language) } }
    val state by model.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.legal__sideHeading)
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, model::tryAgain, { SettingsSkeleton() }) { documents ->
            SettingsGroup {
                documents.forEach { document ->
                    row {
                        SettingRow(
                            documentName(document.slug) ?: document.title,
                            onOpen = { navigator.open(AppRoute.LegalDocument(document.slug)) },
                            line = versionLine(document),
                        )
                    }
                }
            }
        }
    }
}

/** What the apps call a document, or null for one this version doesn't know. */
@Composable
internal fun documentName(slug: String): String? = when (slug) {
    TERMS -> stringResource(Res.string.legal__documents__terms__name)
    "privacy" -> stringResource(Res.string.legal__documents__privacy__name)
    "guidelines" -> stringResource(Res.string.legal__documents__guidelines__name)
    "contact" -> stringResource(Res.string.legal__documents__contact__name)
    "accessibility" -> stringResource(Res.string.legal__documents__accessibility__name)
    else -> null
}

/** "Version 1.1 · 23 December 2026". The date never splits over two lines. */
@Composable
private fun versionLine(document: LegalVersion): String {
    val version = stringResource(Res.string.legal__status__version, document.version)
    val day = Instant.parseOrNull(document.publishedAt)?.let { longDate(it).replace(' ', '\u00A0') }
    return listOfNotNull(version, day).joinToString(" · ")
}

/** One document. @param slug its name in the address, such as "privacy". */
@Composable
internal fun LegalDocumentScreen(slug: String, modifier: Modifier) {
    val legal = LocalGhemotocBackend.current.legal
    val model = viewModel(key = "legal-document-$slug") { OpenPageModel { legal.document(slug) } }
    val state by model.state.collectAsStateWithLifecycle()
    val title = documentName(slug) ?: stringResource(Res.string.legal__sideHeading)
    // The app's language until the reader picks another one.
    val appLanguage = interfaceLanguage()
    var language by rememberSaveable(appLanguage) { mutableStateOf(appLanguage) }
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, model::tryAgain, { SettingsSkeleton() }) { versions ->
            val shown = liveVersion(versions, language) ?: return@LibraryPage
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
                DocumentHead(shown, versions.map { it.language }, onPick = { language = it })
                if (shown.language != language) HintLine(stringResource(Res.string.legal__fallbackLanguage))
                val parts = remember(shown) { legalParts(brandedMarkdown(shown.body)) }
                parts.forEach { PartOfText(it, shown.language) }
                if (slug == TERMS) AgesByCountry()
            }
        }
    }
}

/**
 * Version and date, with the language of the text beside them, or under them at large text. It opens the
 * other languages in a menu: as links, ten languages filled three lines above the text (S1-E16-76).
 */
@Composable
private fun DocumentHead(shown: LegalVersion, languages: List<String>, onPick: (String) -> Unit) {
    FlowRow(
        Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        itemVerticalAlignment = Alignment.CenterVertically,
    ) {
        MetaText(versionLine(shown))
        if (languages.size > 1) {
            val choices = languages.map { PickChoice(it, appLanguageName(it)) }
            PickLink(stringResource(Res.string.common__language__settingsHeading), choices, shown.language, onPick)
        }
    }
}

/** One part: its short version, and "Full text", which opens the whole wording under it. */
@Composable
private fun PartOfText(part: LegalPart, language: String) {
    var isOpen by rememberSaveable(part.title) { mutableStateOf(false) }
    val short = part.short
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        if (short == null) {
            SectionTitle(part.title)
            PageMarkdown(part.full, language)
            return@Column
        }
        PartHead(part, isOpen, onToggle = { isOpen = !isOpen })
        PageMarkdown(short, language)
        if (isOpen) PageMarkdown(part.full, language)
    }
}

/** The part's name with its link beside it; at large text the link stands under the name. */
@Composable
private fun PartHead(part: LegalPart, isOpen: Boolean, onToggle: () -> Unit) {
    val words = stringResource(if (isOpen) Res.string.appLibrary__close else Res.string.legal__fullText)
    // Read with the part's name: a page of links that only say "Full text" can't be told apart.
    val spoken = stringResource(if (isOpen) Res.string.appHelp__closeTextOf else Res.string.appHelp__fullTextOf, part.title)
    val link = @Composable { LinkButton(words, onToggle, Modifier.semantics { contentDescription = spoken }) }
    if (hasLargeText()) {
        Column {
            SectionTitle(part.title)
            link()
        }
    } else {
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium), verticalAlignment = Alignment.CenterVertically) {
            SectionTitle(part.title, Modifier.weight(1f))
            link()
        }
    }
}

/** The terms point at this list, which the website keeps with each country's rules. */
@Composable
private fun AgesByCountry() {
    val browser = LocalUriHandler.current
    SettingsGroup {
        row {
            SettingRow(
                stringResource(Res.string.legal__country__agesHeading),
                onOpen = { browser.openUri(legalPage(TERMS)) },
                line = stringResource(Res.string.appLinks__opens),
            )
        }
    }
}
