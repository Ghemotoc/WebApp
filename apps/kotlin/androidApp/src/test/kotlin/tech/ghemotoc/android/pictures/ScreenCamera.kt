/*
 * Draws the real app, frame and all, and saves what it looks like (APPS-SHOTS-1).
 * Who calls it: ScreenPicturesTest.
 * What it calls next: PhoneFrame over a SampleDatabase, on Robolectric's Android.
 */
package tech.ghemotoc.android.pictures

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Bundle
import android.os.Looper
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.inspector.WindowInspector
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.node.RootForTest
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.WindowInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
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
import org.robolectric.android.controller.ActivityController
import org.robolectric.shadows.ShadowChoreographer
import tech.ghemotoc.android.frame.PhoneFrame
import tech.ghemotoc.android.frame.pushedScreenRoute
import tech.ghemotoc.android.signin.FakeAuth
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.FileAddresses
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.Fold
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
internal const val PICTURES_FOLDER = "build/screen-pictures"

/** The file of PreferenceNotes, where the app keeps ticks, timers and the last searches. */
private const val DEVICE_NOTES = "device-notes"

/** How often and how long the screen gets to load, move and settle. */
private const val STEPS = 25

/** Further than any page is long. */
private const val LONG_WAY = 100_000f

/** How often, and how many milliseconds apart, a control that isn't there yet is looked for. */
private const val TRIES = 40
private const val PAUSE_MILLIS = 50L

/** Long enough for a press to count as a long one. */
private const val PRESS_PAUSES = 14

/** In how many pieces a finger's way is told. */
private const val SWIPE_STEPS = 12
private val STEP: Duration = Duration.ofMillis(100)

/** Longer than any page waits before it says that an answer takes long. */
private val LONG_WAIT: Duration = Duration.ofSeconds(90)

/** How long one picture of a moving screen lasts, as on a phone. */
private val FRAME: Duration = Duration.ofMillis(16)

/** A phone or tablet. @property qualifiers its size and look, in Android's resource words. */
enum class Device(val qualifiers: String) {
    Phone("w390dp-h844dp-notnight-xhdpi"),
    PhoneNight("w390dp-h844dp-night-xhdpi"),

    /** A whole long page in one picture. */
    TallPhone("w390dp-h2600dp-notnight-xhdpi"),
    TallPhoneNight("w390dp-h2600dp-night-xhdpi"),
    SmallPhone("w320dp-h640dp-notnight-xhdpi"),
    Tablet("w1024dp-h768dp-notnight-hdpi"),
    TabletNight("w1024dp-h768dp-night-hdpi"),
    UprightTablet("w800dp-h1280dp-notnight-mdpi"),

    /** A foldable phone, open. */
    Foldable("w802dp-h802dp-notnight-hdpi"),
    FoldableNight("w802dp-h802dp-night-hdpi"),
    SmallFoldable("w690dp-h829dp-notnight-hdpi"),
}

/**
 * One picture to take.
 *
 * @property searchFor typed into the screen's field and sent, for Search's results.
 * @property typed typed into the screen's field and not sent.
 * @property isAtFoot the page scrolled to its end before the taps.
 * @property taps the names of the controls to press before the picture, in order.
 * @property heldOn the words in a text to press for long, after the taps.
 * @property heldUntil where the finger goes next, so that everything between is selected.
 * @property spoken the words of a paragraph, and what a screen reader picks in that paragraph's own menu.
 * @property tapsOnWords the controls to press once those words are selected.
 * @property scrolledTo the control to move to the top of the screen last, for what is below the first screenful.
 * @property isAfterAWait a minute goes by first, for a page that changes when an answer takes long.
 * @property testPage a page of shared parts instead of the app.
 * @property hasPhoto waits for a photo, which is read once the page is drawn.
 * @property isBent the foldable phone is half open like a book before the taps.
 */
data class Shot(
    val name: String,
    val tab: TopLevelDestination = TopLevelDestination.Home,
    val route: AppRoute? = null,
    val device: Device = Device.Phone,
    val language: String = "en",
    val textSize: Float = 1f,
    val searchFor: String? = null,
    val typed: String? = null,
    val isAtFoot: Boolean = false,
    val taps: List<String> = emptyList(),
    val heldOn: String? = null,
    val heldUntil: String? = null,
    val spoken: Pair<String, String>? = null,
    val tapsOnWords: List<String> = emptyList(),
    val scrolledTo: String? = null,
    val isAfterAWait: Boolean = false,
    val testPage: TestPage? = null,
    val hasPhoto: Boolean = false,
    val isBent: Boolean = false,
)

