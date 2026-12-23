/*
 * Pictures and music or video cards inside a chapter (APPS-HUB-3; the website's S1-E3-09 and
 * S1-E3-10).
 * Who calls it: ChapterText.
 * What it calls next: the service's own page or app for a card. Nothing loads from the service
 * before the reader taps, so it learns nothing about who reads (CLAUDE.md rule 7).
 *
 * A picture shows its description for now: the shared data layer has no way to load it yet.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.EmbedStateAnswer
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__embed__cookies
import tech.ghemotoc.ui.resources.reading__embed__notLoaded
import tech.ghemotoc.ui.resources.reading__embed__removed
import tech.ghemotoc.ui.resources.sharedLink__linkPreview__picture
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The state of a picture or card that everyone may see. */
private const val SHOWN = "visible"

/** The state of one moderators took down. */
private const val REMOVED = "removed"

/** A service a card can come from: its name and whether it plays music. */
private enum class CardService(val key: String, val shownName: String, val isMusic: Boolean) {
    YOUTUBE("youtube", "YouTube", false),
    VIMEO("vimeo", "Vimeo", false),
    LOOM("loom", "Loom", false),
    SPOTIFY("spotify", "Spotify", true),
    APPLE_MUSIC("apple_music", "Apple Music", true),
}

/**
 * The page of a card's music or video (the website's sourceUrlFor() in src/lib/embed-links.ts).
 *
 * @return the address, or null for a service this version doesn't know.
 */
fun cardAddress(serviceKey: String?, mediaPath: String?): String? {
    if (mediaPath.isNullOrEmpty()) return null
    val path = mediaPath.substringBefore("?")
    return when (CardService.entries.firstOrNull { it.key == serviceKey }) {
        CardService.YOUTUBE -> "https://www.youtube.com/watch?v=$mediaPath"
        // Vimeo keeps a private video's second code after "?h=".
        CardService.VIMEO -> mediaPath.substringAfter("?h=", "").let { code ->
            if (code.isEmpty()) "https://vimeo.com/$path" else "https://vimeo.com/$path/$code"
        }
        CardService.LOOM -> "https://www.loom.com/share/$mediaPath"
        CardService.SPOTIFY -> "https://open.spotify.com/$mediaPath"
        CardService.APPLE_MUSIC -> "https://music.apple.com/$mediaPath"
        null -> null
    }
}

/** A picture's description, or word that moderators took it down. */
@Composable
internal fun PictureView(picture: ChapterPart.Picture, state: PictureStateAnswer?) {
    val words = when {
        state?.state == REMOVED -> stringResource(Res.string.reading__embed__removed)
        // A picture still being checked, or with no description, has nothing to say to a reader.
        picture.description.isBlank() -> return
        else -> stringResource(Res.string.sharedLink__linkPreview__picture, picture.description)
    }
    MediaBox(GhemotocIcons.Picture, words, detail = null)
}

/** A card that opens the service's page. */
@Composable
internal fun CardView(card: ChapterPart.Card, state: EmbedStateAnswer?) {
    val browser = LocalUriHandler.current
    val service = CardService.entries.firstOrNull { it.key == state?.service }
    val address = cardAddress(state?.service, state?.mediaPath)
    when {
        state?.state == REMOVED -> MediaBox(GhemotocIcons.Video, stringResource(Res.string.reading__embed__removed), null)
        state?.state != SHOWN || service == null || address == null ->
            MediaBox(GhemotocIcons.Video, stringResource(Res.string.reading__embed__notLoaded), null)
        else -> MediaBox(
            if (service.isMusic) GhemotocIcons.Music else GhemotocIcons.Video,
            state.title ?: card.title,
            stringResource(Res.string.reading__embed__cookies, service.shownName),
        ) { browser.openUri(address) }
    }
}

/** A quiet box with an icon; it is a button only when it opens something. */
@Composable
private fun MediaBox(icon: ImageVector, words: String, detail: String?, onOpen: (() -> Unit)? = null) {
    val shape = RoundedCornerShape(GhemotocRadii.card)
    val tap = if (onOpen == null) Modifier else Modifier.clickable(role = Role.Button, onClick = onOpen)
    Row(
        Modifier.fillMaxWidth().clip(shape).background(GhemotocTokens.colors.surfaceBox).then(tap)
            .heightIn(min = 56.dp).padding(16.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(icon, null, Modifier.size(24.dp), tint = GhemotocTokens.colors.heading)
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(words, style = MaterialTheme.typography.bodyMedium, color = GhemotocTokens.colors.body)
            if (detail != null) {
                Text(detail, style = MaterialTheme.typography.bodySmall, color = GhemotocTokens.colors.meta)
            }
        }
    }
}
