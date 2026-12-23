/*
 * Edit profile: the names, the headline, the website and the bio (APPS-ME-1; board J01).
 * Who calls it: SettingsPartScreen, from the Profile tab and Settings.
 * What it calls next: EditProfileViewModel.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.LONGEST_BIO
import tech.ghemotoc.data.LONGEST_HEADLINE
import tech.ghemotoc.data.NameOutcome
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.LabelledField
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.PushedPage
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__handle__label
import tech.ghemotoc.ui.resources.account__handle__outcomes__invisible_characters
import tech.ghemotoc.ui.resources.account__handle__outcomes__looks_like_staff
import tech.ghemotoc.ui.resources.account__handle__outcomes__not_allowed
import tech.ghemotoc.ui.resources.account__handle__outcomes__reserved
import tech.ghemotoc.ui.resources.account__handle__outcomes__spaces
import tech.ghemotoc.ui.resources.account__handle__outcomes__taken
import tech.ghemotoc.ui.resources.account__handle__outcomes__too_long
import tech.ghemotoc.ui.resources.account__handle__outcomes__too_short
import tech.ghemotoc.ui.resources.account__handle__outcomes__too_soon
import tech.ghemotoc.ui.resources.account__penName__label
import tech.ghemotoc.ui.resources.account__penName__outcomes__invisible_characters
import tech.ghemotoc.ui.resources.account__penName__outcomes__looks_like_staff
import tech.ghemotoc.ui.resources.account__penName__outcomes__not_allowed
import tech.ghemotoc.ui.resources.account__penName__outcomes__too_long
import tech.ghemotoc.ui.resources.account__penName__outcomes__too_soon
import tech.ghemotoc.ui.resources.account__settings__penNameHint
import tech.ghemotoc.ui.resources.account__settings__save
import tech.ghemotoc.ui.resources.account__settings__saving
import tech.ghemotoc.ui.resources.account__settings__usernameHint
import tech.ghemotoc.ui.resources.appProfile__backToEditing
import tech.ghemotoc.ui.resources.appProfile__contactDetailsQuestion
import tech.ghemotoc.ui.resources.appProfile__notEverythingSaved
import tech.ghemotoc.ui.resources.appProfile__saveAnyway
import tech.ghemotoc.ui.resources.common__nav__editProfile
import tech.ghemotoc.ui.resources.people__settings__bioCount
import tech.ghemotoc.ui.resources.people__settings__bioLabel
import tech.ghemotoc.ui.resources.people__settings__bioReadOnly
import tech.ghemotoc.ui.resources.people__settings__bioTooLong
import tech.ghemotoc.ui.resources.people__settings__headlineHint
import tech.ghemotoc.ui.resources.people__settings__headlineLabel
import tech.ghemotoc.ui.resources.people__settings__headlineTooLong
import tech.ghemotoc.ui.resources.people__settings__websiteHint
import tech.ghemotoc.ui.resources.people__settings__websiteInvalid
import tech.ghemotoc.ui.resources.people__settings__websiteLabel
import tech.ghemotoc.ui.resources.privacy__personalDetails__explain
import tech.ghemotoc.ui.resources.privacy__settings__saveFailed
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageHeading
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

private const val BIO_LINES = 4

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun EditProfileScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "edit-profile") { EditProfileViewModel(backend) }.model
    val content by model.loader.state.collectAsStateWithLifecycle()
    val form by model.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.common__nav__editProfile)
    LaunchedEffect(form.isClosed) { if (form.isClosed) navigator.back() }
    PushedPage(modifier) {
        Column(
            Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(top = 16.dp, bottom = 32.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.weight(1f)) { PageHeading(title) }
                if (content is ScreenState.Ready) SaveButton(form.isBusy, model::save)
            }
            LibraryPage(
                content,
                title,
                model.loader::tryAgain,
                { SettingsSkeleton() },
                signedOut = { JoinOrLogIn() },
            ) { ProfileFields(it, form, model) }
        }
    }
    if (form.isAsking) ContactDetailsQuestion(model::saveAnyway, model::backToEditing)
}

/** Save, beside the title so the keyboard never hides it. */
@Composable
private fun SaveButton(isBusy: Boolean, onSave: () -> Unit) {
    val words = if (isBusy) Res.string.account__settings__saving else Res.string.account__settings__save
    // While a save is on its way another press does nothing, as the model checks.
    LinkButton(stringResource(words), onSave)
}

/** The five fields. */
@Composable
private fun ProfileFields(content: EditProfileContent, form: EditProfileState, model: EditProfileModel) {
    val words = form.typed ?: content.saved
    val problems = form.problems
    val focus = remember { FieldFocus() }
    LaunchedEffect(problems) { focus.firstWrong(problems)?.requestFocus() }
    Column(verticalArrangement = Arrangement.spacedBy(20.dp)) {
        pageProblem(problems)?.let { ProblemLine(stringResource(it)) }
        NameFields(words, content, problems, focus, model)
        LabelledField(
            stringResource(Res.string.people__settings__headlineLabel),
            words.headline,
            { typed -> model.type { it.copy(headline = typed) } },
            fieldModifier = Modifier.focusRequester(focus.headline),
            problem = stringResource(Res.string.people__settings__headlineTooLong, LONGEST_HEADLINE)
                .takeIf { problems.isHeadlineTooLong },
            hint = stringResource(Res.string.people__settings__headlineHint, LONGEST_HEADLINE),
        )
        LabelledField(
            stringResource(Res.string.people__settings__websiteLabel),
            words.website,
            { typed -> model.type { it.copy(website = typed) } },
            fieldModifier = Modifier.focusRequester(focus.website),
            typing = FieldTyping(
                KeyboardOptions(KeyboardCapitalization.None, autoCorrectEnabled = false, KeyboardType.Uri),
            ),
            problem = stringResource(Res.string.people__settings__websiteInvalid).takeIf { problems.isWebsiteWrong },
            hint = stringResource(Res.string.people__settings__websiteHint),
        )
        LabelledField(
            stringResource(Res.string.people__settings__bioLabel),
            words.bio,
            { typed -> model.type { it.copy(bio = typed) } },
            fieldModifier = Modifier.focusRequester(focus.bio),
            problem = stringResource(Res.string.people__settings__bioTooLong, LONGEST_BIO)
                .takeIf { problems.isBioTooLong },
            hint = stringResource(Res.string.people__settings__bioCount, words.bio.length, LONGEST_BIO),
            minLines = BIO_LINES,
        )
    }
}

