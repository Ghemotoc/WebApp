/*
 * The page for a chapter this language doesn't have yet (APPS-HUB-3; the website's
 * MissingTranslation.tsx), and the grey shapes while a chapter loads (board X39).
 * Who calls it: ReaderScreen.
 * What it calls next: the same chapter in the original, through the navigator.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.MissingTranslationAnswer
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__readItIn
import tech.ghemotoc.ui.resources.appStory__onlyIn
import tech.ghemotoc.ui.resources.editions__missing__title
import tech.ghemotoc.ui.resources.reading__reader__backToStory
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * Says which language has it, and opens it there.
 *
 * @param onOpenOriginal opens the chapter in its own language, in place of this page.
 */
@Composable
internal fun MissingTranslationPage(answer: MissingTranslationAnswer, pageColour: Color, onOpenOriginal: () -> Unit) {
    val navigator = LocalAppNavigator.current
    val original = languageName(answer.original.languageCode, interfaceLanguage())
    Column {
        ScreenTopBar(answer.story.title, titleLanguage = answer.story.languageCode, background = pageColour)
        StartPage {
            StartMessage(missingWords(answer, original), isWholePage = true) {
                ButtonGroup {
                    MainButton(stringResource(Res.string.appReader__readItIn, original), onOpenOriginal)
                    QuietButton(
                        stringResource(Res.string.reading__reader__backToStory),
                        onClick = { navigator.open(AppRoute.Story(answer.story.slug)) },
                    )
                }
            }
        }
    }
}

/** "Chapter 15 is only in English", or for a prologue that this language doesn't have it yet. */
@Composable
private fun missingWords(answer: MissingTranslationAnswer, original: String): String {
    val kind = answer.kind ?: NUMBERED_CHAPTER
    if (kind == NUMBERED_CHAPTER) return stringResource(Res.string.appStory__onlyIn, answer.kindNumber ?: answer.number, original)
    return stringResource(Res.string.editions__missing__title, languageName(answer.story.languageCode, interfaceLanguage()))
}

/** How wide each grey line is: a title, then a paragraph with a short last line. */
private val skeletonLines = listOf(0.6f, 1f, 1f, 0.95f, 1f, 0.5f, 1f, 0.9f, 0.7f)

/** The shape of a page of text. */
@Composable
internal fun ReaderSkeleton() {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        skeletonLines.forEachIndexed { index, width ->
            SkeletonBlock(
                Modifier.fillMaxWidth(width).height(if (index == 0) GhemotocSize.placeholderTitle else GhemotocSize.placeholderLine),
            )
        }
    }
}
