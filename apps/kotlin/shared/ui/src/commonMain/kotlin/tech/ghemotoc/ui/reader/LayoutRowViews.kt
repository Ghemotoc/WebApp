/*
 * Draws the rows of a recipe and a how-to guide (S1-E16-26; boards K01 to K01c, K02 and K02b).
 * Who calls it: ReaderText, one row for each item of the reader's list.
 * What it calls next: LayoutWords for the words, CookState for the servings, ticks and timers.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.rules.HIGHEST_SERVINGS
import tech.ghemotoc.core.rules.LOWEST_SERVINGS
import tech.ghemotoc.core.rules.RecipeAmount
import tech.ghemotoc.core.rules.formatQuantity
import tech.ghemotoc.core.rules.inLargerUnit
import tech.ghemotoc.core.rules.scaleQuantity
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.TickRow
import tech.ghemotoc.ui.pictures.ChapterPicture
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__cookView
import tech.ghemotoc.ui.resources.recipes__howTo__check
import tech.ghemotoc.ui.resources.recipes__howTo__safetyNotes
import tech.ghemotoc.ui.resources.recipes__safety__line
import tech.ghemotoc.ui.resources.recipes__servings__fewer
import tech.ghemotoc.ui.resources.recipes__servings__label
import tech.ghemotoc.ui.resources.recipes__servings__more
import tech.ghemotoc.ui.resources.recipes__servings__now
import tech.ghemotoc.ui.resources.recipes__servings__recipeServes
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Any row, with the space above it that keeps its part together. */
@Composable
internal fun LayoutRowView(row: LayoutRow, chapter: ChapterAnswer, cook: CookState, look: TextLook) {
    when (row) {
        is LayoutRow.RecipeHead -> LayoutHead(chapter, recipeFacts(row.fields), look)
        is LayoutRow.GuideHead -> LayoutHead(chapter, guideFacts(row.fields), look)
        is LayoutRow.PartName -> PartNameRow(row, cook)
        LayoutRow.Servings -> ServingsRow(cook)
        is LayoutRow.GroupName -> GroupNameRow(row.words, look)
        is LayoutRow.Tick -> ReadyRow(row, cook, look)
        is LayoutRow.RecipeStep -> RecipeStepRow(row, chapter, cook, look)
        is LayoutRow.GuideStep -> GuideStepRow(row, chapter, cook, look)
        is LayoutRow.SafetyNotes -> SafetyCard(row.words, look)
        is LayoutRow.Words -> Text(row.words, Modifier.fillMaxWidth().padding(vertical = GhemotocSpace.tiny), style = look.plain)
        is LayoutRow.Contains -> ContainsRow(row, look)
    }
}

/** The name, the book it is from and the facts, in the middle. */
@Composable
private fun LayoutHead(chapter: ChapterAnswer, facts: String, look: TextLook) {
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.small),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        Text(
            // Its place in the book is in the bar, so the name stands alone here.
            chapter.title.trim().ifEmpty { titleOf(chapter) },
            Modifier.semantics { heading() },
            style = GhemotocText.titleMessage.inLanguageOf(look),
            color = GhemotocTokens.colors.heading,
            textAlign = TextAlign.Center,
        )
        // A classic and a translation have their own line over the text already.
        if (!chapter.needsCredit) ChapterCredit(chapter)
        if (facts.isNotEmpty()) {
            FactsText(facts, Modifier.padding(top = GhemotocSpace.small), style = look.plain, textAlign = TextAlign.Center)
        }
    }
}

/** This style with the story's language, so its letters are drawn right. */
private fun TextStyle.inLanguageOf(look: TextLook): TextStyle = copy(localeList = look.body.localeList)

/** "Ingredients", or "Steps" with the way to Cook view. */
@Composable
private fun PartNameRow(row: LayoutRow.PartName, cook: CookState) {
    Row(
        // The link is as tall as a finger needs, which is room enough of its own.
        Modifier.fillMaxWidth().padding(top = if (row.opensCookView) GhemotocSpace.medium else GhemotocSpace.section),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        SectionTitle(stringResource(row.name), Modifier.weight(1f))
        if (row.opensCookView) LinkButton(stringResource(Res.string.appReader__cookView), cook::openCookView)
    }
}

/** "Servings − 4 +"; away from the recipe's own number, that number stands under the name. */
@Composable
private fun ServingsRow(cook: CookState) {
    val language = interfaceLanguage()
    val shown = formatQuantity(cook.servings, language)
    val spoken = stringResource(Res.string.recipes__servings__now, shown)
    Row(Modifier.fillMaxWidth().heightIn(min = GhemotocSize.touch), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(stringResource(Res.string.recipes__servings__label), style = GhemotocText.body, color = GhemotocTokens.colors.heading)
            if (cook.servings != cook.writtenServes) {
                val written = stringResource(Res.string.recipes__servings__recipeServes, formatQuantity(cook.writtenServes, language))
                Text(written, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
            }
        }
        // The room around the icons hangs over the margin, so the plus itself ends where the text does.
        val atTheEdge = Modifier.offset(x = GhemotocSpace.medium)
        val fewer = stringResource(Res.string.recipes__servings__fewer)
        IconButton(GhemotocIcons.Minus, fewer, { cook.changeServings(-1) }, atTheEdge, isResting = cook.servings <= LOWEST_SERVINGS)
        Text(
            shown,
            atTheEdge.widthIn(min = GhemotocSize.listMark).semantics {
                contentDescription = spoken
                liveRegion = LiveRegionMode.Polite
            },
            style = GhemotocText.label,
            color = GhemotocTokens.colors.heading,
            textAlign = TextAlign.Center,
        )
        val more = stringResource(Res.string.recipes__servings__more)
        IconButton(GhemotocIcons.Plus, more, { cook.changeServings(1) }, atTheEdge, isResting = cook.servings >= HIGHEST_SERVINGS)
    }
}

