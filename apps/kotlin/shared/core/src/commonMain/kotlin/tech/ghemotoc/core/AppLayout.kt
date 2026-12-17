/*
 * Which layout an app screen uses, picked from the width of its window (APPS-1).
 * Who calls it: the screens in :shared:ui, each time the window size changes.
 * What it calls next: nothing; it is a pure rule, tested in commonTest.
 *
 * Robert, 16 Dec 2026 (decision card): the apps never ask "which device is this?", only
 * "how wide is my window?". A folded iPhone Duo (466 points wide) gets the phone layout,
 * an opened Duo (669 points) the tablet layout with the sidebar, and an iPad or Android
 * tablet window of any size follows the same rule. Phase 1 ships phones only; the tablet
 * layout arrives in phase 2 without changing this rule.
 */
package tech.ghemotoc.core

/** The two layouts an app screen can take. */
enum class AppLayout {
    /** One column with the tab bar at the bottom: every phone, and a folded Duo. */
    Phone,

    /** Sidebar beside the content: tablets, wide windows and an opened Duo (phase 2). */
    Tablet,
}

/**
 * The narrowest window, in density-independent points, that gets the tablet layout.
 * 600 is the width where Android's own "medium" window class starts, and it sits between
 * the folded Duo (466) and the opened Duo (669).
 */
const val TABLET_MIN_WIDTH_POINTS: Int = 600

/**
 * Picks the layout for a window.
 *
 * @param windowWidthPoints the window's width in points (iOS) or dp (Android); never pixels.
 * @return [AppLayout.Tablet] from [TABLET_MIN_WIDTH_POINTS] up, otherwise [AppLayout.Phone].
 * @throws IllegalArgumentException when the width is negative, which only a bug can cause.
 */
fun layoutForWidth(windowWidthPoints: Int): AppLayout {
    // Step 1: a negative width means the caller passed something that is not a width.
    require(windowWidthPoints >= 0) { "A window width can't be negative: $windowWidthPoints" }

    // Step 2: compare with the one breakpoint; nothing else decides the layout.
    return if (windowWidthPoints >= TABLET_MIN_WIDTH_POINTS) AppLayout.Tablet else AppLayout.Phone
}
