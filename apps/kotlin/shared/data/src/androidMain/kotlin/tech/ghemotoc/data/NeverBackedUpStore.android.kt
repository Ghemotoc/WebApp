/*
 * Texts that no backup copies (S1-E16-66).
 * Who calls it: GhemotocBackend.connect().
 * What it calls next: PhoneDeviceStore.
 *
 * On Android the phone's own preferences do: androidApp's manifest and data_extraction_rules.xml keep all of
 * the app's files out of Google backups and out of a move to a new phone.
 */
package tech.ghemotoc.data

internal actual fun neverBackedUpStore(): DeviceStore = PhoneDeviceStore()