/** The pen name and the username, with how often each may change. */
@Composable
private fun NameFields(
    words: ProfileWords,
    content: EditProfileContent,
    problems: ProfileProblems,
    focus: FieldFocus,
    model: EditProfileModel,
) {
    val days = content.changeDays
    LabelledField(
        stringResource(Res.string.account__penName__label),
        words.penName,
        { typed -> model.type { it.copy(penName = typed) } },
        fieldModifier = Modifier.focusRequester(focus.penName),
        problem = problems.penName?.let { stringResource(penNameProblem(it), days.penName) },
        hint = stringResource(Res.string.account__settings__penNameHint, days.penName),
    )
    LabelledField(
        stringResource(Res.string.account__handle__label),
        words.handle,
        { typed -> model.type { it.copy(handle = typed) } },
        fieldModifier = Modifier.focusRequester(focus.handle),
        typing = FieldTyping(KeyboardOptions(KeyboardCapitalization.None, autoCorrectEnabled = false)),
        problem = problems.handle?.let { stringResource(handleProblem(it), days.handle) },
        hint = stringResource(Res.string.account__settings__usernameHint, days.handle),
    )
}

/** One focus handle for each field, in the order they stand on the page. */
private class FieldFocus {
    val penName = FocusRequester()
    val handle = FocusRequester()
    val headline = FocusRequester()
    val website = FocusRequester()
    val bio = FocusRequester()

    /** The first field with something to fix, or null. */
    fun firstWrong(problems: ProfileProblems): FocusRequester? = when {
        problems.penName != null -> penName
        problems.handle != null -> handle
        problems.isHeadlineTooLong -> headline
        problems.isWebsiteWrong -> website
        problems.isBioTooLong -> bio
        else -> null
    }
}

/** The line above the fields, or null while nothing went wrong. */
private fun pageProblem(problems: ProfileProblems): StringResource? = when {
    problems.isReadOnly -> Res.string.people__settings__bioReadOnly
    problems.hasFailed -> Res.string.privacy__settings__saveFailed
    problems.any -> Res.string.appProfile__notEverythingSaved
    else -> null
}

/** Why a username wasn't saved. Each may be given the number of days; only one uses it. */
private fun handleProblem(outcome: NameOutcome): StringResource = when (outcome) {
    NameOutcome.TooShort -> Res.string.account__handle__outcomes__too_short
    NameOutcome.TooLong -> Res.string.account__handle__outcomes__too_long
    NameOutcome.InvisibleCharacters -> Res.string.account__handle__outcomes__invisible_characters
    NameOutcome.Spaces -> Res.string.account__handle__outcomes__spaces
    NameOutcome.LooksOfficial -> Res.string.account__handle__outcomes__looks_like_staff
    NameOutcome.Reserved -> Res.string.account__handle__outcomes__reserved
    NameOutcome.Taken -> Res.string.account__handle__outcomes__taken
    NameOutcome.TooSoon -> Res.string.account__handle__outcomes__too_soon
    NameOutcome.Ok, NameOutcome.NotAllowed -> Res.string.account__handle__outcomes__not_allowed
}

/** Why a pen name wasn't saved. */
private fun penNameProblem(outcome: NameOutcome): StringResource = when (outcome) {
    NameOutcome.TooLong -> Res.string.account__penName__outcomes__too_long
    NameOutcome.InvisibleCharacters -> Res.string.account__penName__outcomes__invisible_characters
    NameOutcome.LooksOfficial -> Res.string.account__penName__outcomes__looks_like_staff
    NameOutcome.TooSoon -> Res.string.account__penName__outcomes__too_soon
    else -> Res.string.account__penName__outcomes__not_allowed
}

/** Asks before a phone number, an address or a school goes on a public profile. */
@Composable
private fun ContactDetailsQuestion(onSave: () -> Unit, onChange: () -> Unit) {
    val colors = GhemotocTokens.colors
    AlertDialog(
        onDismissRequest = onChange,
        // The safe answer is the main one.
        confirmButton = { MainButton(stringResource(Res.string.appProfile__backToEditing), onChange) },
        dismissButton = { QuietButton(stringResource(Res.string.appProfile__saveAnyway), onSave) },
        title = {
            Text(
                stringResource(Res.string.appProfile__contactDetailsQuestion),
                style = MaterialTheme.typography.headlineSmall,
            )
        },
        text = {
            Text(
                stringResource(Res.string.privacy__personalDetails__explain),
                style = MaterialTheme.typography.bodyMedium,
            )
        },
        shape = RoundedCornerShape(GhemotocRadii.dialog),
        containerColor = colors.surfaceDialog,
        titleContentColor = colors.heading,
        textContentColor = colors.body,
    )
}
