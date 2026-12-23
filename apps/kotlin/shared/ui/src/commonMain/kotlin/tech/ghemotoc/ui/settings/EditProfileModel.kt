/*
 * What Edit profile remembers and does (APPS-ME-1; board J01).
 * Who calls it: EditProfileViewModel.
 * What it calls next: MyProfileRepository, and findPersonalDetails() before public words go out.
 */
package tech.ghemotoc.ui.settings

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.rules.findPersonalDetails
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.LONGEST_BIO
import tech.ghemotoc.data.LONGEST_HEADLINE
import tech.ghemotoc.data.MemberSettingsRepository
import tech.ghemotoc.data.MyProfileRepository
import tech.ghemotoc.data.NameChangeDays
import tech.ghemotoc.data.NameOutcome
import tech.ghemotoc.data.OwnProfile
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.library.LibraryPageLoader

/** The five fields. */
data class ProfileWords(
    val handle: String = "",
    val penName: String = "",
    val headline: String = "",
    val website: String = "",
    val bio: String = "",
) {
    /** Without the spaces around each field, as the database keeps them. */
    fun tidied(): ProfileWords =
        ProfileWords(handle.trim(), penName.trim(), headline.trim(), website.trim(), bio.trim())
}

/** The fields filled with what is saved. */
private fun OwnProfile.toWords(): ProfileWords = ProfileWords(
    handle = handle.orEmpty(),
    penName = penName.orEmpty(),
    headline = headline.orEmpty(),
    website = websiteUrl.orEmpty(),
    bio = bio.orEmpty(),
)

/**
 * What the page needs before it can be edited.
 *
 * @property saved the words the database holds.
 * @property asksAboutDetails whether contact details are asked about before they are saved.
 */
data class EditProfileContent(
    val saved: ProfileWords,
    val changeDays: NameChangeDays,
    val asksAboutDetails: Boolean,
)

/** What is wrong with each field; a null or false field is fine. */
data class ProfileProblems(
    val handle: NameOutcome? = null,
    val penName: NameOutcome? = null,
    val isHeadlineTooLong: Boolean = false,
    val isWebsiteWrong: Boolean = false,
    val isBioTooLong: Boolean = false,
    /** The account can only read for now (an age check or a parent's yes is missing). */
    val isReadOnly: Boolean = false,
    /** A call failed; what was typed is still there to send again. */
    val hasFailed: Boolean = false,
) {
    val any: Boolean get() = this != ProfileProblems()
}

/**
 * What the page is doing.
 *
 * @property typed what the member typed, or null while the fields are as saved.
 * @property isAsking true while "Looks like contact details" waits for an answer.
 * @property isClosed true once the page has nothing left to do.
 */
data class EditProfileState(
    val typed: ProfileWords? = null,
    val problems: ProfileProblems = ProfileProblems(),
    val isAsking: Boolean = false,
    val isBusy: Boolean = false,
    val isClosed: Boolean = false,
)

