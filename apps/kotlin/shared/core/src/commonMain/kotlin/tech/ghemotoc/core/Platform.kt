/*
 * The name of the platform an app runs on (APPS-1).
 * Who calls it: tests and, later, the "About this app" screen and bug reports.
 * What it calls next: the platform's own `actual` in androidMain, iosMain or jvmMain.
 * It never reports anything that identifies a person (CLAUDE.md rule 12).
 */
package tech.ghemotoc.core

/** The kinds of system the shared code can run on. */
enum class PlatformKind { Android, Ios, Desktop }

/** Which kind of system this build of the app runs on. Each platform answers in its own folder. */
expect fun currentPlatform(): PlatformKind
