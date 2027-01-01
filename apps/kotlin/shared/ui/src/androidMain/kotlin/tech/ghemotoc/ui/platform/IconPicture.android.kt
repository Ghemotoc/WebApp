/* Icons on Android: the drawing that the website has too (S1-E16-64). */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.unit.Dp

/** The drawing itself; it is sharp at every size. */
@Composable
actual fun iconPicture(icon: ImageVector, size: Dp): Painter = rememberVectorPainter(icon)
