/*
 * A field whose value is picked from a list, such as the month of a birthday (S1-E16-17b).
 * Who calls it: BirthDateFields.
 * What it calls next: FieldFrame, so it looks like the fields beside it.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.error
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The closed field.
 *
 * @param shown the picked value, or what to pick.
 * @param isChosen false while [shown] only says what to pick.
 * @param spokenName the field's name with its value.
 * @param problem what to fix; it colors the edge and screen readers say it.
 * @param onOpen opens the list.
 */
@Composable
fun PickField(
    shown: String,
    isChosen: Boolean,
    spokenName: String,
    modifier: Modifier = Modifier,
    problem: String? = null,
    onOpen: () -> Unit,
) {
    val colors = GhemotocTokens.colors
    Box(
        modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .clickable(role = Role.DropdownList, onClick = onOpen)
            .semantics {
                contentDescription = spokenName
                if (problem != null) error(problem)
            },
    ) {
        FieldFrame(hasProblem = problem != null, isFocused = false) {
            Row(
                horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    shown,
                    Modifier.weight(1f).clearAndSetSemantics { },
                    style = GhemotocText.body,
                    color = if (isChosen) colors.ink else colors.meta,
                )
                DownChevron(colors.heading)
            }
        }
    }
}
