/*
 * The circle with a person's initials (APPS-ME-1; the website's ProfileAvatar and beadColours.ts).
 * Who calls it: the Profile tab, Edit profile and a writer's page.
 * What it calls next: nothing. The drawn faces of the website come later and go on top of it.
 *
 * Change beadColours.ts first, then here: the seven colours are the website's, in its order, so
 * a person has the same circle everywhere.
 */
package tech.ghemotoc.ui.profile

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.covers.firstLetter

/** How big the letters are beside the circle. */
private const val LETTERS_SHARE = 0.36f

/** Light and dark letters. */
private val PaperLetters = Color(0xFFFAF8F5)
private val InkLetters = Color(0xFF26142E)

/**
 * A circle colour with letters that read on it.
 *
 * @property key the name the database stores.
 */
enum class CircleColour(val key: String, val circle: Color, val letters: Color) {
    Plum("plum", Color(0xFF481C5F), PaperLetters),
    Violet("violet", Color(0xFF672786), PaperLetters),
    Gold("gold", Color(0xFFE6C24C), InkLetters),
    Lilac("lilac", Color(0xFFE9DDF0), InkLetters),
    Blush("blush", Color(0xFFF6D3DC), InkLetters),
    Sky("sky", Color(0xFFD7E6F2), InkLetters),
    Sage("sage", Color(0xFFC9D8BF), InkLetters),
}

/** The person's own colour, or one that always comes out the same for a username. */
fun circleColourFor(handle: String, stored: String?): CircleColour =
    CircleColour.entries.firstOrNull { it.key == stored }
        ?: CircleColour.entries[handle.lowercase().sumOf { it.code } % CircleColour.entries.size]

/** The first letters of the first two words, in capitals. */
fun initialsOf(name: String): String =
    name.trim().split(Regex("\\s+")).take(2).joinToString("") { firstLetter(it) }.uppercase()

/**
 * The circle. Decoration: the name always stands beside it, so screen readers skip it.
 *
 * @param size its width. The letters grow with it, not with the phone's text size, so they never
 *   leave the circle.
 */
@Composable
fun PersonCircle(name: String, handle: String, storedColour: String?, size: Dp) {
    val colour = circleColourFor(handle, storedColour)
    val letterSize = with(LocalDensity.current) { (size * LETTERS_SHARE).toSp() }
    Box(
        Modifier.size(size).background(colour.circle, CircleShape).clearAndSetSemantics { },
        contentAlignment = Alignment.Center,
    ) {
        val style: TextStyle = MaterialTheme.typography.labelLarge
        Text(
            initialsOf(name),
            style = style.copy(fontSize = letterSize, lineHeight = letterSize),
            color = colour.letters,
        )
    }
}
