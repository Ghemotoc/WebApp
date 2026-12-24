/*
 * Draws the real app, frame and all, and saves what it looks like (APPS-SHOTS-1).
 * Who calls it: ScreenPicturesTest.
 * What it calls next: PhoneFrame over a SampleDatabase, on Robolectric's Android.
 */
package tech.ghemotoc.android.pictures

import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.view.inspector.WindowInspector
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.node.RootForTest
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.AnnotatedString
import androidx.core.view.children
import androidx.navigation.NavHostController
import androidx.navigation.compose.rememberNavController
import java.io.File
import java.time.Duration
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.shadows.ShadowChoreographer
import tech.ghemotoc.android.frame.PhoneFrame
import tech.ghemotoc.android.frame.pushedScreenRoute
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.theme.GhemotocTheme

/** Where the pictures go; git doesn't keep them. */
private const val PICTURES_FOLDER = "build/screen-pictures"

/** How often and how long the screen gets to load, move and settle. */
private const val STEPS = 25
private val STEP: Duration = Duration.ofMillis(100)

/** How long one picture of a moving screen lasts, as on a phone. */
private val FRAME: Duration = Duration.ofMillis(16)

/** A phone or tablet. @property qualifiers its size and look, in Android's resource words. */
enum class Device(val qualifiers: String) {
    Phone("w390dp-h844dp-notnight-xhdpi"),
    PhoneNight("w390dp-h844dp-night-xhdpi"),
    SmallPhone("w320dp-h640dp-notnight-xhdpi"),
    Tablet("w1024dp-h768dp-notnight-hdpi"),
}

/**
 * One picture to take.
 *
 * @property searchFor typed into the screen's field and sent, for Search's results.
 * @property isPartsPage the shared parts instead of the app.
 */
data class Shot(
    val name: String,
    val tab: TopLevelDestination = TopLevelDestination.Home,
    val route: AppRoute? = null,
    val device: Device = Device.Phone,
    val language: String = "en",
    val textSize: Float = 1f,
    val searchFor: String? = null,
    val taps: List<String> = emptyList(),
    val isPartsPage: Boolean = false,
)

/** Opens the app on [shot]'s screen as this person and saves the picture. */
fun takePicture(shot: Shot, database: SampleDatabase, isSignedIn: Boolean) {
    // Step 1: the device, before the app starts.
    RuntimeEnvironment.setQualifiers("${shot.language}-${shot.device.qualifiers}")
    RuntimeEnvironment.setFontScale(shot.textSize)
    // Frames follow the clock below. Robolectric's own way moves the clock with every frame, so a
    // screen where something keeps moving would never settle.
    ShadowChoreographer.setPaused(true)
    ShadowChoreographer.setFrameDelay(FRAME)

    // Step 2: the app, as MainActivity starts it, over the recorded answers.
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn), database, tables = database)
    val controller = Robolectric.buildActivity(ComponentActivity::class.java).setup()
    val activity = controller.get()
    lateinit var navigation: NavHostController
    activity.setContent {
        navigation = rememberNavController()
        CompositionLocalProvider(LocalGhemotocBackend provides backend) {
            GhemotocTheme { if (shot.isPartsPage) PartsPage() else PhoneFrame(navigation) }
        }
    }
    letItSettle()

    // Step 3: the tab, then the screen on top of it.
    if (shot.tab != TopLevelDestination.start) navigation.navigate(shot.tab.route)
    shot.route?.let { navigation.navigate(pushedScreenRoute(shot.tab, it)) }
    letItSettle()

    shot.searchFor?.let { words ->
        typeAndSend(activity.window.decorView, words)
        letItSettle()
    }

    // Robolectric measures a new screen only when it is drawn, so its parts are there after one drawing.
    val view = activity.window.decorView
    val picture = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
    view.draw(Canvas(picture))
    letItSettle()
    shot.taps.forEach { words ->
        tapOn(words)
        letItSettle()
    }

    // Step 4: the picture, drawn over the first one: a page that places itself by the size of its bars
    // is only right the second time.
    // A menu or a window from the bottom is a view of its own over the page.
    WindowInspector.getGlobalWindowViews().forEach { it.draw(Canvas(picture)) }
    val file = File(PICTURES_FOLDER, "${shot.name}.png").apply { parentFile.mkdirs() }
    file.outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, 100, it) }
    controller.pause().stop().destroy()
}

/** Runs the app's own clock forward, so loading and page changes finish. */
private fun letItSettle() = repeat(STEPS) { shadowOf(Looper.getMainLooper()).idleFor(STEP) }

/** Types [words] into the one text field on screen and presses the keyboard's Search key. */
private fun typeAndSend(screen: View, words: String) {
    val field = { everythingIn(composeRoot(screen).semanticsOwner.rootSemanticsNode).first { SemanticsActions.SetText in it.config } }
    field().config[SemanticsActions.SetText].action?.invoke(AnnotatedString(words))
    letItSettle()
    field().config[SemanticsActions.OnImeAction].action?.invoke()
}

/** Presses the control called [words], in the window on top when it is there twice. */
private fun tapOn(words: String) {
    val controls = WindowInspector.getGlobalWindowViews().flatMap { window ->
        everythingIn(composeRoot(window).semanticsOwner.rootSemanticsNode).filter { SemanticsActions.OnClick in it.config }
    }
    val control = checkNotNull(controls.lastOrNull { nameOf(it) == words }) {
        "No control called \"$words\"; there are: ${controls.map(::nameOf)}"
    }
    control.config[SemanticsActions.OnClick].action?.invoke()
}

/** What a control is called: its spoken name, or else the first words in it. */
private fun nameOf(node: SemanticsNode): String? =
    everythingIn(node).firstNotNullOfOrNull { part ->
        part.config.getOrNull(SemanticsProperties.ContentDescription)?.firstOrNull()
            ?: part.config.getOrNull(SemanticsProperties.Text)?.firstOrNull()?.text
    }

/** The view Compose draws the app in. */
private fun composeRoot(view: View): RootForTest =
    view as? RootForTest ?: (view as ViewGroup).children.firstNotNullOf { child -> runCatching { composeRoot(child) }.getOrNull() }

/** [node] and everything inside it, as a screen reader sees it. */
private fun everythingIn(node: SemanticsNode): Sequence<SemanticsNode> =
    sequenceOf(node) + node.children.asSequence().flatMap(::everythingIn)

/** A person who is signed in, or not, for the whole picture. */
private class FixedSession(isSignedIn: Boolean) : SessionRepository {
    override val signInState: Flow<SignInState> = flowOf(if (isSignedIn) SignInState.SignedIn else SignInState.SignedOut)

    override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
}
