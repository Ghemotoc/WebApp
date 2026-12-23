/*
 * Android's answer to runsOnIphone (S1-E16-16).
 * Who calls it: forSystem() in SizeChoice.kt, through the expected value in commonMain.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.theme

/** Never true here. */
internal actual val runsOnIphone: Boolean = false
