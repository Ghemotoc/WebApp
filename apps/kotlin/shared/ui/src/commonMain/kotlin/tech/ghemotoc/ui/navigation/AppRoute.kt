/*
 * The screens a member can open on top of a tab: a story, a chapter, a writer, settings
 * (APPS-ANDROID-2; agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: screens, through LocalAppNavigator.current.open(AppRoute...); the Android frame
 * (PhoneFrame) and the iPhone bridge, which push the route on their own native back stack.
 * What it calls next: nothing. RouteScreen() draws the screen for a route.
 *
 * Adding a screen (area builders): add a data class here with its key, one branch in fromKey()
 * and one branch in RouteScreen(). Never put a user ID in a route: writers are found by handle
 * (CLAUDE.md rule 15).
 */
package tech.ghemotoc.ui.navigation

/**
 * One screen that opens on top of a tab.
 *
 * @property key a stable text form of the route, saved by the platforms' back stacks so the
 *   screen comes back after the app is closed in the background. [AppRoute.fromKey] reads it back.
 */
sealed interface AppRoute {
    val key: String

    /** A story's page. @property storySlug the story's address, as get_story_page() takes it. */
    data class Story(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY/$storySlug"
    }

    /** One chapter in the reader. @property storySlug the story; @property chapterCode the chapter's code. */
    data class Chapter(val storySlug: String, val chapterCode: String) : AppRoute {
        override val key: String get() = "$CHAPTER/$storySlug/$chapterCode"
    }

    /** A writer's public profile. @property handle the writer's username, never their user ID. */
    data class Writer(val handle: String) : AppRoute {
        override val key: String get() = "$WRITER/$handle"
    }

    /** The member's settings. */
    data object Settings : AppRoute {
        override val key: String get() = SETTINGS
    }

    /** Log in. */
    data object LogIn : AppRoute {
        override val key: String get() = LOG_IN
    }

    /** Join free. */
    data object Join : AppRoute {
        override val key: String get() = JOIN
    }

    /** The username and date of birth a Google or Apple account still owes. */
    data object FinishJoining : AppRoute {
        override val key: String get() = FINISH_JOINING
    }

    companion object {
        private const val STORY = "story"
        private const val CHAPTER = "chapter"
        private const val WRITER = "writer"
        private const val SETTINGS = "settings"
        private const val LOG_IN = "log-in"
        private const val JOIN = "join"
        private const val FINISH_JOINING = "finish-joining"

        /** The routes that are one word. */
        private val plainRoutes: Map<String, AppRoute> by lazy {
            listOf(Settings, LogIn, Join, FinishJoining).associateBy { it.key }
        }

        /**
         * Rebuilds a route from its [AppRoute.key].
         *
         * @param key a key made by a route's `key`.
         * @return the route, or null when the key is unknown or incomplete (an old saved state
         *   from an earlier version of the app, for example). The caller then shows the tab's root.
         */
        fun fromKey(key: String): AppRoute? {
            // Step 1: split "kind/part/part" into its kind and the parts after it.
            val parts = key.split('/')
            val kind = parts.first()
            val values = parts.drop(1)

            // Step 2: each kind needs exactly its own number of non-empty parts.
            if (values.any { it.isEmpty() }) return null
            return when {
                kind == STORY && values.size == 1 -> Story(storySlug = values[0])
                kind == CHAPTER && values.size == 2 -> Chapter(storySlug = values[0], chapterCode = values[1])
                kind == WRITER && values.size == 1 -> Writer(handle = values[0])
                values.isEmpty() -> plainRoutes[kind]
                else -> null
            }
        }
    }
}
