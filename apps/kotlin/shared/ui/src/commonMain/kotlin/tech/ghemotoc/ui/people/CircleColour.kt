/*
 * The color a person picked for their circle, for a row that only knows the username
 * (S1-E16-17a; the website's PersonAvatar asks the same way).
 * Who calls it: PersonRow.
 * What it calls next: profile_avatar_look().
 */
package tech.ghemotoc.ui.people

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.ProfileAvatarLookRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.writer.WriterLookAnswer

/** Said when the color didn't come: the circle then takes one worked out from the username. */
private const val NO_COLOUR = ""

/** How [handle]'s circle looks. */
internal suspend fun DatabaseCalls.circleLook(handle: String): DataResult<WriterLookAnswer?> = call(
    ProfileAvatarLookRpc.NAME,
    ProfileAvatarLookRpc.Args(handle),
    ProfileAvatarLookRpc.Args.serializer(),
    WriterLookAnswer.serializer().nullable,
)

/**
 * The color's name.
 *
 * @return null while it is on its way, and an empty name when it didn't come.
 */
@Composable
internal fun circleColourOf(handle: String): String? {
    val calls = LocalGhemotocBackend.current.calls
    // Kept while the row scrolls out of sight and back, so it is asked for once.
    var colour by rememberSaveable(handle) { mutableStateOf<String?>(null) }
    LaunchedEffect(handle) {
        if (colour == null) colour = (calls.circleLook(handle) as? DataResult.Success)?.value?.initialsColour ?: NO_COLOUR
    }
    return colour
}
