/*
 * What can stand over a thread: changing a post, "Delete this post?" and a report (S1-E16-24;
 * boards F05c and F05d).
 * Who calls it: ThreadScreen.
 * What it calls next: ThreadLoader for the change, ReportSheet for a report.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.input.TextFieldValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__deletePost
import tech.ghemotoc.ui.resources.appForums__deletePostNote
import tech.ghemotoc.ui.resources.appForums__editPost
import tech.ghemotoc.ui.resources.appForums__post
import tech.ghemotoc.ui.resources.forums__post__cancel
import tech.ghemotoc.ui.resources.forums__post__delete
import tech.ghemotoc.ui.resources.forums__post__save
import tech.ghemotoc.ui.terms.TermsWindow
import tech.ghemotoc.ui.terms.termsCheck

/** The window that is open, if one is. */
@Composable
internal fun ThreadWindows(window: ThreadWindow?, acting: ThreadActing, loader: ThreadLoader, onClose: () -> Unit) = when (window) {
    null -> Unit
    is ThreadWindow.Edit -> EditPostWindow(window.post, acting, loader, onClose)
    is ThreadWindow.Delete -> DeletePostWindow(window.post, acting, loader, onClose)
    is ThreadWindow.Report -> ReportSheet(window.item, onClose)
}

/** The post's own words, to change. */
@Composable
private fun EditPostWindow(post: PostAnswer, acting: ThreadActing, loader: ThreadLoader, onClose: () -> Unit) {
    var text by rememberSaveable(post.id, stateSaver = TextFieldValue.Saver) { mutableStateOf(TextFieldValue(post.body.orEmpty())) }
    val terms = termsCheck("edit-post", acting.problem?.refusal == ForumRefusal.NotActive, acting.isSaving)
    WindowPage(
        stringResource(Res.string.appForums__editPost),
        onClose,
        buttons = {
            MainButton(stringResource(Res.string.forums__post__save), { loader.edit(post, text.text) }, isResting = acting.isSaving)
        },
    ) {
        PostEditor(
            stringResource(Res.string.appForums__post),
            text,
            onChange = {
                text = it
                loader.forgetProblem()
            },
            placeholder = "",
            problem = acting.problem?.takeUnless { terms.hidesRefusal }?.let { forumProblemWords(it) },
            isLocked = acting.isSaving,
        )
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
