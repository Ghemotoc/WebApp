/*
 * Google's service for notifications on Android (S1-E16-42).
 * Who calls it: PhoneNotifications in :shared:data, which decides when; MainActivity connects it.
 * What it calls next: Firebase Cloud Messaging, and nothing else of Firebase.
 *
 * Firebase starts here by hand, and only after the member turned notifications on (Vera, 1 Jan 2027).
 * The address is never logged (CLAUDE.md rule 12), so what goes wrong isn't either.
 */
package tech.ghemotoc.android.notifying

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import com.google.android.gms.tasks.Task
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.installations.FirebaseInstallations
import com.google.firebase.messaging.FirebaseMessaging
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine
import org.jetbrains.compose.resources.getString
import tech.ghemotoc.android.BuildConfig
import tech.ghemotoc.android.R
import tech.ghemotoc.data.PhoneAddressSource
import tech.ghemotoc.data.PhonePermission
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__row

/** The Firebase project of this build, or null when one of its four values is missing. */
internal fun firebaseOptions(
    projectId: String = BuildConfig.FIREBASE_PROJECT_ID,
    appId: String = BuildConfig.FIREBASE_APP_ID,
    apiKey: String = BuildConfig.FIREBASE_API_KEY,
    senderId: String = BuildConfig.FIREBASE_SENDER_ID,
): FirebaseOptions? {
    if (listOf(projectId, appId, apiKey, senderId).any { it.isBlank() }) return null
    return FirebaseOptions.Builder()
        .setProjectId(projectId)
        .setApplicationId(appId)
        .setApiKey(apiKey)
        .setGcmSenderId(senderId)
        .build()
}

/** Starts Firebase once. @return false in a build without its settings. */
internal fun startFirebase(context: Context): Boolean {
    if (FirebaseApp.getApps(context).isNotEmpty()) return true
    val options = firebaseOptions() ?: return false
    FirebaseApp.initializeApp(context.applicationContext, options)
    return true
}

/** This phone's address at Google. @param question asks Android's own question. */
internal class GooglePhoneAddress(
    private val context: Context,
    private val question: NotificationQuestion,
    override val isReady: Boolean = firebaseOptions() != null,
) : PhoneAddressSource {
    override val platform = "android"

    private val manager = context.getSystemService(NotificationManager::class.java)

    override suspend fun permission(): PhonePermission = when {
        !manager.areNotificationsEnabled() -> if (mustAsk(context)) PhonePermission.NotAsked else PhonePermission.Refused
        isChannelOff() -> PhonePermission.Refused
        else -> PhonePermission.Allowed
    }

    override suspend fun askPermission(): Boolean {
        if (mustAsk(context) && !question.ask()) return false
        return permission() == PhonePermission.Allowed
    }

    override fun openPhoneSettings() {
        val page = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(page)
    }

    override suspend fun address(): String? {
        if (!startFirebase(context)) return null
        makeChannel()
        return FirebaseMessaging.getInstance().token.answer()
    }

    override suspend fun forget() {
        if (!startFirebase(context)) return
        // Both: the address, and the number Google gave this installation of the app.
        FirebaseMessaging.getInstance().deleteToken().answer()
        FirebaseInstallations.getInstance().delete().answer()
    }

    /** The one kind of notification, as the phone's settings list it. Made again, it only takes the new name. */
    private suspend fun makeChannel() {
        val name = getString(Res.string.appSettings__phoneNotifications__row)
        val channel = NotificationChannel(channelId, name, NotificationManager.IMPORTANCE_DEFAULT)
        manager.createNotificationChannel(channel)
    }

    /** The member switched this one kind off in the phone's settings. */
    private fun isChannelOff(): Boolean =
        manager.getNotificationChannel(channelId)?.importance == NotificationManager.IMPORTANCE_NONE

    private val channelId = context.getString(R.string.notification_channel)
}

/** Android 13 and later ask the person; before that, notifications are allowed until switched off. */
private fun mustAsk(context: Context): Boolean =
    Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
        context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED

/** Waits for Google's answer; null when there is none, such as without a connection. */
private suspend fun <T> Task<T>.answer(): T? = suspendCancellableCoroutine { waiting ->
    addOnCompleteListener { done -> waiting.resume(if (done.isSuccessful) done.result else null) }
}
