/*
 * Join a class: the field for the code, then the class it opens (S1-E16-25; boards G01 and G02).
 * Who calls it: RouteScreen, for the route JoinClass: from Together, or from the link in a
 * teacher's message or QR code.
 * What it calls next: JoinClassLoader; the class's page after joining; the website for a teacher.
 */
package tech.ghemotoc.ui.classes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WebsiteWindow
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__codeExample
import tech.ghemotoc.ui.resources.appClasses__invited
import tech.ghemotoc.ui.resources.appClasses__madeOnWebsite
import tech.ghemotoc.ui.resources.appClasses__typeCode
import tech.ghemotoc.ui.resources.spaces__joinClass__check
import tech.ghemotoc.ui.resources.spaces__joinClass__code
import tech.ghemotoc.ui.resources.spaces__joinClass__codeEmpty
import tech.ghemotoc.ui.resources.spaces__joinClass__codeUnknown
import tech.ghemotoc.ui.resources.spaces__joinClass__ended
import tech.ghemotoc.ui.resources.spaces__joinClass__invitedBody
import tech.ghemotoc.ui.resources.spaces__joinClass__join
import tech.ghemotoc.ui.resources.spaces__joinClass__joinedWaiting
import tech.ghemotoc.ui.resources.spaces__joinClass__loadFailed
import tech.ghemotoc.ui.resources.spaces__joinClass__logIn
import tech.ghemotoc.ui.resources.spaces__joinClass__notNow
import tech.ghemotoc.ui.resources.spaces__joinClass__notePrivate
import tech.ghemotoc.ui.resources.spaces__joinClass__seenBody
import tech.ghemotoc.ui.resources.spaces__joinClass__seenTitle
import tech.ghemotoc.ui.resources.spaces__joinClass__teacherBoxLink
import tech.ghemotoc.ui.resources.spaces__joinClass__teacherBoxTitle
import tech.ghemotoc.ui.resources.spaces__joinClass__title
import tech.ghemotoc.ui.spaces.SpaceScreen
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param code the code of a link, looked up at once, or null. */
@Composable
fun JoinClassScreen(code: String?, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "join-class-$code") { JoinClassViewModel(backend, code) }
    val state by model.joining.state.collectAsStateWithLifecycle()
    val signIn by model.signIn.collectAsStateWithLifecycle(SignInState.Checking)
    var typed by rememberSaveable { mutableStateOf(code.orEmpty()) }
    var isTeacherOpen by rememberSaveable { mutableStateOf(false) }
    val joined = state.joined
    // The class takes the place of this page, so Back doesn't return to a code that was used.
    if (joined?.canRead == true) {
        SpaceScreen(joined.slug, modifier)
        return
    }
    ListPage(modifier, bar = { ScreenTopBar(stringResource(Res.string.spaces__joinClass__title)) }) {
        val invite = state.invite
        when {
            joined != null -> StartPage { StartMessage(stringResource(Res.string.spaces__joinClass__joinedWaiting)) }
            invite != null -> InvitePage(invite, state, signIn, model.joining)
            else -> CodePage(typed, state, model.joining, { typed = it }) { isTeacherOpen = true }
        }
    }
    if (isTeacherOpen) TeacherWindow { isTeacherOpen = false }
}

/** The field and its button, and the way for a teacher. */
@Composable
private fun CodePage(
    typed: String,
    state: JoiningClass,
    joining: JoinClassLoader,
    onType: (String) -> Unit,
    onTeacher: () -> Unit,
) = PageList {
    item(key = "code") {
        PageSection {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
                CenteredHint(stringResource(Res.string.appClasses__typeCode))
                TextField(
                    stringResource(Res.string.spaces__joinClass__code),
                    typed,
                    {
                        joining.typing()
                        onType(it)
                    },
                    typing = codeTyping { joining.find(typed) },
                    problem = state.codeProblem?.let { stringResource(wordsFor(it)) },
                    placeholder = stringResource(Res.string.appClasses__codeExample),
                )
                ButtonGroup {
                    MainButton(stringResource(Res.string.spaces__joinClass__check), { joining.find(typed) }, isResting = state.isBusy)
                }
                CenteredHint(stringResource(Res.string.spaces__joinClass__notePrivate))
            }
        }
    }
    item(key = "teacher") {
        PageSection(top = GhemotocSpace.section) {
            Column {
                SectionTitle(stringResource(Res.string.spaces__joinClass__teacherBoxTitle))
                LastRow { SettingRow(stringResource(Res.string.spaces__joinClass__teacherBoxLink), onTeacher) }
            }
        }
    }
}

/** Capitals, as codes are printed, and a "go" key that looks the code up. */
private fun codeTyping(onDone: () -> Unit) = FieldTyping(
    keyboard = KeyboardOptions(
        capitalization = KeyboardCapitalization.Characters,
        autoCorrectEnabled = false,
        imeAction = ImeAction.Go,
    ),
    onKeyboardDone = onDone,
)

/** Why a code opened nothing. */
private fun wordsFor(problem: CodeProblem): StringResource = when (problem) {
    CodeProblem.Empty -> Res.string.spaces__joinClass__codeEmpty
    CodeProblem.Unknown -> Res.string.spaces__joinClass__codeUnknown
    CodeProblem.Ended -> Res.string.spaces__joinClass__ended
    CodeProblem.NotLoaded -> Res.string.spaces__joinClass__loadFailed
}

/** The class's name, what it sees of a pupil, and Join the class. */
@Composable
private fun InvitePage(invite: InvitedClass, state: JoiningClass, signIn: SignInState, joining: JoinClassLoader) = StartPage {
    val navigator = LocalAppNavigator.current
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
        StartMessage(
            stringResource(Res.string.appClasses__invited, invite.name),
            stringResource(Res.string.spaces__joinClass__invitedBody),
            isWholePage = true,
        )
        ContentCard {
            Text(
                stringResource(Res.string.spaces__joinClass__seenTitle),
                Modifier.fillMaxWidth().semantics { heading() },
                style = GhemotocText.titleCard.centered(),
                color = GhemotocTokens.colors.heading,
            )
            WindowText(stringResource(Res.string.spaces__joinClass__seenBody))
        }
        state.joinProblem?.let { ProblemLine(stringResource(it.words)) }
        ButtonGroup {
            if (signIn == SignInState.SignedOut) {
                MainButton(stringResource(Res.string.spaces__joinClass__logIn), { navigator.open(AppRoute.LogIn) })
            } else {
                MainButton(stringResource(Res.string.spaces__joinClass__join), joining::join, isResting = state.isBusy)
            }
            QuietButton(stringResource(Res.string.spaces__joinClass__notNow), joining::notNow)
        }
    }
}

/** Where a class space is made on the website. */
private const val NEW_CLASS = "/spaces/new"

/** A class space is made on the website: opens it, or sends its address to another device. */
@Composable
private fun TeacherWindow(onClose: () -> Unit) = WebsiteWindow(
    stringResource(Res.string.spaces__joinClass__teacherBoxLink),
    stringResource(Res.string.appClasses__madeOnWebsite),
    NEW_CLASS,
    onClose,
)
