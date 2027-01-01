/*
 * Texts that no backup copies, on an iPhone or iPad (S1-E16-66).
 * Who calls it: GhemotocBackend.connect().
 * What it calls next: Apple's file manager.
 *
 * Why files: iCloud copies UserDefaults, and what is in the Keychain can stay after the app is
 * deleted. A folder marked "excluded from backup" has neither fault, and goes with the app.
 */
package tech.ghemotoc.data

import kotlinx.cinterop.ExperimentalForeignApi
import platform.Foundation.NSApplicationSupportDirectory
import platform.Foundation.NSFileManager
import platform.Foundation.NSString
import platform.Foundation.NSURL
import platform.Foundation.NSURLIsExcludedFromBackupKey
import platform.Foundation.NSUTF8StringEncoding
import platform.Foundation.NSUserDomainMask
import platform.Foundation.stringWithContentsOfURL
import platform.Foundation.writeToURL

/** The folder inside the app's own "Application Support". */
private const val FOLDER = "never-backed-up"

internal actual fun neverBackedUpStore(): DeviceStore = FolderWithoutBackup()

/** One file for each text. A text that can't be kept is simply not there the next time. */
@OptIn(ExperimentalForeignApi::class)
private class FolderWithoutBackup : DeviceStore {
    private val files = NSFileManager.defaultManager

    override fun read(key: String): String? {
        val file = file(key) ?: return null
        return NSString.stringWithContentsOfURL(file, NSUTF8StringEncoding, null)
    }

    override fun write(key: String, text: String) {
        // Without the mark on the folder nothing is written: better forgotten than copied to iCloud.
        if (!makeFolder()) return
        val file = file(key) ?: return
        @Suppress("CAST_NEVER_SUCCEEDS") // A Kotlin text is an NSString on Apple's systems.
        (text as NSString).writeToURL(file, true, NSUTF8StringEncoding, null)
    }

    override fun remove(key: String) {
        file(key)?.let { files.removeItemAtURL(it, null) }
    }

    /** Makes the folder and marks it; the mark counts for every file inside. @return false when either failed. */
    private fun makeFolder(): Boolean {
        val folder = folder() ?: return false
        return files.createDirectoryAtURL(folder, true, null, null) &&
            folder.setResourceValue(true, NSURLIsExcludedFromBackupKey, null)
    }

    private fun folder(): NSURL? =
        files.URLForDirectory(NSApplicationSupportDirectory, NSUserDomainMask, null, true, null)
            ?.URLByAppendingPathComponent(FOLDER)

    private fun file(key: String): NSURL? = folder()?.URLByAppendingPathComponent(key)
}
