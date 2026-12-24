/*
 * The three tips a new member finds on Home for the first two weeks (S1-E16-18a; board A16). The
 * same tips, days and staff switch as on the website (src/features/tips).
 * Who calls it: HomeRepository reads and closes them; HomeList draws the card.
 * What it calls next: my_member_hints() and close_member_hint(); the rows open Browse or the
 * website's writing pages.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import kotlin.time.Instant
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__commentsTip
import tech.ghemotoc.ui.resources.appHome__genresInSearch
import tech.ghemotoc.ui.resources.appHome__hideTips
import tech.ghemotoc.ui.resources.appHome__statsTip
import tech.ghemotoc.ui.resources.editor__recipe__tips
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The database's name for Home's tips. */
internal const val HOME_TIPS = "home_tips"

/** The last day of the tips; day 1 is the day of joining (the website's homeBoxLastDay). */
private const val LAST_DAY = 14

/**
 * What the database says about a member's tips.
 *
 * @property isShown the staff switch.
 * @property joinedOn the day the account was made, such as "2026-12-20", in Romania's time.
 * @property today the database's own day, so the rule agrees with it.
 */
@Serializable
data class MemberHintsAnswer(
    @SerialName("is_shown") val isShown: Boolean = false,
    @SerialName("joined_on") val joinedOn: String? = null,
    val today: String = "",
    val hints: List<MemberHintAnswer> = emptyList(),
)

/** One tip the member has met. @property isClosed true once it was hidden for good. */
@Serializable
data class MemberHintAnswer(val key: String, @SerialName("is_closed") val isClosed: Boolean = false)

/** True from the day of joining to day 14, until the member hides the tips. */
fun areHomeTipsDue(answer: MemberHintsAnswer): Boolean {
    if (!answer.isShown) return false
    if (answer.hints.any { it.key == HOME_TIPS && it.isClosed }) return false
    // Both days are read at midnight UTC, so a change of clocks never adds or loses an hour.
    val joined = answer.joinedOn?.let(::midnight) ?: return false
    val today = midnight(answer.today) ?: return false
    val dayNumber = (today - joined).inWholeDays + 1
    return dayNumber in 1..LAST_DAY
}

/** The start of [day], or null when it isn't a day. */
private fun midnight(day: String): Instant? = Instant.parseOrNull("${day}T00:00:00Z")

/** What a tap on the tips does. */
class HomeTipActions(
    val openGenres: () -> Unit,
    val openStorySettings: () -> Unit,
    val openStats: () -> Unit,
    val hide: () -> Unit,
)

/** The card: its name with Hide beside it, then three rows. */
@Composable
internal fun HomeTipsCard(actions: HomeTipActions) {
    val colors = GhemotocTokens.colors
    ContentCard(color = colors.cardSky, gap = GhemotocSpace.none) {
        Row(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                stringResource(Res.string.editor__recipe__tips),
                Modifier.weight(1f).semantics { heading() },
                style = GhemotocText.titleCard,
                color = colors.onCard,
            )
            LinkButton(stringResource(Res.string.appHome__hideTips), actions.hide)
        }
        Column {
            SettingRow(stringResource(Res.string.appHome__genresInSearch), actions.openGenres, color = colors.onCard)
            SettingRow(stringResource(Res.string.appHome__commentsTip), actions.openStorySettings, color = colors.onCard)
            CompositionLocalProvider(LocalHasLineUnder provides false) {
                SettingRow(stringResource(Res.string.appHome__statsTip), actions.openStats, color = colors.onCard)
            }
        }
    }
}
