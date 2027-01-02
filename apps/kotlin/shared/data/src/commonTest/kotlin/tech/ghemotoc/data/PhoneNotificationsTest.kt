/*
 * Tests the notifications on this phone against the rules of Vera and Nora (S1-E16-42).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest

private const val SAVE = "save_phone_address"
private const val DELETE = "delete_phone_address"

/** A phone whose service counts what it was asked. */
private class FakePhone : PhoneAddressSource {
    var permission = PhonePermission.Allowed
    var saysYes = true
    var timesPhoneAsked = 0
    var timesAsked = 0
    var timesForgotten = 0
    var timesSettingsOpened = 0
    override val platform = "android"
    override var isReady = true
    override suspend fun permission() = permission
    override suspend fun askPermission(): Boolean = saysYes.also { timesPhoneAsked++ }
    override fun openPhoneSettings() {
        timesSettingsOpened++
    }
    override suspend fun address(): String = "address-of-this-phone".also { timesAsked++ }
    override suspend fun forget() {
        timesForgotten++
    }
}

@OptIn(ExperimentalCoroutinesApi::class)
class PhoneNotificationsTest {
    private val phone = FakePhone()
    private val store = MemoryDeviceStore()
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val steps = mutableListOf<String>()
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = signIn
        override suspend fun signOut(): DataResult<Unit> {
            steps += calls.names
            steps += "signed out"
            signIn.value = SignInState.SignedOut
            return DataResult.Success(Unit)
        }
    }
    private var calls = DatabaseByName(mapOf(SAVE to "true", DELETE to "true"))

    private fun TestScope.opened(isSwitchOn: Boolean = true): PhoneNotifications {
        val flags = """[{"key":"phone_notifications","is_enabled":$isSwitchOn}]"""
        val notifications = PhoneNotifications(calls, PreparedTables(mapOf("feature_flags" to flags)), session, store, backgroundScope)
        notifications.connect(phone)
        notifications.start()
        runCurrent()
        return notifications
    }

    private fun TestScope.turnedOn() = opened().also {
        it.turnOn()
        runCurrent()
    }

    @Test
    fun nothingIsStoredAndNothingStartsBeforeAYes() = runTest {
        val notifications = opened()
        notifications.appShown()
        notifications.addressChanged("another-address")
        notifications.followed()
        runCurrent()
        assertTrue(notifications.state.value.isAsking)
        assertTrue(calls.names.isEmpty())
        assertEquals(0, phone.timesAsked + phone.timesForgotten + phone.timesPhoneAsked)
    }

    @Test
    fun theAppAsksOnceAndANoIsFinal() = runTest {
        val notifications = opened()
        notifications.followed()
        notifications.saidNo()
        notifications.followed()
        assertFalse(notifications.state.value.isAsking)
        // Also after the app was closed, and for the next person on this phone.
        val later = opened()
        later.followed()
        assertFalse(later.state.value.isAsking)
        assertEquals(0, phone.timesAsked)
    }

    @Test
    fun whileTheSwitchIsOffNobodyIsAsked() = runTest {
        val notifications = opened(isSwitchOn = false)
        notifications.followed()
        assertEquals(PhoneNotificationState(), notifications.state.value)
    }

    @Test
    fun aBuildWithoutTheServiceOffersNothing() = runTest {
        phone.isReady = false
        val notifications = opened()
        notifications.followed()
        assertEquals(PhoneNotificationState(), notifications.state.value)
    }

    @Test
    fun aYesSavesTheAddressNowAndAtEachVisit() = runTest {
        turnedOn()
        assertEquals(listOf(SAVE), calls.names)
        assertEquals("""{"phone_address":"address-of-this-phone","phone_platform":"android"}""", calls.sentArgs[SAVE].toString())
        assertTrue(opened().state.value.isOn)
        assertEquals(listOf(SAVE, SAVE), calls.names)
    }

    @Test
    fun turningItOffDeletesTheAddressInBothPlaces() = runTest {
        val notifications = turnedOn()
        notifications.turnOff()
        runCurrent()
        assertEquals(DELETE, calls.names.last())
        assertEquals(1, phone.timesForgotten)
        assertFalse(opened().state.value.isOn)
        assertEquals(PhoneChoice.No.name, store.read(PHONE_CHOICE))
    }

    @Test
    fun turnedOffWithoutAConnectionTheNextVisitTellsTheDatabase() = runTest {
        calls = DatabaseByName(mapOf(SAVE to "true"))
        val notifications = turnedOn()
        notifications.turnOff()
        runCurrent()
        assertFalse(notifications.state.value.isOn)
        calls = DatabaseByName(mapOf(DELETE to "true"))
        opened()
        assertEquals(listOf(DELETE), calls.names)
        assertEquals(PhoneChoice.No.name, store.read(PHONE_CHOICE))
    }

    @Test
    fun turnedOffInThePhonesOwnSettingsTheAddressGoesOnceTheAppIsSeen() = runTest {
        val notifications = turnedOn()
        phone.permission = PhonePermission.NotAsked
        notifications.appShown()
        runCurrent()
        notifications.addressChanged("another-address")
        runCurrent()
        assertEquals(listOf(SAVE, DELETE), calls.names)
        assertTrue(notifications.state.value.isBlocked)
        // Allowed again: the member's yes still counts.
        phone.permission = PhonePermission.Allowed
        notifications.appShown()
        runCurrent()
        assertEquals(SAVE, calls.names.last())
    }

    @Test
    fun theAddressGoesBeforeTheSignOutAndTheYesGoesWithIt() = runTest {
        val notifications = turnedOn()
        ForgetsPhoneOnSignOut(session, notifications).signOut()
        runCurrent()
        assertEquals(listOf(SAVE, DELETE, "signed out"), steps)
        assertNull(store.read(PHONE_CHOICE))
        assertEquals(PhoneNotificationState(), notifications.state.value)
        assertTrue(phone.timesForgotten > 0)
    }

    @Test
    fun signingOutWithoutAYesAsksTheDatabaseNothing() = runTest {
        ForgetsPhoneOnSignOut(session, opened()).signOut()
        runCurrent()
        assertEquals(listOf("signed out"), steps)
        assertEquals(0, phone.timesForgotten)
    }

    @Test
    fun anAccountThatGetsNoneLeavesNothingAtTheService() = runTest {
        calls = DatabaseByName(mapOf(SAVE to "false"))
        val notifications = turnedOn()
        assertTrue(notifications.state.value.hasFailed)
        assertFalse(notifications.state.value.isOn)
        assertEquals(1, phone.timesForgotten)
    }

    @Test
    fun aNoToThePhonesOwnQuestionIsANoHereToo() = runTest {
        phone.permission = PhonePermission.NotAsked
        phone.saysYes = false
        val notifications = turnedOn()
        assertFalse(notifications.state.value.isOn)
        assertTrue(notifications.state.value.isBlocked)
        assertTrue(calls.names.isEmpty())
        assertEquals(0, phone.timesAsked)
    }

    @Test
    fun whatThePhoneRefusesIsNeverAsked() = runTest {
        phone.permission = PhonePermission.Refused
        val notifications = opened()
        notifications.followed()
        assertFalse(notifications.state.value.isAsking)
    }

    @Test
    fun theSwitchOpensTheSettingsThatRefuseAndStartsOnceTheyAllow() = runTest {
        phone.permission = PhonePermission.Refused
        val notifications = turnedOn()
        assertEquals(1, phone.timesSettingsOpened)
        assertEquals(0, phone.timesPhoneAsked + phone.timesAsked)
        assertTrue(notifications.state.value.isBlocked)
        // Back in the app, with notifications allowed now.
        phone.permission = PhonePermission.Allowed
        notifications.appShown()
        runCurrent()
        assertFalse(notifications.state.value.isBlocked)
        assertEquals(listOf(SAVE), calls.names)
    }

    @Test
    fun theSameAddressAnnouncedAgainIsNotSentTwice() = runTest {
        val notifications = turnedOn()
        notifications.addressChanged("address-of-this-phone")
        runCurrent()
        assertEquals(listOf(SAVE), calls.names)
        notifications.addressChanged("another-address")
        runCurrent()
        assertEquals(listOf(SAVE, SAVE), calls.names)
    }
}