/** Opens the app on [shot]'s screen as this person and saves the picture. */
fun takePicture(shot: Shot, database: SampleDatabase, isSignedIn: Boolean) {
    val session = FixedSession(isSignedIn)
    val backend = GhemotocBackend.forTesting(session, database, files = SamplePhotos, tables = database, auth = FakeAuth(), website = SampleWords)
    val app = openApp(shot, backend)
    if (shot.isBent) app.bend(isHalfOpen = true)
    shot.searchFor?.let { app.typeAndSend(it) }
    shot.typed?.let { app.typeWords(it) }
    if (shot.isAtFoot || shot.taps.isNotEmpty()) app.measureParts()
    if (shot.isAtFoot) app.scrollToFoot()
    // What came late made the page longer, so its foot is looked for again.
    shot.taps.forEach { words -> app.tapOn(words, whileWaiting = { if (shot.isAtFoot) app.scrollToFoot() }) }
    shot.heldOn?.let { app.holdOn(it, shot.heldUntil) }
    shot.spoken?.let { (words, action) -> app.pickSpoken(words, action) }
    shot.tapsOnWords.forEach { app.tapOn(it) }
    shot.scrolledTo?.let { app.scrollTo(it) }
    if (shot.isAfterAWait) shadowOf(Looper.getMainLooper()).idleFor(LONG_WAIT)
    if (shot.hasPhoto) app.waitForPhotos()
    app.savePicture(shot.name)
    app.close()
}

/** Starts the app on [shot]'s screen, over [backend]. */
fun openApp(shot: Shot, backend: GhemotocBackend): OpenApp {
    // Step 1: the device, before the app starts.
    RuntimeEnvironment.setQualifiers("${shot.language}-${shot.device.qualifiers}")
    RuntimeEnvironment.setFontScale(shot.textSize)
    // Frames follow the clock below. Robolectric's own way moves the clock with every frame, so a
    // screen where something keeps moving would never settle.
    ShadowChoreographer.setPaused(true)
    ShadowChoreographer.setFrameDelay(FRAME)

    pretendSize.value = null
    pretendFold.value = null

    // Step 2: the app, as MainActivity starts it.
    val controller = Robolectric.buildActivity(ComponentActivity::class.java).setup()
    // Each picture is of a phone that remembers nothing, whatever the pictures before it did.
    controller.get().getSharedPreferences(DEVICE_NOTES, Context.MODE_PRIVATE).edit().clear().commit()
    lateinit var navigation: NavHostController
    val showApp: ComponentActivity.() -> Unit = { setContent {
        navigation = rememberNavController()
        val window = LocalWindowInfo.current
        CompositionLocalProvider(LocalGhemotocBackend provides backend, LocalWindowInfo provides remember(window) { MeasuredWindow(window) }) {
            GhemotocTheme {
                when (shot.testPage) {
                    TestPage.Parts -> PartsPage()
                    TestPage.Covers -> CoversPage()
                    TestPage.FloatingTabs -> TabUnderFloatingTabs(shot.tab, backend)
                    null -> PhoneFrame(navigation, pretendFold.value)
                }
            }
        }
    } }
    controller.get().showApp()
    letItSettle()

    // Step 3: the tab, then the screen on top of it. A test page has no tabs to go to.
    if (shot.testPage != null) return OpenApp(controller, showApp)
    if (shot.tab != TopLevelDestination.start) navigation.navigate(shot.tab.route)
    shot.route?.let { navigation.navigate(pushedScreenRoute(MenuPage.of(shot.tab), it)) }
    letItSettle()
    return OpenApp(controller, showApp)
}

/** The window's size as the screens measure it, when a walk makes it narrower; null for its own. */
private val pretendSize = mutableStateOf<IntSize?>(null)

/** Where the phone folds, when a walk bends it; null while it lies flat. */
private val pretendFold = mutableStateOf<Fold?>(null)

/** The app's window with [pretendSize] in place of its own size. */
private class MeasuredWindow(private val real: WindowInfo) : WindowInfo by real {
    override val containerSize: IntSize get() = pretendSize.value ?: real.containerSize
}

/** A listener to everything that happens to a screen, which does nothing. */
private val nothingHappens = object : Application.ActivityLifecycleCallbacks {
    override fun onActivityCreated(activity: Activity, state: Bundle?) = Unit
    override fun onActivityStarted(activity: Activity) = Unit
    override fun onActivityResumed(activity: Activity) = Unit
    override fun onActivityPaused(activity: Activity) = Unit
    override fun onActivityStopped(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) = Unit
    override fun onActivityDestroyed(activity: Activity) = Unit
}

