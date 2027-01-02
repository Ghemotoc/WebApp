/*
 * Brings the texts the team changed on the website into the app, without a new version (S1-E16-115).
 * Who calls it: each root of the app, inside its backend: MainActivity on Android, hostedScreen() and
 * MenuFootViewController() on iPhone and iPad.
 * What it calls next: TeamTexts, which reads and keeps them, and TeamWords, where every text looks.
 */
package tech.ghemotoc.ui.teamtexts

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.lifecycle.compose.LifecycleResumeEffect
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.jetbrains.compose.resources.ExperimentalResourceApi
import tech.ghemotoc.data.TeamTexts
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.allPluralStringResources
import tech.ghemotoc.ui.resources.allStringResources
import tech.ghemotoc.ui.story.interfaceLanguage

/** Shows the texts kept last time at once, and asks for newer ones each time the app is opened. Nothing waits for them. */
@Composable
fun FollowTeamTexts() {
    val teamTexts = LocalGhemotocBackend.current.teamTexts
    val language = interfaceLanguage()
    val scope = rememberCoroutineScope()
    // Before the first page is drawn, so a changed text doesn't show its older words first.
    remember(teamTexts, language) {
        if (TeamWords.shown.language != language) {
            TeamWords.shown = ChangedTexts(language, teamTexts.kept(language, PLACEHOLDER_VERSION))
        }
    }
    LifecycleResumeEffect(teamTexts, language) {
        scope.launch { readTeamTexts(teamTexts, language) }
        onPauseOrDispose { }
    }
}

/** Reads the changed texts of [language], shows them and keeps them. Without an answer everything stays. */
suspend fun readTeamTexts(teamTexts: TeamTexts, language: String) {
    val texts = teamTexts.refresh(language, PLACEHOLDER_VERSION) { rows ->
        if (rows.isEmpty()) emptyMap() else withContext(Dispatchers.Default) { appTextsFrom(rows, ownTexts()) }
    } ?: return
    if (TeamWords.shown.language == language) TeamWords.shown = ChangedTexts(language, texts)
}

/** The names of the app's texts and of their blanks. Read only when the team changed something. */
@OptIn(ExperimentalResourceApi::class)
suspend fun ownTexts(): OwnTexts {
    val lines = Res.readBytes("files/text-placeholders.txt").decodeToString().lines()
    val blanks = lines.filter { it.isNotEmpty() }.associate { it.substringBefore('=') to it.substringAfter('=').split(',') }
    return OwnTexts(Res.allStringResources.keys, Res.allPluralStringResources.keys, blanks)
}
