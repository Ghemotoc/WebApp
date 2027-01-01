/*
 * One certificate: what it says, the language and name it prints, printing and sharing (S1-E16-25;
 * board G16).
 * Who calls it: RouteScreen, for the route Certificate: from the list, or a notification.
 * What it calls next: the phone's print window with CertificatePrint's page, its share menu, and
 * Edit profile for the pen name.
 */
package tech.ghemotoc.ui.certificates

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.platform.rememberPrintPage
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__shareCertificate
import tech.ghemotoc.ui.resources.certificates__name__label
import tech.ghemotoc.ui.resources.certificates__name__rule
import tech.ghemotoc.ui.resources.certificates__page__languageLabel
import tech.ghemotoc.ui.resources.certificates__page__notFound
import tech.ghemotoc.ui.resources.certificates__page__print
import tech.ghemotoc.ui.resources.certificates__page__revokedNote
import tech.ghemotoc.ui.resources.certificates__sheet__label
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param id the certificate. */
@Composable
fun CertificateScreen(id: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "certificates") { CertificatesViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    // The pen name can change on the page this one opens, and the certificate prints the new one.
    LifecycleResumeEffect(loader) {
        loader.refreshQuietly()
        onPauseOrDispose { }
    }
    val title = stringResource(Res.string.certificates__sheet__label)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, loader::tryAgain, { RowsSkeleton() }, { JoinOrLogIn() }) { certificates ->
            val certificate = certificates.firstOrNull { it.id == id }
            if (certificate == null) {
                StartPage { StartMessage(stringResource(Res.string.certificates__page__notFound)) }
            } else {
                CertificatePage(certificate)
            }
        }
    }
}

/** The certificate and, unless it was withdrawn, everything to do with it. */
@Composable
private fun CertificatePage(certificate: CertificateAnswer) {
    val usual = interfaceCertificateLanguage()
    var language by rememberSaveable { mutableStateOf(usual) }
    val text = certificateText(certificate, language)
    PageList {
        item(key = "sheet") { PageSection { CertificateCard(text) } }
        if (certificate.isRevoked) {
            item(key = "revoked") { PageSection { WindowText(stringResource(Res.string.certificates__page__revokedNote)) } }
        } else {
            item(key = "choices") { PageSection { PrintChoices(certificate, language) { language = it } } }
            item(key = "buttons") {
                PageSection(top = GhemotocSpace.section) { PrintAndShare(text, certificate) }
            }
        }
    }
}

/** The words of the certificate, as they print. */
@Composable
private fun CertificateCard(text: CertificateText) = ContentCard(color = GhemotocTokens.colors.cardLilac, gap = GhemotocSpace.medium) {
    val colour = GhemotocTokens.colors.onCard
    CardLine(text.kicker, GhemotocText.meta, colour)
    CardLine(text.name, GhemotocText.titleMessage, colour, Modifier.semantics { heading() })
    val sentence = buildAnnotatedString {
        sentenceParts(text.sentence).forEach { part ->
            if (part.isBold) withStyle(SpanStyle(fontWeight = FontWeight.SemiBold)) { append(part.words) } else append(part.words)
        }
    }
    Text(sentence, Modifier.fillMaxWidth(), style = GhemotocText.body.inLanguage(text.language.code).centered(), color = colour)
    text.teacher?.let { (name, school) -> CardLine(metaLine(name, school), GhemotocText.meta, colour) }
    // "Issued by ghemotoc": a signature has the name on top, a line of words has it last.
    CardLine("${text.issuer.second} ${text.issuer.first}", GhemotocText.meta, colour)
    CardLine(text.issued, GhemotocText.meta, colour)
    CardLine(text.check, GhemotocText.meta, colour)
}

/** One line in the middle of the card. */
@Composable
private fun CardLine(words: String, style: TextStyle, colour: Color, modifier: Modifier = Modifier) =
    FactsText(words, modifier.fillMaxWidth(), style = style.centered(), color = colour)

/** The language, and the name, which changes on Edit profile. */
@Composable
private fun PrintChoices(certificate: CertificateAnswer, language: CertificateLanguage, onLanguage: (CertificateLanguage) -> Unit) {
    val navigator = LocalAppNavigator.current
    // Each language under its own name, so that it is found by those who read only that one.
    val choices = CertificateLanguage.entries.map { PickChoice(it, languageName(it.code, it.code).replaceFirstChar(Char::uppercase)) }
    Column {
        PickRow(stringResource(Res.string.certificates__page__languageLabel), choices, language, onLanguage)
        LastRow {
            SettingRow(
                stringResource(Res.string.certificates__name__label),
                { navigator.open(AppRoute.SettingsPart(SettingsPage.EditProfile)) },
                value = certificate.penName,
            )
        }
        HintLine(stringResource(Res.string.certificates__name__rule))
    }
}

/** Print or save as PDF, and Share: a sentence with the address where anyone checks it. */
@Composable
private fun PrintAndShare(text: CertificateText, certificate: CertificateAnswer) {
    val print = rememberPrintPage()
    val share = rememberShareText()
    val sentence = sentenceParts(text.sentence).joinToString("") { it.words }
    ButtonGroup {
        MainButton(
            stringResource(Res.string.certificates__page__print),
            { print(certificateHtml(text, certificate.lookColour), programmeIn(certificate, text.language)) },
        )
        QuietButton(
            stringResource(Res.string.appClasses__shareCertificate),
            { share("${text.name} $sentence\n${checkAddress(certificate.code)}") },
        )
    }
}