/** The running app, ready to be pictured or used. */
class OpenApp(private val controller: ActivityController<ComponentActivity>, private val showApp: ComponentActivity.() -> Unit = {}) {
    /** The front window: a sheet or a dialog when one is open, else the screen. */
    private val window: View get() = WindowInspector.getGlobalWindowViews().last { it.isShown && composeRootIn(it) != null }

    /** Everything a screen reader finds in the front window. */
    val nodes: Sequence<SemanticsNode> get() = everythingIn(composeRoot(window).semanticsOwner.rootSemanticsNode)

    /** Everything that can be pressed, also under a window in front. */
    val controls: List<SemanticsNode> get() = controlsOnScreen()

    /** What a screen reader offers as headings, from the top. */
    val headings: List<SemanticsNode> get() = nodes.filter { SemanticsProperties.Heading in it.config }.toList()

    /** How tall the screen is. */
    val heightInPixels: Int get() = controller.get().window.decorView.height

    /** Takes the cursor out of a text field, as closing the keyboard does. */
    fun leaveTheField() {
        window.clearFocus()
        letItSettle()
    }

    /** Opens a keyboard of [height] pixels under the window in front, or closes it: the bars it stands on have gone by then. */
    fun openKeyboard(height: Int) {
        val keyboard = WindowInsetsCompat.Builder()
            .setInsets(WindowInsetsCompat.Type.ime(), Insets.of(0, 0, 0, height))
            .setVisible(WindowInsetsCompat.Type.ime(), height > 0)
            .build()
        ViewCompat.dispatchApplyWindowInsets(window.rootView, keyboard)
        letItSettle()
    }