/** The Edit profile page. */
class EditProfileModel(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val profiles: MyProfileRepository,
    settings: MemberSettingsRepository,
) {
    private val current = MutableStateFlow(EditProfileState())

    /** Loads what is saved. */
    val loader = LibraryPageLoader(scope, signInState) {
        profiles.own().map { own ->
            // Asking once too often is safer than letting a phone number out unasked.
            val privacy = (settings.privacy() as? DataResult.Success)?.value
            EditProfileContent(own.toWords(), profiles.nameChangeDays(), privacy?.checksPersonalDetails ?: true)
        }
    }

    /** What the page is doing. */
    val state: StateFlow<EditProfileState> = current.asStateFlow()

    /** The member types; [change] gives the fields with the new words. */
    fun type(change: (ProfileWords) -> ProfileWords) {
        val saved = loader.content?.saved ?: return
        current.update { form ->
            form.copy(typed = change(form.typed ?: saved), problems = ProfileProblems(), isAsking = false)
        }
    }

    /** Save. */
    fun save() = send(mayHoldDetails = true)

    /** Save anyway, after the question about contact details. */
    fun saveAnyway() = send(mayHoldDetails = false)

    /** Change it: back to the fields. */
    fun backToEditing() = current.update { it.copy(isAsking = false) }

    /** Checks the fields, asks about contact details, then saves what changed. */
    private fun send(mayHoldDetails: Boolean) {
        val content = loader.content ?: return
        val form = current.value
        if (form.isBusy) return
        val saved = content.saved
        val words = (form.typed ?: saved).tidied()
        // Step 1: lengths, which need no answer from the database.
        val problems = ProfileProblems(
            isHeadlineTooLong = words.headline.length > LONGEST_HEADLINE,
            isBioTooLong = words.bio.length > LONGEST_BIO,
        )
        if (problems.any) {
            current.update { it.copy(problems = problems, isAsking = false) }
            return
        }
        // Step 2: new public words that look like a phone number or a school are asked about first.
        if (mayHoldDetails && content.asksAboutDetails && holdsDetails(words, saved)) {
            current.update { it.copy(isAsking = true, problems = ProfileProblems()) }
            return
        }
        // Step 3: send what changed.
        current.update { it.copy(isBusy = true, isAsking = false, problems = ProfileProblems()) }
        scope.launch {
            val found = saveChanges(words)
            current.update { it.copy(isBusy = false, problems = found, isClosed = !found.any) }
        }
    }

    /** True when a changed headline or bio looks like it holds contact details. */
    private fun holdsDetails(words: ProfileWords, saved: ProfileWords): Boolean {
        val isNewHeadline = words.headline != saved.headline
        val isNewBio = words.bio != saved.bio
        return (isNewHeadline && findPersonalDetails(words.headline).isNotEmpty()) ||
            (isNewBio && findPersonalDetails(words.bio).isNotEmpty())
    }

    /** The words the database holds now. */
    private val savedNow: ProfileWords get() = loader.content?.saved ?: ProfileWords()

    /**
     * Sends each changed field. One that is refused doesn't stop the others, and one that saved is
     * remembered as saved, so pressing Save again sends only what is left. Names come last: they
     * change once every 30 days, so they go only once the rest is in.
     */
    private suspend fun saveChanges(words: ProfileWords): ProfileProblems {
        var problems = ProfileProblems()
        if (words.headline != savedNow.headline || words.website != savedNow.website) {
            problems = problems.with(profiles.setHeadlineAndWebsite(words.headline, words.website)) {
                it.copy(isWebsiteWrong = true)
            }
            if (!problems.any) remember { it.copy(headline = words.headline, website = words.website) }
        }
        if (words.bio != savedNow.bio) {
            val answer = profiles.setBio(words.bio)
            problems = problems.with(answer) { it.copy(isBioTooLong = true) }
            if (answer is DataResult.Success) remember { it.copy(bio = words.bio) }
        }
        if (problems.any) return problems
        return saveNames(words)
    }

    /** Sends the pen name, then the username. */
    private suspend fun saveNames(words: ProfileWords): ProfileProblems {
        var problems = ProfileProblems()
        if (words.penName != savedNow.penName) {
            problems = problems.withName(
                profiles.setPenName(words.penName),
                whenSaved = { it.copy(penName = words.penName) },
                whenRefused = { found, outcome -> found.copy(penName = outcome) },
            )
        }
        if (words.handle != savedNow.handle) {
            problems = problems.withName(
                profiles.setHandle(words.handle),
                whenSaved = { it.copy(handle = words.handle) },
                whenRefused = { found, outcome -> found.copy(handle = outcome) },
            )
        }
        return problems
    }

    /** Remembers a name that saved, or adds why it didn't. */
    private fun ProfileProblems.withName(
        answer: DataResult<NameOutcome>,
        whenSaved: (ProfileWords) -> ProfileWords,
        whenRefused: (ProfileProblems, NameOutcome) -> ProfileProblems,
    ): ProfileProblems = when (answer) {
        is DataResult.Failure -> with(answer) { it.copy(hasFailed = true) }
        is DataResult.Success ->
            if (answer.value == NameOutcome.Ok) {
                remember(whenSaved)
                this
            } else {
                whenRefused(this, answer.value)
            }
    }

    /** Notes a field as saved. */
    private fun remember(change: (ProfileWords) -> ProfileWords) =
        loader.update { it.copy(saved = change(it.saved)) }

    /** Adds what [answer] says went wrong; [whenRefused] names the field the database turned down. */
    private fun ProfileProblems.with(
        answer: DataResult<*>,
        whenRefused: (ProfileProblems) -> ProfileProblems,
    ): ProfileProblems = when ((answer as? DataResult.Failure)?.problem) {
        null -> this
        DataProblem.Refused -> whenRefused(this)
        DataProblem.NotAllowed -> copy(isReadOnly = true)
        else -> copy(hasFailed = true)
    }
}
