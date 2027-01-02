/*
 * The parts above the list on a classic writer's page: portrait and name, the facts, the life, the
 * fun fact and the work to start with (S1-E16-111; the website's src/features/authors/components/).
 * Who calls it: AuthorScreen.
 * What it calls next: the shared parts; Storage for the portrait, through PictureRepository.
 */
package tech.ghemotoc.ui.authors

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.data.PictureView
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.pictures.LoadedPicture
import tech.ghemotoc.ui.pictures.PictureAnswer
import tech.ghemotoc.ui.pictures.rememberPictureAnswer
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.authorPages__facts__born
import tech.ghemotoc.ui.resources.authorPages__facts__died
import tech.ghemotoc.ui.resources.authorPages__facts__lived
import tech.ghemotoc.ui.resources.authorPages__facts__works
import tech.ghemotoc.ui.resources.authorPages__facts__wroteIn
import tech.ghemotoc.ui.resources.authorPages__funFact
import tech.ghemotoc.ui.resources.authorPages__inLanguage
import tech.ghemotoc.ui.resources.authorPages__life__he
import tech.ghemotoc.ui.resources.authorPages__life__she
import tech.ghemotoc.ui.resources.authorPages__life__sources
import tech.ghemotoc.ui.resources.authorPages__life__they
import tech.ghemotoc.ui.resources.authorPages__life__unknown
import tech.ghemotoc.ui.resources.authorPages__portrait__alt
import tech.ghemotoc.ui.resources.authorPages__portrait__publicDomain
import tech.ghemotoc.ui.resources.authorPages__startHere
import tech.ghemotoc.ui.resources.authorPages__startReading
import tech.ghemotoc.ui.resources.authorPages__startWith
import tech.ghemotoc.ui.resources.authorPages__yearBeforeChrist
import tech.ghemotoc.ui.stories.CoverCard
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The Storage folder of the portraits. */
private const val PORTRAITS = "author-portraits"

/** A portrait is a little taller than it is wide, as on the website. */
private const val PORTRAIT_SHAPE = 0.8f

/** The most languages the facts name; a writer translated by mistake never fills the line. */
private const val MOST_LANGUAGES = 3

/** The portrait, the name, who the writer was and one line that makes a reader curious. */
@Composable
internal fun AuthorHead(author: AuthorPageAnswer) {
    val language = interfaceLanguage()
    val colors = GhemotocTokens.colors
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        author.portrait?.let { Portrait(it, author.name) }
        Text(
            author.name,
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titleMessage.centered(),
            color = colors.heading,
        )
        authorText(author.texts, language) { it.lede }?.let { lede ->
            Text(
                lede.text,
                Modifier.fillMaxWidth(),
                style = GhemotocText.meta.centered().inLanguage(lede.language),
                color = colors.meta,
            )
        }
        authorText(author.texts, language) { it.hook }?.let { hook ->
            Text(
                hook.text,
                Modifier.fillMaxWidth(),
                style = GhemotocText.body.centered().inLanguage(hook.language),
                color = colors.body,
            )
        }
    }
}

/** The picture with who made it and its licence, which opens where it comes from. */
@Composable
private fun Portrait(portrait: AuthorPortrait, name: String) {
    val pictures = LocalGhemotocBackend.current.pictures
    val answer = rememberPictureAnswer(portrait.path) {
        pictures.view(PictureStateAnswer(state = "shown", bucket = PORTRAITS, path = portrait.path))
    }
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        // The box keeps its place while the address loads, and stays empty when there is none.
        Box(
            Modifier
                .widthIn(max = GhemotocSize.columnMax / 3)
                .fillMaxWidth(0.5f)
                .aspectRatio(PORTRAIT_SHAPE)
                .clip(RoundedCornerShape(GhemotocRadii.card))
                .background(GhemotocTokens.colors.surfaceBox),
        ) {
            val view = (answer as? PictureAnswer.Known)?.view
            if (view is PictureView.Shown) {
                LoadedPicture(
                    view,
                    stringResource(Res.string.authorPages__portrait__alt, name),
                    ContentScale.Crop,
                    onLoaded = {},
                    onFailed = {},
                    Modifier.fillMaxWidth().aspectRatio(PORTRAIT_SHAPE),
                )
            }
        }
        portrait.credit?.let { Text(it, style = GhemotocText.meta.centered(), color = GhemotocTokens.colors.meta) }
        SourceLink(licenceName(portrait.licence), portrait.sourceUrl)
    }
}

/** "CC BY-SA", or "Public domain" in the app's language. */
@Composable
private fun licenceName(licence: String): String = when (licence) {
    "cc0" -> "CC0"
    "cc_by" -> "CC BY"
    "cc_by_sa" -> "CC BY-SA"
    else -> stringResource(Res.string.authorPages__portrait__publicDomain)
}