    /** Lets the phone's own bars cover [height] pixels of the page's foot, as an iPhone's tabs do. */
    fun coverTheFoot(height: Int) {
        val bars = WindowInsetsCompat.Builder()
            .setInsets(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, height))
            .build()
        ViewCompat.dispatchApplyWindowInsets(controller.get().window.decorView, bars)
        letItSettle()
        measureParts()
    }

    /** Draws the screen once: Robolectric measures a new screen only then, so its parts are there after it. */
    fun measureParts() {
        val canvas = Canvas(emptyPicture())
        WindowInspector.getGlobalWindowViews().forEach { it.draw(canvas) }
        letItSettle()
    }

    /**
     * Saves the screen, with an open window or menu over it. A page that places itself by the size of
     * its bars is only right the second time it is drawn.
     */
    fun savePicture(name: String) {
        measureParts()
        val picture = emptyPicture()
        WindowInspector.getGlobalWindowViews().forEach { it.draw(Canvas(picture)) }
        WindowInspector.getGlobalWindowViews().mapNotNull(::composeRootIn).forEach { LinesOfFacts.lookAt(it.semanticsOwner.unmergedRootSemanticsNode, name) }
        val density = controller.get().resources.displayMetrics.density
        WindowInspector.getGlobalWindowViews().mapNotNull(::composeRootIn).forEach { app ->
            SpokenNames.lookAt(app.semanticsOwner.rootSemanticsNode, name, density)
        }
        val file = File(PICTURES_FOLDER, "$name.png").apply { parentFile.mkdirs() }
        file.outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    /** As large as the screen. */
    private fun emptyPicture(): Bitmap {
        val screen = controller.get().window.decorView
        return Bitmap.createBitmap(screen.width, screen.height, Bitmap.Config.ARGB_8888)
    }

    /**
     * Gives what a screen needs a few moments to arrive. The reader waits for the saved text settings,
     * which are read in the background, in real time: on a busy computer they come after the first
     * drawing. New parts are measured, and can be found, only once they are drawn, so it draws again.
     *
     * @param isThere whether it has arrived.
     */
    private fun waitFor(isThere: () -> Boolean, whileWaiting: () -> Unit = {}) {
        var triesLeft = TRIES
        while (!isThere() && triesLeft > 0) {
            Thread.sleep(PAUSE_MILLIS)
            letItSettle()
            measureParts()
            whileWaiting()
            triesLeft -= 1
        }
    }

    /** Presses the control called [words], in the window on top when it is there twice. */
    fun tapOn(words: String, whileWaiting: () -> Unit = {}) {
        waitFor({ controlCalled(words) != null }, whileWaiting)
        val control = checkNotNull(controlCalled(words)) {
            "No control called \"$words\"; there are: ${controlsOnScreen().map(::nameOf)}"
        }
        control.config[SemanticsActions.OnClick].action?.invoke()
        letItSettle()
        // What the tap brought is measured, and asks for its answers, only once it is drawn.
        measureParts()
    }

    /**
     * Keeps a finger on [words] in a text until the word is selected.
     *
     * @param until words in the same text that the finger then moves to, or null.
     */
    fun holdOn(words: String, until: String?) {
        pressLongOn(words, until)
        check(nodes.any { SemanticsProperties.PaneTitle in it.config }) { "A long press on \"$words\" selected nothing" }
    }

    /** Keeps a finger on [words] in a text with more to offer, such as a message, and lets go. */
    fun pressLongOn(words: String, until: String? = null) {
        measureParts()
        waitFor({ textWith(words) != null })
        // A page that sizes itself by its bars stands where it should only the second time.
        measureParts()
        val text = checkNotNull(textWith(words)) { "No text with \"$words\"" }
        val start = SystemClock.uptimeMillis()
        val page = window
        page.touch(MotionEvent.ACTION_DOWN, start, text.middleOf(words))
        // Compose times a press in real time, which the app's own clock doesn't move.
        repeat(PRESS_PAUSES) {
            Thread.sleep(PAUSE_MILLIS)
            letItSettle()
        }
        if (until != null) page.touch(MotionEvent.ACTION_MOVE, start, text.middleOf(until))
        page.touch(MotionEvent.ACTION_UP, start, text.middleOf(until ?: words))
        letItSettle()
        measureParts()
    }

    /** Keeps a finger on the control called [words], and runs [meanwhile] before it lets go. */
    fun hold(words: String, meanwhile: () -> Unit) {
        val control = checkNotNull(controlCalled(words)) { "No control called \"$words\"" }
        val finger = control.boundsInWindow.center
        val start = SystemClock.uptimeMillis()
        val page = window
        page.touch(MotionEvent.ACTION_DOWN, start, finger)
        repeat(PRESS_PAUSES) {
            Thread.sleep(PAUSE_MILLIS)
            letItSettle()
        }
        meanwhile()
        page.touch(MotionEvent.ACTION_UP, start, finger)
        letItSettle()
    }

    /**
     * Moves a finger up over the middle of the screen, or down when [dp] is negative.
     *
     * @param beforeItLetsGo runs while the finger is still there.
     */
    fun swipeUp(dp: Int, beforeItLetsGo: () -> Unit = {}) {
        measureParts()
        val page = window
        val way = dp * page.resources.displayMetrics.density
        val from = Offset(page.width / 2f, page.height / 2f + way / 2)
        val start = SystemClock.uptimeMillis()
        page.touch(MotionEvent.ACTION_DOWN, start, from)
        for (step in 1..SWIPE_STEPS) {
            shadowOf(Looper.getMainLooper()).idleFor(FRAME)
            page.touch(MotionEvent.ACTION_MOVE, start, from - Offset(0f, way * step / SWIPE_STEPS))
        }
        letItSettle()
        beforeItLetsGo()
        page.touch(MotionEvent.ACTION_UP, start, from - Offset(0f, way))
        letItSettle()
        measureParts()
    }

    /** Where [words] stand on the screen; the middle of a row that is read as one, such as a message. */
    private fun SemanticsNode.middleOf(words: String): Offset {
        val layouts = mutableListOf<TextLayoutResult>()
        config[SemanticsActions.GetTextLayoutResult].action?.invoke(layouts)
        val layout = layouts.first()
        val place = layout.layoutInput.text.text.withPlainSpaces().indexOf(words.withPlainSpaces())
        return if (place < 0) boundsInWindow.center else layout.getBoundingBox(place).center + positionInWindow
    }

    private fun View.touch(action: Int, start: Long, finger: Offset) {
        // The short way to make an event doesn't say that it is a finger, and Material asks for that.
        val who = MotionEvent.PointerProperties().apply { toolType = MotionEvent.TOOL_TYPE_FINGER }
        val where = MotionEvent.PointerCoords().apply { x = finger.x; y = finger.y; pressure = 1f; size = 1f }
        val event = MotionEvent.obtain(
            start, SystemClock.uptimeMillis(), action, 1, arrayOf(who), arrayOf(where),
            0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0,
        )
        dispatchTouchEvent(event)
        event.recycle()
    }

    /** Does what a screen reader does when somebody picks [action] in the menu of the paragraph with [words]. */
    fun pickSpoken(words: String, action: String) {
        fun offered() = generateSequence(textWith(words)) { it.parent }
            .flatMap { it.config.getOrNull(SemanticsActions.CustomActions).orEmpty() }
            .firstOrNull { it.label == action }
        waitFor({ offered() != null })
        checkNotNull(offered()) { "The paragraph doesn't offer: $action" }.action()
        letItSettle()
    }

    /** The text with [words], once it, or the poem it is a line of, has more to offer than reading. */
    private fun textWith(words: String): SemanticsNode? = nodes.firstOrNull { node ->
        generateSequence(node) { it.parent }.any { SemanticsActions.CustomActions in it.config } &&
            SemanticsActions.GetTextLayoutResult in node.config &&
            node.config.getOrNull(SemanticsProperties.Text).orEmpty().any { words.withPlainSpaces() in it.text.withPlainSpaces() }
    }

    /** Scrolls the page to its end, as a screen reader would. */
    fun scrollToFoot() {
        waitFor({ pageIn() != null })
        pageIn()?.config?.get(SemanticsActions.ScrollBy)?.action?.invoke(0f, LONG_WAY)
        letItSettle()
    }

    /**
     * The page that goes up and down, or null while it isn't there yet. A shelf of covers goes sideways,
     * and a tablet's menu goes up and down too, but the page is wider.
     */
    private fun pageIn(): SemanticsNode? =
        nodes.filter { SemanticsProperties.VerticalScrollAxisRange in it.config && SemanticsActions.ScrollBy in it.config }
            .maxByOrNull { it.size.width }

    /**
     * A photo is read from the disk in real time, which the app's own clock doesn't move. Its file is
     * asked for by one drawing, and what stands under it comes with the next.
     */
    fun waitForPhotos() = repeat(PHOTO_DRAWINGS) {
        Thread.sleep(PHOTO_LOADS)
        letItSettle()
        measureParts()
    }

    /** Moves the page or window in front until the control called [words] is at its top, or as near as the page goes. */
    fun scrollTo(words: String) {
        measureParts()
        val control = checkNotNull(controlCalled(words)) { "No control called \"$words\" to scroll to" }
        val page = generateSequence(control.parent) { it.parent }.first { SemanticsActions.ScrollBy in it.config }
        val distance = control.boundsInRoot.top.takeIf { it > 0 } ?: control.positionInRoot.y
        page.config[SemanticsActions.ScrollBy].action?.invoke(0f, distance - page.positionInRoot.y)
        letItSettle()
    }

    /** The one text field on screen. */
    private fun field(): SemanticsNode = nodes.first { SemanticsActions.SetText in it.config }

    /** Types [words] into the one text field on screen. */
    fun typeWords(words: String) {
        waitFor({ nodes.any { SemanticsActions.SetText in it.config } })
        field().config[SemanticsActions.SetText].action?.invoke(AnnotatedString(words))
        letItSettle()
        // What appears beside the words can be pressed only once it is drawn.
        measureParts()
    }

    /** Types [words] and presses the keyboard's Search key. */
    fun typeAndSend(words: String) {
        typeWords(words)
        field().config[SemanticsActions.OnImeAction].action?.invoke()
        letItSettle()
    }

    /** Makes the screens believe that the window is [widthInDp] wide, as beside another app; null for its own width. */
    fun measureWindowAs(widthInDp: Int?) {
        val screen = controller.get().resources.displayMetrics
        pretendSize.value = widthInDp?.let { IntSize((it * screen.density).toInt(), screen.heightPixels) }
        letItSettle()
        measureParts()
    }

    /** Bends a foldable phone in its middle, like a book, or opens it flat again. */
    fun bend(isHalfOpen: Boolean) {
        val screen = controller.get().resources.configuration
        val middle = (screen.screenWidthDp / 2).dp
        pretendFold.value = if (isHalfOpen) Fold(middle, middle) else null
        letItSettle()
        measureParts()
    }

    /** Presses the phone's own Back. */
    fun pressBack() {
        controller.get().onBackPressedDispatcher.onBackPressed()
        letItSettle()
        measureParts()
    }

    /** Puts another app in front for a moment. */
    fun pauseAndReturn() {
        controller.pause()
        letItSettle()
        controller.resume()
        letItSettle()
    }

    /** What the app asked Android to open last, such as a book in another app. */
    fun startedActivity(): Intent? = shadowOf(controller.get()).nextStartedActivity

    /** The member picks [file] in the window that the app opened last, such as the phone's photos. */
    fun answerWithFile(file: File) {
        val screen = shadowOf(controller.get())
        val window = checkNotNull(screen.nextStartedActivityForResult) { "The app opened no window that gives a file back" }
        screen.receiveResult(window.intent, Activity.RESULT_OK, Intent().setData(Uri.fromFile(file.absoluteFile)))
        letItSettle()
    }

    /** Builds the screen again, as Android does when the phone turns: only what the app keeps is still there. */
    fun turn() {
        // The new screen has to hold the app before it comes to the front, as in MainActivity.onCreate().
        val onCreated = object : Application.ActivityLifecycleCallbacks by nothingHappens {
            override fun onActivityCreated(activity: Activity, state: Bundle?) = (activity as ComponentActivity).showApp()
        }
        val application = controller.get().application
        application.registerActivityLifecycleCallbacks(onCreated)
        RuntimeEnvironment.setQualifiers(if (controller.get().resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE) "+port" else "+land")
        controller.configurationChange()
        controller.visible()
        application.unregisterActivityLifecycleCallbacks(onCreated)
        letItSettle()
    }

    /** Leaves the app. */
    fun close() {
        controller.pause().stop().destroy()
    }
}

