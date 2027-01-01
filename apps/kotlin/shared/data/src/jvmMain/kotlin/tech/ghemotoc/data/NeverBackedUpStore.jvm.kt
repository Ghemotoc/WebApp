/*
 * Texts that no backup copies (S1-E16-66).
 * Who calls it: GhemotocBackend.connect().
 * What it calls next: PhoneDeviceStore.
 *
 * A computer running the tests has no backup of its own to leave out.
 */
package tech.ghemotoc.data

internal actual fun neverBackedUpStore(): DeviceStore = PhoneDeviceStore()
