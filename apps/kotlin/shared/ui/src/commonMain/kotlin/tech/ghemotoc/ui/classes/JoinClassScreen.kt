/*
 * Join a class: the field for the code, then the class it opens (S1-E16-25; boards G01 and G02).
 * Who calls it: RouteScreen, for the route JoinClass: from Together, or from the link in a
 * teacher's message or QR code.
 * What it calls next: JoinClassLoader; the class's page after joining; the website for a teacher.
 */
package tech.ghemotoc.ui.classes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MessagePage
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SmallLine
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WebsiteWindow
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
import tech.ghemotoc.ui.signin.OtherWay
import tech.ghemotoc.ui.signin.PageText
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
    val invite = state.invite
    when {
        joined != null -> MessagePage(stringResource(Res.string.spaces__joinClass__joinedWaiting), modifier)
        invite != null -> InvitePage(invite, state, signIn, model.joining, modifier)
        else -> CodePage(typed, state, model.joining, { typed = it }, { isTeacherOpen = true }, modifier)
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
    modifier: Modifier,
) = FormPage(
    stringResource(Res.string.spaces__joinClass__title),
    modifier,
    line = stringResource(Res.string.appClasses__typeCode),
) {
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
    SmallLine(stringResource(Res.string.spaces__joinClass__notePrivate))
    OtherWay(
        stringResource(Res.string.spaces__joinClass__teacherBoxTitle),
        stringResource(Res.string.spaces__joinClass__teacherBoxLink),
        onTeacher,
    )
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

/** The class's name, Join the class, and under it what the class sees of a pupil. */
@Composable
private fun InvitePage(invite: InvitedClass, state: JoiningClass, signIn: SignInState, joining: JoinClassLoader, modifier: Modifier) {
    val navigator = LocalAppNavigator.current
    MessagePage(
        stringResource(Res.string.appClasses__invited, invite.name),
        modifier,
        line = stringResource(Res.string.spaces__joinClass__invitedBody),
    ) {
        state.joinProblem?.let { ProblemLine(stringResource(it.words)) }
        ButtonGroup {
            if (signIn == SignInState.SignedOut) {
                MainButton(stringResource(Res.string.spaces__joinClass__logIn), { navigator.open(AppRoute.LogIn) })
            } else {
                MainButton(stringResource(Res.string.spaces__joinClass__join), joining::join, isResting = state.isBusy)
            }
            QuietButton(stringResource(Res.string.spaces__joinClass__notNow), joining::notNow)
        }
        WhatTheClassSees()
    }
}

/** What others in the class can see, before somebody joins it. */
@Composable
private fun WhatTheClassSees() = Column(Modifier.padding(top = GhemotocSpace.small), Arrangement.spacedBy(GhemotocSpace.tiny)) {
    Text(
        stringResource(Res.string.spaces__joinClass__seenTitle),
        Modifier.semantics { heading() },
        style = GhemotocText.body.copy(fontWeight = FontWeight.SemiBold),
        color = GhemotocTokens.colors.heading,
    )
    PageText(stringResource(Res.string.spaces__joinClass__seenBody))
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
