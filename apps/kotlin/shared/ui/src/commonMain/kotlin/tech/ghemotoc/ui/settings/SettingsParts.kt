/*
 * Pieces the Settings pages share (APPS-ME-1; boards X32 and J01 to J34).
 * Who calls it: every screen in ui/settings.
 * What it calls next: the shared Loading and Could not load states.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.PushedPage
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageHeading
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * A page of Settings: its title, then what it holds, in one scrolling column.
 *
 * @param hasBack false for a page that replaces every other.
 */
@Composable
internal fun SettingsFrame(
    title: String,
    modifier: Modifier,
    hasBack: Boolean = true,
    content: @Composable ColumnScope.() -> Unit,
) {
    PushedPage(modifier, title, hasBack) {
        Column(
            Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(top = GhemotocSpace.large, bottom = GhemotocSpace.huge),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        ) {
            // With no bar above it, the page says its own name.
            if (!hasBack) PageHeading(title)
            content()
        }
    }
}

/**
 * The part of a page that waits for the database: loading, could not load, or the settings, with a
 * line above them when the last change didn't save.
 *
 * @param saveFailed the page's own words for a change that went back.
 */
@Composable
internal fun <T> SavedSettings(
    model: SettingsPageModel<T>,
    title: String,
    saveFailed: String,
    content: @Composable ColumnScope.(T) -> Unit,
) {
    val state by model.state.collectAsStateWithLifecycle()
    val hasFailed by model.hasFailed.collectAsStateWithLifecycle()
    LibraryPage(state, title, model::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { settings ->
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
            if (hasFailed) ProblemLine(saveFailed)
            content(settings)
        }
    }
}

/** Grey blocks in the shape of a heading and three choices. */
@Composable
internal fun ColumnScope.SettingsSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth(0.6f).height(GhemotocSize.placeholderSectionTitle))
    repeat(3) {
        Spacer(Modifier.height(GhemotocSpace.large))
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderPageTitle))
    }
}
