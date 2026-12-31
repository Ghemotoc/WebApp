/*
 * The size of the whole window on Android (S1-E16-33), where one Compose screen fills it.
 * Who calls it: hasRoomForColumn(), through the expect function in commonMain.
 * What it calls next: windowSize().
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.DpSize
import tech.ghemotoc.ui.components.windowSize

/** The window Compose already knows. */
@Composable
actual fun appWindowSize(): DpSize = windowSize()