/** A link out of the app. Only a safe address is a link; anything else stays words. */
@Composable
private fun SourceLink(words: String, address: String) {
    val browser = LocalUriHandler.current
    if (address.startsWith("https://")) {
        LinkButton(words, { browser.openUri(address) })
    } else {
        Text(words, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
    }
}

/** How many works, when the writer lived, the languages they wrote in, and the one main button. */
@Composable
internal fun AuthorFacts(author: AuthorPageAnswer, onOpenStory: (String) -> Unit) {
    val language = interfaceLanguage()
    val beforeChrist = stringResource(Res.string.authorPages__yearBeforeChrist, "%s")
    val years = authorYears(author.birthYear, author.diedYear) { beforeChrist.replace("%s", it.toString()) }
    val languages = author.languages.take(MOST_LANGUAGES).joinToString(", ") { languageName(it.code, language) }
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.section),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        FlowRow(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.section, Alignment.CenterHorizontally),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        ) {
            Fact(stringResource(Res.string.authorPages__facts__works), author.worksCount.toString())
            if (years != null) {
                val label = when (years.label) {
                    YearsLabel.Lived -> Res.string.authorPages__facts__lived
                    YearsLabel.Born -> Res.string.authorPages__facts__born
                    YearsLabel.Died -> Res.string.authorPages__facts__died
                }
                Fact(stringResource(label), years.text)
            }
            if (languages.isNotEmpty()) {
                Fact(stringResource(Res.string.authorPages__facts__wroteIn), languages.replaceFirstChar { it.uppercase() })
            }
        }
        val best = author.best
        ButtonGroup {
            MainButton(stringResource(Res.string.authorPages__startWith, best.title), { onOpenStory(best.slug) })
        }
        best.languageCode?.let {
            Text(
                stringResource(Res.string.authorPages__inLanguage, languageName(it, language)),
                Modifier.fillMaxWidth(),
                style = GhemotocText.meta.centered(),
                color = GhemotocTokens.colors.meta,
            )
        }
    }
}

/** A label over its value. */
@Composable
private fun Fact(label: String, value: String) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(label, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        Text(value, style = GhemotocText.titleBox, color = GhemotocTokens.colors.heading)
    }
}

/**
 * The biography with its sources, and the fun fact. The texts start in the app's language, or in
 * English; the reader can pick another they are written in. Without either text there is nothing,
 * because no words are made up.
 */
@Composable
internal fun AuthorLife(author: AuthorPageAnswer) {
    val languages = biographyLanguages(author.texts, interfaceLanguage())
    var picked by rememberSaveable(author.id) { mutableStateOf<String?>(null) }
    val shown = picked?.takeIf { it in languages } ?: languages.firstOrNull() ?: return
    val texts = author.texts.getValue(shown)
    val colors = GhemotocTokens.colors
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.section),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        texts.bio?.let { SectionTitle(stringResource(lifeHeading(author.pronoun))) }
        if (languages.size > 1) {
            ChipRow { languages.forEach { code -> Chip(languageName(code, code).replaceFirstChar { it.uppercase() }, isOn = code == shown) { picked = code } } }
        }
        texts.bio?.let { bio ->
            // An empty line in the text starts a new paragraph.
            bio.split(Regex("\\n\\s*\\n")).forEach {
                Text(it, style = GhemotocText.long.inLanguage(shown), color = colors.body)
            }
            Sources(author.sources)
        }
        texts.funFact?.let {
            ContentCard {
                Text(stringResource(Res.string.authorPages__funFact), style = GhemotocText.label, color = colors.meta)
                Text(it, style = GhemotocText.body.inLanguage(shown), color = colors.body)
            }
        }
    }
}

/** "His life", "Her life" or "Life". */
private fun lifeHeading(pronoun: String?) = when (pronoun) {
    "he" -> Res.string.authorPages__life__he
    "she" -> Res.string.authorPages__life__she
    "they" -> Res.string.authorPages__life__they
    else -> Res.string.authorPages__life__unknown
}

/** Where the facts come from. */
@Composable
private fun Sources(sources: List<AuthorSource>) {
    if (sources.isEmpty()) return
    Column {
        Text(stringResource(Res.string.authorPages__life__sources), style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        sources.forEach { SourceLink(it.label, it.url) }
    }
}

/** "Start here": the cover and the description of the work to start with. */
@Composable
internal fun AuthorStartHere(author: AuthorPageAnswer, onOpenStory: (String) -> Unit) {
    val best = author.best
    val cover = coversForRow(listOf(best.coverSource)).first()
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.section),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        SectionTitle(stringResource(Res.string.authorPages__startHere))
        CoverCard(best, cover, GhemotocSize.coverShelf, onOpen = { onOpenStory(best.slug) })
        Text(
            best.title,
            Modifier.fillMaxWidth(),
            style = GhemotocText.titleBox.inLanguage(best.languageCode),
            color = GhemotocTokens.colors.heading,
        )
        best.blurb?.takeIf { it.isNotBlank() }?.let {
            Text(it, style = GhemotocText.long.inLanguage(best.languageCode), color = GhemotocTokens.colors.body)
        }
        // Not in a ButtonGroup: the button starts in line with the cover and the text above it.
        QuietButton(stringResource(Res.string.authorPages__startReading), { onOpenStory(best.slug) })
    }
}