/** Runs the app's own clock forward, so loading and page changes finish. */
internal fun letItSettle() = repeat(STEPS) { shadowOf(Looper.getMainLooper()).idleFor(STEP) }

/** The control called [words], or null while there is none; words that end in "…" are the start of a longer text. */
private fun controlCalled(words: String): SemanticsNode? = controlsOnScreen().lastOrNull { control ->
    val names = listOf(nameOf(control), firstWordsOf(control))
    val wanted = words.withPlainSpaces()
    if (wanted.endsWith("…")) names.any { it?.startsWith(wanted.dropLast(1)) == true } else wanted in names
}

/** Everything that can be pressed, the window on top last. */
private fun controlsOnScreen(): List<SemanticsNode> = WindowInspector.getGlobalWindowViews().mapNotNull(::composeRootIn).flatMap { app ->
    everythingIn(app.semanticsOwner.rootSemanticsNode).filter { SemanticsActions.OnClick in it.config }
}

/** What a control is called: its spoken name, or else the first words in it. */
internal fun nameOf(node: SemanticsNode): String? =
    everythingIn(node).firstNotNullOfOrNull { part ->
        part.config.getOrNull(SemanticsProperties.ContentDescription)?.firstOrNull()?.withPlainSpaces()
            ?: part.config.getOrNull(SemanticsProperties.Text)?.firstOrNull()?.text?.withPlainSpaces()
    }

