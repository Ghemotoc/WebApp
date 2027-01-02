/*
 * The app's interface texts, with the ones the team changed on the website in their place (S1-E16-115).
 * Who calls it: every screen. It reads a text with these functions, never with Compose's own of the
 * same names; scripts/contracts/app-team-texts.test.ts fails on a direct import.
 * What it calls next: the texts FollowTeamTexts() put in [TeamWords], then the text built into the app.
 */
package tech.ghemotoc.ui.teamtexts

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.PluralStringResource
import org.jetbrains.compose.resources.ResourceEnvironment
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.getString as builtInString
import org.jetbrains.compose.resources.pluralStringResource as builtInPlural
import org.jetbrains.compose.resources.stringResource as builtInText

/** The changed texts on screen now, one set for the whole app. A screen that shows one draws it again when it changes. */
object TeamWords {
    /** The set for the interface language. */
    var shown: ChangedTexts by mutableStateOf(ChangedTexts())
}

/** The text of [resource]. */
@Composable
fun stringResource(resource: StringResource): String = TeamWords.shown.text(resource.key) ?: builtInText(resource)

/** The text of [resource] with its blanks filled by [formatArgs]. */
@Composable
fun stringResource(resource: StringResource, vararg formatArgs: Any): String =
    TeamWords.shown.text(resource.key, *formatArgs) ?: builtInText(resource, *formatArgs)

/** The text of [resource] for [quantity], with its blanks filled by [formatArgs]. */
@Composable
fun pluralStringResource(resource: PluralStringResource, quantity: Int, vararg formatArgs: Any): String =
    TeamWords.shown.plural(resource.key, quantity, *formatArgs) ?: builtInPlural(resource, quantity, *formatArgs)

/** [stringResource] outside a screen. */
suspend fun getString(resource: StringResource, vararg formatArgs: Any): String =
    TeamWords.shown.text(resource.key, *formatArgs)
        ?: if (formatArgs.isEmpty()) builtInString(resource) else builtInString(resource, *formatArgs)

/** [stringResource] for a file made away from the screen, in the language of [environment], the screen's own. */
suspend fun getString(environment: ResourceEnvironment, resource: StringResource, vararg formatArgs: Any): String =
    TeamWords.shown.text(resource.key, *formatArgs)
        ?: if (formatArgs.isEmpty()) builtInString(environment, resource) else builtInString(environment, resource, *formatArgs)
