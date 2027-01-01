/*
 * Texts that stay on this phone and that no backup copies (S1-E16-66).
 * Who calls it: GhemotocBackend.connect(), for WaitingLinkKeeper.
 * What it calls next: each platform's own file with the same name.
 */
package tech.ghemotoc.data

/** A [DeviceStore] that iCloud and Google backups leave out, and that goes with the app when it is deleted. */
internal expect fun neverBackedUpStore(): DeviceStore