/** A heading keeps two words on one line with a non-breaking space (S1-E16-47); a walk may write a plain one. */
internal fun String.withPlainSpaces(): String = replace('\u00A0', ' ')

/** The first words drawn in a control: the name of a row that also says a fact at its end. */
private fun firstWordsOf(node: SemanticsNode): String? =
    everythingIn(node).firstNotNullOfOrNull { it.config.getOrNull(SemanticsProperties.Text)?.firstOrNull()?.text?.withPlainSpaces() }

/** The view Compose draws the app in. */
private fun composeRoot(view: View): RootForTest = checkNotNull(composeRootIn(view)) { "Compose draws nothing in $view" }

/** The same, or null for a window of Android's own, such as Cut and Copy over chosen words. */
private fun composeRootIn(view: View): RootForTest? =
    view as? RootForTest ?: (view as? ViewGroup)?.children?.firstNotNullOfOrNull(::composeRootIn)

/** [node] and everything inside it, as a screen reader sees it. */
private fun everythingIn(node: SemanticsNode): Sequence<SemanticsNode> =
    sequenceOf(node) + node.children.asSequence().flatMap(::everythingIn)

/** A person who is signed in, or not, for the whole picture. */
internal class FixedSession(isSignedIn: Boolean) : SessionRepository {
    override val signInState: Flow<SignInState> = flowOf(if (isSignedIn) SignInState.SignedIn else SignInState.SignedOut)

    override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
}

/** The photos the sample chapters name, from src/test/pictures/photos; both are drawn, not taken. */
internal object SamplePhotos : FileAddresses {
    override suspend fun signed(bucket: String, path: String, life: KotlinDuration): DataResult<String> =
        DataResult.Success(File("src/test/pictures/photos/$path").toURI().toString())
}
