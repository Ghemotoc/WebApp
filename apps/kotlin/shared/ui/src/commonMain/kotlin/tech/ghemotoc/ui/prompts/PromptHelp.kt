/*
 * "Help me pick" a writing prompt: two questions, each in a small window (S1-E16-83; boards D33b and D33c).
 * Who calls it: PromptsScreen, which shows the prompt on its card.
 * What it calls next: HelpStep.
 */
package tech.ghemotoc.ui.prompts

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.ExperimentalResourceApi
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.HelpStep
import tech.ghemotoc.ui.components.LinkChip
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.allStringResources
import tech.ghemotoc.ui.resources.prompts__find__help
import tech.ghemotoc.ui.resources.prompts__helper__anyKind
import tech.ghemotoc.ui.resources.prompts__helper__kindPlay
import tech.ghemotoc.ui.resources.prompts__helper__kindPoem
import tech.ghemotoc.ui.resources.prompts__helper__kindStory
import tech.ghemotoc.ui.resources.prompts__helper__mood
import tech.ghemotoc.ui.resources.prompts__helper__play
import tech.ghemotoc.ui.resources.prompts__helper__poem
import tech.ghemotoc.ui.resources.prompts__helper__step
import tech.ghemotoc.ui.resources.prompts__helper__story

/** How many questions there are. */
private const val QUESTIONS = 2

/** The questions. @param topics the topics that have prompts. @param onDone what was picked. */
@Composable
internal fun PromptHelp(topics: TopicCounts, onClose: () -> Unit, onDone: (PromptWish) -> Unit) {
    var kind by rememberSaveable { mutableStateOf<WritingKind?>(null) }
    val title = stringResource(Res.string.prompts__find__help)
    val picked = kind
    if (picked == null) {
        HelpStep(title, step(1), stringResource(Res.string.prompts__helper__mood), onClose, onBack = null) {
            SettingsGroup {
                WritingKind.entries.filter { topics.topicsOf(it).isNotEmpty() }.forEach { choice ->
                    row { SettingRow(kindWord(choice), { kind = choice }) }
                }
            }
        }
    } else {
        HelpStep(title, step(QUESTIONS), topicQuestion(picked), onClose, onBack = { kind = null }) {
            ChipRow {
                LinkChip(stringResource(Res.string.prompts__helper__anyKind), { onDone(PromptWish(picked)) })
                topics.topicsOf(picked).forEach { topic -> LinkChip(topicLabel(picked, topic), { onDone(PromptWish(picked, topic)) }) }
            }
        }
    }
}

/** "1 of 2". */
@Composable
private fun step(number: Int): String = stringResource(Res.string.prompts__helper__step, number, QUESTIONS)

/** "A story", "A poem" or "A play". */
@Composable
private fun kindWord(kind: WritingKind): String = stringResource(
    when (kind) {
        WritingKind.Story -> Res.string.prompts__helper__story
        WritingKind.Poem -> Res.string.prompts__helper__poem
        WritingKind.Play -> Res.string.prompts__helper__play
    },
)

/** "What kind of story?" */
@Composable
private fun topicQuestion(kind: WritingKind): String = stringResource(
    when (kind) {
        WritingKind.Story -> Res.string.prompts__helper__kindStory
        WritingKind.Poem -> Res.string.prompts__helper__kindPoem
        WritingKind.Play -> Res.string.prompts__helper__kindPlay
    },
)

/** A topic's name, such as "Fantasy". */
@Composable
internal fun topicLabel(kind: WritingKind, topic: String): String = topicText(kind, topic, "label")

/** The title of a topic's list, such as "Fantasy writing prompts". */
@Composable
internal fun topicHeading(kind: WritingKind, topic: String): String = topicText(kind, topic, "heading")

/**
 * The website's words for a topic, found by its key: there are more than fifty.
 *
 * @return an empty text for a topic this version of the app doesn't know.
 */
@OptIn(ExperimentalResourceApi::class)
@Composable
private fun topicText(kind: WritingKind, topic: String, part: String): String =
    Res.allStringResources["prompts__topics__${kind.key}__${topic.replace('-', '_')}__$part"]?.let { stringResource(it) }.orEmpty()