/** The writer's own heading among the ingredients. */
@Composable
private fun GroupNameRow(words: String, look: TextLook) {
    Text(
        words,
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium).semantics { heading() },
        style = GhemotocText.label.inLanguageOf(look),
        color = GhemotocTokens.colors.heading,
    )
}

/** An ingredient, a material or a tool. The amount is bold and follows the servings; a guide's never changes. */
@Composable
private fun ReadyRow(row: LayoutRow.Tick, cook: CookState, look: TextLook) {
    val isIngredient = row.list == TickList.INGREDIENTS
    val amount = if (isIngredient) amountFor(row.amount, cook) else row.amount
    val words = wordsWithAmount(amountText(amount), row.words)
    TickRow(words, cook.isTicked(row.list, row.place), { cook.tick(row.list, row.place, it) }, look.plain)
}

/** The amount for the reader's servings, in the larger unit once it is large. */
private fun amountFor(amount: RecipeAmount, cook: CookState): RecipeAmount {
    val quantity = amount.quantity ?: return amount
    return inLargerUnit(RecipeAmount(scaleQuantity(quantity, cook.writtenServes, cook.servings), amount.unit))
}

/** "**500 g** floury potatoes". */
private fun wordsWithAmount(amount: String?, words: String) = buildAnnotatedString {
    if (amount != null) {
        withStyle(SpanStyle(fontWeight = FontWeight.SemiBold)) { append(amount) }
        append(' ')
    }
    append(words)
}

/** The step's number, its words, its timer and its photo. */
@Composable
private fun RecipeStepRow(row: LayoutRow.RecipeStep, chapter: ChapterAnswer, cook: CookState, look: TextLook) {
    Row(
        Modifier.fillMaxWidth().padding(vertical = GhemotocSpace.medium),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        Text("${row.place + 1}", Modifier.widthIn(min = GhemotocSize.listMark), style = look.plain, textAlign = TextAlign.Center)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            Text(row.words, style = look.plain)
            if (row.minutes != null) StepTimerButton(cook, row.place, row.minutes, TimerPlace.PAGE)
            StepPhoto(row.photo, chapter, look)
        }
    }
}

/** A guide's step to tick, with the writer's own check and its photo under it. */
@Composable
private fun GuideStepRow(row: LayoutRow.GuideStep, chapter: ChapterAnswer, cook: CookState, look: TextLook) {
    val check = row.check?.let { stringResource(Res.string.recipes__howTo__check, it) }
    val list = TickList.GUIDE_STEPS
    Column {
        TickRow(AnnotatedString(row.words), cook.isTicked(list, row.place), { cook.tick(list, row.place, it) }, look.plain, check)
        StepPhoto(row.photo, chapter, look, Modifier.padding(vertical = GhemotocSpace.small))
    }
}

/** A step's photo with Report under it, or nothing; the same boxes stand in its place as in any chapter. */
@Composable
private fun StepPhoto(photo: ChapterPart.Picture?, chapter: ChapterAnswer, look: TextLook, modifier: Modifier = Modifier) {
    if (photo == null) return
    ChapterPicture(
        chapter.pictures[photo.pictureId],
        photo.description,
        onReport = look.onReportPicture?.let { report -> { report(photo) } },
        modifier,
        tallest = GhemotocSize.tallestStepPhoto,
    )
}

/** What can go wrong, on the yellow box. */
@Composable
private fun SafetyCard(words: String, look: TextLook) {
    ContentCard(Modifier.padding(top = GhemotocSpace.section), color = GhemotocTokens.colors.cardYellow) {
        Text(
            stringResource(Res.string.recipes__howTo__safetyNotes),
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titleBox,
            color = GhemotocTokens.colors.onCard,
            textAlign = TextAlign.Center,
        )
        Text(words, style = look.plain, color = GhemotocTokens.colors.onCard)
    }
}

/** What is in it and the line every recipe ends with: the app doesn't test recipes. */
@Composable
private fun ContainsRow(row: LayoutRow.Contains, look: TextLook) {
    Column(Modifier.fillMaxWidth().padding(top = GhemotocSpace.section), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        containsText(row.fields)?.let { FactsText(it, style = look.plain.copy(fontWeight = FontWeight.SemiBold)) }
        Text(
            stringResource(Res.string.recipes__safety__line, GhemotocBrand.productName),
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
        )
    }
}
