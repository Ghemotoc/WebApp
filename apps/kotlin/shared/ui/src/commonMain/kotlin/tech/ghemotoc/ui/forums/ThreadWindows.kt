/*
 * What can stand over a thread: changing a post, "Delete this post?" and a report (S1-E16-24;
 * boards F05c and F05d; the thread's title with its first post since S1-E16-39).
 * Who calls it: ThreadScreen.
 * What it calls next: ThreadLoader for the change, ReportSheet for a report.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.TextFieldValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__deletePost
import tech.ghemotoc.ui.resources.appForums__deletePostNote
import tech.ghemotoc.ui.resources.appForums__editPost
import tech.ghemotoc.ui.resources.appForums__post
import tech.ghemotoc.ui.resources.appForums__threadTitle
import tech.ghemotoc.ui.resources.forums__post__cancel
import tech.ghemotoc.ui.resources.forums__post__delete
import tech.ghemotoc.ui.resources.forums__post__save
import tech.ghemotoc.ui.terms.TermsWindow
import tech.ghemotoc.ui.terms.termsCheck
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The window that is open, if one is. */
@Composable
internal fun ThreadWindows(window: ThreadWindow?, acting: ThreadActing, loader: ThreadLoader, onClose: () -> Unit) = when (window) {
    null -> Unit
    is ThreadWindow.Edit -> EditPostWindow(window, acting, loader, onClose)
    is ThreadWindow.Delete -> DeletePostWindow(window.post, acting, loader, onClose)
    is ThreadWindow.Report -> ReportSheet(window.item, onClose)
}

/** The post's own words, to change, and over them the thread's title when it is the first post. */
@Composable
private fun EditPostWindow(edited: ThreadWindow.Edit, acting: ThreadActing, loader: ThreadLoader, onClose: () -> Unit) {
    val post = edited.post
    var title by rememberSaveable(post.id) { mutableStateOf(edited.title) }
    var text by rememberSaveable(post.id, stateSaver = TextFieldValue.Saver) { mutableStateOf(TextFieldValue(post.body.orEmpty())) }
    val terms = termsCheck("edit-post", acting.problem?.refusal == ForumRefusal.NotActive, acting.isSaving)
    WindowPage(
        stringResource(Res.string.appForums__editPost),
        onClose,
        buttons = {
            MainButton(stringResource(Res.string.forums__post__save), { loader.edit(post, text.text, title) }, isResting = acting.isSaving)
        },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            // A problem stands under the field it is about.
            val isAboutTitle = acting.problem?.refusal?.field == ForumField.Title
            val problem = acting.problem?.takeUnless { terms.hidesRefusal }?.let { forumProblemWords(it) }
            title?.let { shown ->
                TextField(
                    stringResource(Res.string.appForums__threadTitle),
                    shown,
                    onValueChange = {
                        title = it
                        loader.forgetProblem()
                    },
                    typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Next)),
                    problem = problem.takeIf { isAboutTitle },
                    isLocked = acting.isSaving,
                )
            }
            PostEditor(
                stringResource(Res.string.appForums__post),
                text,
                onChange = {
                    text = it
                    loader.forgetProblem()
                },
                placeholder = "",
                problem = problem.takeUnless { isAboutTitle },
                isLocked = acting.isSaving,
            )
        }
    }
    TermsWindow(terms)
}

/** Asks before the words go. */
@Composable
private fun DeletePostWindow(post: PostAnswer, acting: ThreadActing, loader: ThreadLoader, onClose: () -> Unit) {
    WindowPage(
        stringResource(Res.string.appForums__deletePost),
        onClose,
        buttons = {
            MainButton(stringResource(Res.string.forums__post__delete), { loader.delete(post) }, isResting = acting.isSaving)
            QuietButton(stringResource(Res.string.forums__post__cancel), onClose)
        },
    ) {
        WindowText(stringResource(Res.string.appForums__deletePostNote))
        acting.problem?.let { ProblemLine(forumProblemWords(it)) }
    }
}
