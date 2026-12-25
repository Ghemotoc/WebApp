/*
 * The way from a story's page to what its writer shares of the Story Atlas (S1-E16-28).
 * Who calls it: StoryPage, under the chapters.
 * What it calls next: StoryWorldRepository.shared(), to know whether there is anything to open.
 */
package tech.ghemotoc.ui.storyworld

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.pagetext.OpenPageModel
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__storyPage__world__areas__bible
import tech.ghemotoc.ui.theme.GhemotocSpace

/** "Story world", or nothing while nothing is shared; the story page is whole without it, so it never shows a problem. */
@Composable
internal fun StoryWorldRow(storySlug: String) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "story-world-row-$storySlug") { OpenPageModel { backend.storyWorld.shared(storySlug) } }
    val state by model.state.collectAsStateWithLifecycle()
    val areas = (state as? ScreenState.Ready)?.value?.areas.orEmpty()
    if (areas.isEmpty()) return
    PageSection(top = GhemotocSpace.section) {
        LastRow {
            SettingRow(
                stringResource(Res.string.reading__storyPage__world__areas__bible),
                onOpen = { navigator.open(AppRoute.StoryWorld(storySlug)) },
            )
        }
    }
}
