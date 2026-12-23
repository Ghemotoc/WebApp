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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.MissingTranslationAnswer
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editions__missing__body
import tech.ghemotoc.ui.resources.editions__missing__bodyNamed
import tech.ghemotoc.ui.resources.editions__missing__readOriginal
import tech.ghemotoc.ui.resources.editions__missing__readOriginalNamed
import tech.ghemotoc.ui.resources.editions__missing__title
import tech.ghemotoc.ui.resources.reading__reader__previousChapter
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.chapterNameInSentence
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Says so, and opens the original. */
@Composable
internal fun MissingTranslationPage(answer: MissingTranslationAnswer, pageColour: Color, onOpenChapter: (String) -> Unit) {
    val navigator = LocalAppNavigator.current
    val original = answer.original
    val language = languageName(answer.story.languageCode, interfaceLanguage())
    Column {
        ScreenTopBar(answer.story.title, background = pageColour)
        Column(Modifier.verticalScroll(rememberScrollState())) {
            PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.editions__missing__title, language)) }
            PageSection(top = GhemotocSpace.small) {
                Text(
                    missingBody(answer, language),
                    style = GhemotocText.body,
                    color = GhemotocTokens.colors.body,
                )
            }
            PageSection(top = GhemotocSpace.wide) {
                ButtonGroup {
                    MainButton(
                        readOriginalWords(answer),
                        onClick = { navigator.open(AppRoute.Chapter(original.slug, original.code)) },
                    )
                }
            }
            answer.previousCode?.let { code ->
                PageSection(top = GhemotocSpace.small) {
                    LinkButton(stringResource(Res.string.reading__reader__previousChapter), onClick = { onOpenChapter(code) })
                }
            }
            PageFoot()
        }
    }
}

/** "Read chapter 5 in the original Romanian, then come back to English." */
@Composable
private fun missingBody(answer: MissingTranslationAnswer, language: String): String {
    val original = languageName(answer.original.languageCode, interfaceLanguage())
    val kind = answer.kind ?: NUMBERED_CHAPTER
    if (kind != NUMBERED_CHAPTER) {
        val name = stringResource(chapterNameInSentence(kind))
        return stringResource(Res.string.editions__missing__bodyNamed, name, original, language)
    }
    return stringResource(Res.string.editions__missing__body, answer.kindNumber ?: answer.number, original, language)
}

/** "Read chapter 5 in Romanian". */
@Composable
private fun readOriginalWords(answer: MissingTranslationAnswer): String {
    val original = languageName(answer.original.languageCode, interfaceLanguage())
    val kind = answer.kind ?: NUMBERED_CHAPTER
    if (kind != NUMBERED_CHAPTER) {
        return stringResource(Res.string.editions__missing__readOriginalNamed, stringResource(chapterNameInSentence(kind)), original)
    }
    return stringResource(Res.string.editions__missing__readOriginal, answer.kindNumber ?: answer.number, original)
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
