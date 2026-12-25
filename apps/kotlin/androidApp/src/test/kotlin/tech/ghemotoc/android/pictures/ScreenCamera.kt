/*
 * Draws the real app, frame and all, and saves what it looks like (APPS-SHOTS-1).
 * Who calls it: ScreenPicturesTest.
 * What it calls next: PhoneFrame over a SampleDatabase, on Robolectric's Android.
 */
package tech.ghemotoc.android.pictures

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.view.inspector.WindowInspector
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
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
import kotlin.time.Duration as KotlinDuration
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.shadows.ShadowChoreographer
import tech.ghemotoc.android.frame.PhoneFrame
import tech.ghemotoc.android.frame.pushedScreenRoute
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.FileAddresses
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.theme.GhemotocTheme

/** Long enough for a photo to arrive from the disk, in milliseconds. */
private const val PHOTO_LOADS = 300L

/** How often a page with a photo is drawn before its picture is taken. */
private const val PHOTO_DRAWINGS = 3

/** Where the pictures go; git doesn't keep them. */
private const val PICTURES_FOLDER = "build/screen-pictures"

/** The file of PreferenceNotes, where the app keeps ticks, timers and the last searches. */
private const val DEVICE_NOTES = "device-notes"

/** How often and how long the screen gets to load, move and settle. */
private const val STEPS = 25

/** Further than any page is long. */
private const val LONG_WAY = 100_000f

/** How often, and how many milliseconds apart, a control that isn't there yet is looked for. */
private const val TRIES = 40
private const val PAUSE_MILLIS = 50L
private val STEP: Duration = Duration.ofMillis(100)

/** How long one picture of a moving screen lasts, as on a phone. */
private val FRAME: Duration = Duration.ofMillis(16)

/** A phone or tablet. @property qualifiers its size and look, in Android's resource words. */
enum class Device(val qualifiers: String) {
    Phone("w390dp-h844dp-notnight-xhdpi"),
    PhoneNight("w390dp-h844dp-night-xhdpi"),
    SmallPhone("w320dp-h640dp-notnight-xhdpi"),
    Tablet("w1024dp-h768dp-notnight-hdpi"),
    TabletNight("w1024dp-h768dp-night-hdpi"),
    UprightTablet("w800dp-h1280dp-notnight-mdpi"),
}

/**
 * One picture to take.
 *
 * @property searchFor typed into the screen's field and sent, for Search's results.
 * @property isAtFoot the page scrolled to its end before the taps.
 * @property isPartsPage the shared parts instead of the app.
 * @property hasPhoto waits for a photo, which is read once the page is drawn.
 */
