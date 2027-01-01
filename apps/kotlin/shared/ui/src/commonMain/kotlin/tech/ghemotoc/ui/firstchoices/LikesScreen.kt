/*
 * Settings › What you like: the county, what to read and write, and topics, saved together
 * (S1-E16-37; on the website LikesSettingsSection.tsx, story S1-E2-06).
 * Who calls it: SettingsPartScreen.
 * What it calls next: FirstChoicesModel.saveAll().
 */
package tech.ghemotoc.ui.firstchoices

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SmallLine
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__onboarding__saveFailed
import tech.ghemotoc.ui.resources.account__onboarding__saving
import tech.ghemotoc.ui.resources.account__onboarding__settings__heading
import tech.ghemotoc.ui.resources.account__onboarding__settings__save
import tech.ghemotoc.ui.resources.account__onboarding__settings__saved
import tech.ghemotoc.ui.resources.appSignIn__firstChoices__settingsIntro
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.signin.BusyButton
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun LikesScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "likes-$language") { FirstChoicesViewModel(backend, language) }.model
    val page by model.loader.state.collectAsStateWithLifecycle()
    val state by model.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.account__onboarding__settings__heading)
    SettingsFrame(title, modifier) {
        LibraryPage(page, title, model.loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { ready ->
            val picked = state.picked ?: ready.mine
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
                HintLine(stringResource(Res.string.appSignIn__firstChoices__settingsIntro))
                CountyField(ready.counties, picked.regionCode) { code -> model.change { it.copy(regionCode = code) } }
                LikesFields(ready, picked, model::change)
                if (state.hasFailed) ProblemLine(stringResource(Res.string.account__onboarding__saveFailed))
                if (state.hasSaved) {
                    val said = Modifier.semantics { liveRegion = LiveRegionMode.Polite }
                    SmallLine(stringResource(Res.string.account__onboarding__settings__saved), said)
                }
                BusyButton(Res.string.account__onboarding__settings__save, Res.string.account__onboarding__saving, state.isSaving, model::saveAll)
            }
        }
    }
}
