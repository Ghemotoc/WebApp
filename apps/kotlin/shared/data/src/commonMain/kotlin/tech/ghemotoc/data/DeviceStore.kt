/*
 * Small texts kept on this device, for people who aren't signed in (APPS-RS-1).
 * Who calls it: ReadingSettingsKeeper, for a visitor's reading settings.
 * What it calls next: multiplatform-settings, which writes to SharedPreferences on Android and
 * UserDefaults on iPhone (declared in the iPhone app's PrivacyInfo.xcprivacy).
 *
 * Never keep personal data or anything secret here; the session has its own store.
 */
package tech.ghemotoc.data

import com.russhwolf.settings.Settings

/** Texts by key, kept on the device. */
interface DeviceStore {
    /** The text kept under [key], or null when there is none. */
    fun read(key: String): String?

    /** Keeps [text] under [key], replacing what was there. */
    fun write(key: String, text: String)
}

/** [DeviceStore] in the phone's own preferences. */
internal class PhoneDeviceStore : DeviceStore {
    // Opened on first use, so building the backend reads nothing from the disk.
    private val settings: Settings by lazy { Settings() }

    override fun read(key: String): String? = settings.getStringOrNull(key)

    override fun write(key: String, text: String) = settings.putString(key, text)
}

/** [DeviceStore] that forgets everything when the app closes, for tests and previews. */
class MemoryDeviceStore : DeviceStore {
    private val texts = mutableMapOf<String, String>()

    override fun read(key: String): String? = texts[key]

    override fun write(key: String, text: String) {
        texts[key] = text
    }
}