data class Shot(
    val name: String,
    val tab: TopLevelDestination = TopLevelDestination.Home,
    val route: AppRoute? = null,
    val device: Device = Device.Phone,
    val language: String = "en",
    val textSize: Float = 1f,
    val searchFor: String? = null,
    val isAtFoot: Boolean = false,
    val taps: List<String> = emptyList(),
    val isPartsPage: Boolean = false,
    val hasPhoto: Boolean = false,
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
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn), database, files = SamplePhotos, tables = database)
    val controller = Robolectric.buildActivity(ComponentActivity::class.java).setup()
    val activity = controller.get()
    // Each picture is of a phone that remembers nothing, whatever the pictures before it did.
    activity.getSharedPreferences(DEVICE_NOTES, Context.MODE_PRIVATE).edit().clear().commit()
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
    shot.route?.let { navigation.navigate(pushedScreenRoute(MenuPage.of(shot.tab), it)) }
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
    if (shot.isAtFoot) {
        waitFor({ pageIn(view) != null }) { view.draw(Canvas(picture)) }
        scrollToFoot(view)
        letItSettle()
    }
    shot.taps.forEach { words ->
        // What came late made the page longer, so its foot is looked for again.
        waitFor({ controlCalled(words) != null }) {
            view.draw(Canvas(picture))
            if (shot.isAtFoot) scrollToFoot(view)
        }
        tapOn(words)
        letItSettle()
        // What the tap brought is measured, and asks for its answers, only once it is drawn.
        view.draw(Canvas(picture))
        letItSettle()
    }

    // A photo is read from the disk in real time, which the app's own clock doesn't move. Its file is
    // asked for by one drawing, and what stands under it comes with the next.
    if (shot.hasPhoto) {
        repeat(PHOTO_DRAWINGS) {
            Thread.sleep(PHOTO_LOADS)
            letItSettle()
            view.draw(Canvas(picture))
        }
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

/**
 * Gives what a screen needs a few moments to arrive. The reader waits for the saved text settings,
 * which are read in the background, in real time: on a busy computer they come after the first drawing.
 *
 * @param isThere whether it has arrived.
 * @param drawAgain draws the page: new parts are measured, and can be found, only once they are drawn.
 */
private fun waitFor(isThere: () -> Boolean, drawAgain: () -> Unit) {
    var triesLeft = TRIES
    while (!isThere() && triesLeft > 0) {
        Thread.sleep(PAUSE_MILLIS)
        letItSettle()
        drawAgain()
        letItSettle()
        triesLeft -= 1
    }
}

/** Types [words] into the one text field on screen and presses the keyboard's Search key. */
private fun typeAndSend(screen: View, words: String) {
    val field = { everythingIn(composeRoot(screen).semanticsOwner.rootSemanticsNode).first { SemanticsActions.SetText in it.config } }
    field().config[SemanticsActions.SetText].action?.invoke(AnnotatedString(words))
    letItSettle()
    field().config[SemanticsActions.OnImeAction].action?.invoke()
}

/** Scrolls the page to its end, as a screen reader would. */
private fun scrollToFoot(screen: View) {
    pageIn(screen)?.config?.get(SemanticsActions.ScrollBy)?.action?.invoke(0f, LONG_WAY)
}

/**
 * The page that goes up and down, or null while it isn't there yet. A shelf of covers goes sideways,
 * and a tablet's menu goes up and down too, but the page is wider.
 */
private fun pageIn(screen: View): SemanticsNode? =
    everythingIn(composeRoot(screen).semanticsOwner.rootSemanticsNode)
        .filter { SemanticsProperties.VerticalScrollAxisRange in it.config && SemanticsActions.ScrollBy in it.config }
        .maxByOrNull { it.size.width }

/** Presses the control called [words], in the window on top when it is there twice. */
private fun tapOn(words: String) {
    val control = checkNotNull(controlCalled(words)) {
        "No control called \"$words\"; there are: ${controlsOnScreen().map(::nameOf)}"
    }
    control.config[SemanticsActions.OnClick].action?.invoke()
}

/** The control called [words], or null while there is none; words that end in "…" are the start of a longer text. */
private fun controlCalled(words: String): SemanticsNode? = controlsOnScreen().lastOrNull { control ->
    val names = listOf(nameOf(control), firstWordsOf(control))
    if (words.endsWith("…")) names.any { it?.startsWith(words.dropLast(1)) == true } else words in names
}

/** Everything that can be pressed, the window on top last. */
private fun controlsOnScreen(): List<SemanticsNode> = WindowInspector.getGlobalWindowViews().flatMap { window ->
    everythingIn(composeRoot(window).semanticsOwner.rootSemanticsNode).filter { SemanticsActions.OnClick in it.config }
}

/** What a control is called: its spoken name, or else the first words in it. */
private fun nameOf(node: SemanticsNode): String? =
    everythingIn(node).firstNotNullOfOrNull { part ->
        part.config.getOrNull(SemanticsProperties.ContentDescription)?.firstOrNull()
            ?: part.config.getOrNull(SemanticsProperties.Text)?.firstOrNull()?.text
    }

/** The first words drawn in a control: the name of a row that also says a fact at its end. */
private fun firstWordsOf(node: SemanticsNode): String? =
    everythingIn(node).firstNotNullOfOrNull { it.config.getOrNull(SemanticsProperties.Text)?.firstOrNull()?.text }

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

/** The photos the sample chapters name, from src/test/pictures/photos; both are drawn, not taken. */
private object SamplePhotos : FileAddresses {
    override suspend fun signed(bucket: String, path: String, life: KotlinDuration): DataResult<String> =
        DataResult.Success(File("src/test/pictures/photos/$path").toURI().toString())
}
