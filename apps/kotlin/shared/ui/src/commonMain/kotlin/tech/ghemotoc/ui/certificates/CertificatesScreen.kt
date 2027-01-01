/*
 * The member's certificates (S1-E16-25; board G15).
 * Who calls it: RouteScreen, for the route Certificates: from the Profile tab and a class's menu.
 * What it calls next: CertificateRepository; one certificate's page; the website to check a code.
 */
package tech.ghemotoc.ui.certificates

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.classes.resultWord
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__certificatesNote
import tech.ghemotoc.ui.resources.appClasses__noCertificates
import tech.ghemotoc.ui.resources.certificates__my__checkLink
import tech.ghemotoc.ui.resources.certificates__my__code
import tech.ghemotoc.ui.resources.certificates__my__contestPlace
import tech.ghemotoc.ui.resources.certificates__my__howGiven
import tech.ghemotoc.ui.resources.certificates__my__revoked
import tech.ghemotoc.ui.resources.certificates__my__title
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Where anyone checks a certificate's code. */
private const val CHECK_PAGE = "/verify"

/** The page. */
@Composable
fun CertificatesScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val loader = viewModel(key = "certificates") { CertificatesViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.certificates__my__title)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, loader::tryAgain, { RowsSkeleton() }, { JoinOrLogIn() }) { certificates ->
            if (certificates.isEmpty()) {
                StartPage {
                    StartMessage(stringResource(Res.string.appClasses__noCertificates), givenBy(), tile = GhemotocIcons.Profile) { ButtonGroup { CheckButton() } }
                }
            } else {
                CertificateList(certificates) { navigator.open(AppRoute.Certificate(it.id)) }
            }
        }
    }
}

/** "Teachers and Ghemotoc contests give them for programmes and contests." */
@Composable
private fun givenBy(): String = stringResource(Res.string.certificates__my__howGiven, GhemotocBrand.productName)

/** The certificates, then the way to check one. */
@Composable
private fun CertificateList(certificates: List<CertificateAnswer>, onOpen: (CertificateAnswer) -> Unit) = PageList {
    item(key = "note") {
        PageSection(top = GhemotocSpace.tiny) { CenteredHint(stringResource(Res.string.appClasses__certificatesNote)) }
    }
    pageRows(certificates, key = { it.id }) { CertificateRow(it) { onOpen(it) } }
    item(key = "check") { PageSection(top = GhemotocSpace.section) { ButtonGroup { CheckButton() } } }
}

@Composable
private fun CheckButton() {
    val openSite = openSitePage()
    QuietButton(stringResource(Res.string.certificates__my__checkLink), { openSite(CHECK_PAGE) })
}

/** What it was for, the result, where and when, and its code. */
@Composable
private fun CertificateRow(certificate: CertificateAnswer, onOpen: () -> Unit) {
    val place = if (certificate.isContest) {
        stringResource(Res.string.certificates__my__contestPlace, GhemotocBrand.productName)
    } else {
        certificate.className
    }
    val facts = metaLine(
        if (certificate.isRevoked) stringResource(Res.string.certificates__my__revoked) else null,
        stringResource(resultWord(certificate.result)),
        place,
        Instant.parseOrNull(certificate.signedAt)?.let { longDate(it) },
    )
    val code = stringResource(Res.string.certificates__my__code, certificate.code)
    RowTo(AppRoute.Certificate(certificate.id)) {
        ListRow(programmeIn(certificate, interfaceCertificateLanguage()), "$facts\n$code", titleLook(), onOpen)
    }
}
