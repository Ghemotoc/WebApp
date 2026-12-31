/*
 * Which page a story opens beside the list of stories (S1-E16-33).
 * Who calls it: WritePanes, WriteRoot and StoryColumn.
 * What it calls next: nothing; it only reads the stories.
 */
package tech.ghemotoc.ui.write

import tech.ghemotoc.data.MyStory
import tech.ghemotoc.ui.navigation.AppRoute

/** What a story opens: its newest draft, else its last chapter, else the page that adds the first one. */
fun pageOf(story: MyStory): AppRoute {
    val chapter = story.latestDraft ?: story.chapters.lastOrNull()
    return if (chapter == null) AppRoute.StoryChapters(story.slug) else AppRoute.ChapterEditor(chapter.code)
}

/** What stands beside the list at first: the draft to go on with, else the first story. Null while there is nothing to write in. */
fun firstPageOf(content: WriteContent): AppRoute? {
    if (content.off != null) return null
    val draft = content.lastDraft?.second
    return if (draft != null) AppRoute.ChapterEditor(draft.code) else content.stories.firstOrNull()?.let(::pageOf)
}

/** The story [route] belongs to, or null when the list doesn't have it. */
fun WriteContent.storyOf(route: AppRoute): MyStory? = when (route) {
    is AppRoute.ChapterEditor -> stories.firstOrNull { story -> story.chapters.any { it.code == route.chapterCode } }
    is AppRoute.StoryChapters -> stories.firstOrNull { it.slug == route.storySlug }
    else -> null
}
