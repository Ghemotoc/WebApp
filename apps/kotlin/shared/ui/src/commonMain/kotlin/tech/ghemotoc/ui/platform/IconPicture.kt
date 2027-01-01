/*
 * The picture of an icon on this device (S1-E16-64; Robert, 1 Jan 2027): Apple's own symbol on iPhone
 * and iPad, the website's drawing on Android.
 * Who calls it: components/AppIcon.kt.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.Dp

/**
 * @param icon one of GhemotocIcons; its name finds the system's own picture.
 * @param size how large it is drawn, as a square.
 * @return the picture in one color, for Icon to tint.
 */
@Composable
expect fun iconPicture(icon: ImageVector, size: Dp): Painter
