/*
 * Tells the account that the member is here, from every screen (S1-E16-95; on the website
 * ActiveMinutesCounter.tsx).
 * Who calls it: TabRoot, SearchRoot and RouteScreen, so both phones have it on every screen.
 * What it calls next: MemberMinutes, which counts and sends.
 */
package tech.ghemotoc.ui.account

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.lifecycle.compose.LifecycleResumeEffect
import tech.ghemotoc.data.ScreenInView
import tech.ghemotoc.ui.data.LocalGhemotocBackend

/**
 * Notes that a screen is in view, and each touch on it. Nothing is taken from a tap or a scroll.
 *
 * @param isReading the screen shows a chapter.
 * @return this modifier with the touches noted; give it to the screen.
 */
@Composable
internal fun Modifier.noteBeingHere(isReading: Boolean = false): Modifier {
    val minutes = LocalGhemotocBackend.current.memberMinutes
    val screen = remember(isReading) { ScreenInView(isReading) }
    LifecycleResumeEffect(minutes, screen) {
        minutes.start()
        minutes.enter(screen)
        onPauseOrDispose { minutes.leave(screen) }
    }
    return pointerInput(minutes) {
        awaitPointerEventScope {
            while (true) {
                awaitPointerEvent(PointerEventPass.Initial)
                minutes.touched()
            }
        }
    }
}
