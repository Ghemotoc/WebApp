/*
 * Adds a relationship from the character whose page is open to another one (S1-E16-28; board E24).
 * Who calls it: CharacterPage.
 * What it calls next: AtlasRepository.addRelationship(); clashWith() and isAlreadyThere() in AtlasRules.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCast
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.AtlasRelationship
import tech.ghemotoc.data.NewRelationship
import tech.ghemotoc.data.clashWith
import tech.ghemotoc.data.isAlreadyThere
import tech.ghemotoc.data.relationshipKinds
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__person
import tech.ghemotoc.ui.resources.atlas__connections__add__alreadyThere
import tech.ghemotoc.ui.resources.atlas__connections__add__button
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinDegree
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinDegree1
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinDegree2
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinDegree3
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinRemoved
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinRemoved0
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinRemoved1
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinRemoved2
import tech.ghemotoc.ui.resources.atlas__connections__add__cousinRemoved3
import tech.ghemotoc.ui.resources.atlas__connections__add__failed
import tech.ghemotoc.ui.resources.atlas__connections__add__heading
import tech.ghemotoc.ui.resources.atlas__connections__add__kind
import tech.ghemotoc.ui.resources.atlas__connections__clash__back
import tech.ghemotoc.ui.resources.atlas__connections__clash__explain
import tech.ghemotoc.ui.resources.atlas__connections__clash__save
import tech.ghemotoc.ui.resources.atlas__connections__clash__title
import tech.ghemotoc.ui.resources.atlas__connections__noCharacters
import tech.ghemotoc.ui.resources.atlas__connections__otherWay
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The kind that also needs to know which cousin. */
private const val COUSIN = "cousin_of"

/**
 * What the writer picked. @property isAsking true once Save met a relationship that says the
 * opposite, and the window waits for "Go back" or "Save anyway".
 */
private data class RelationshipDraft(
    val otherId: String,
    val kind: String = relationshipKinds.first(),
    val isOtherWay: Boolean = false,
    val cousinDegree: Int = 1,
    val cousinRemoved: Int = 0,
    val isAsking: Boolean = false,
    val isAlreadyThere: Boolean = false,
) {
    /** The relationship as the database takes it. */
    fun newFor(characterId: String): NewRelationship = NewRelationship(
        from = if (isOtherWay) otherId else characterId,
        to = if (isOtherWay) characterId else otherId,
        kind = kind,
        cousinDegree = cousinDegree.takeIf { kind == COUSIN },
        cousinRemoved = cousinRemoved.takeIf { kind == COUSIN },
    )

    /** Another pick, so what was said about the last one no longer counts. */
    fun changed(change: RelationshipDraft.() -> RelationshipDraft) = change().copy(isAsking = false, isAlreadyThere = false)
}

/** The window. @param character whose page is open; the relationship starts from them. */
@Composable
internal fun RelationshipWindow(character: AtlasCharacter, cast: AtlasCast, model: AtlasPageModel<CharacterContent>, onClose: () -> Unit) {
    val others = cast.characters.filter { it.id != character.id }
    if (others.isEmpty()) {
        WindowPage(stringResource(Res.string.atlas__connections__add__heading), onClose) {
            WindowText(stringResource(Res.string.atlas__connections__noCharacters))
        }
        return
    }
    val atlas = LocalGhemotocBackend.current.atlas
    val saving by model.saving.collectAsStateWithLifecycle()
    var draft by remember { mutableStateOf(RelationshipDraft(others.first().id)) }
    val new = draft.newFor(character.id)
    val clash = clashWith(new, cast.relationships)
    val send = { model.save({ atlas.addRelationship(new) }) { onClose() } }
    val check = {
        val isThere = isAlreadyThere(new, cast.relationships)
        if (isThere || clash != null) draft = draft.copy(isAlreadyThere = isThere, isAsking = !isThere) else send()
    }
    WindowPage(
        stringResource(Res.string.atlas__connections__add__heading),
        onClose,
        buttons = { SaveButtons(draft.isAsking, saving.isBusy, onSave = check, onSaveAnyway = send, onGoBack = { draft = draft.copy(isAsking = false) }) },
        problem = when {
            draft.isAlreadyThere -> stringResource(Res.string.atlas__connections__add__alreadyThere)
            else -> failureWords(saving.failure, Res.string.atlas__connections__add__failed)
        },
    ) {
        RelationshipFields(draft, others) { draft = it }
        val names = CastNames(cast.characters)
        if (draft.isAsking && clash != null) ClashNote(clash, new, names) else SentencePreview(new, character, names)
    }
}

/** Who, which relationship, and which way round it reads. */
@Composable
private fun RelationshipFields(draft: RelationshipDraft, others: List<AtlasCharacter>, onChange: (RelationshipDraft) -> Unit) {
    val people = others.map { PickChoice(it.id, it.name) }
    val kinds = relationshipKinds.map { PickChoice(it, stringResource(relationshipKindName(it))) }
    Column {
        PickRow(stringResource(Res.string.appAtlas__person), people, draft.otherId) { id -> onChange(draft.changed { copy(otherId = id) }) }
        PickRow(stringResource(Res.string.atlas__connections__add__kind), kinds, draft.kind) { kind -> onChange(draft.changed { copy(kind = kind) }) }
        if (draft.kind == COUSIN) CousinFields(draft, onChange)
        LastRow {
            SwitchRow(
                stringResource(Res.string.atlas__connections__otherWay),
                hint = null,
                draft.isOtherWay,
                onChange = { isOn -> onChange(draft.changed { copy(isOtherWay = isOn) }) },
            )
        }
    }
}

/** Which cousin, and how many generations apart. */
@Composable
private fun CousinFields(draft: RelationshipDraft, onChange: (RelationshipDraft) -> Unit) {
    val degrees = listOf(
        Res.string.atlas__connections__add__cousinDegree1,
        Res.string.atlas__connections__add__cousinDegree2,
        Res.string.atlas__connections__add__cousinDegree3,
    ).mapIndexed { place, name -> PickChoice(place + 1, stringResource(name)) }
    val generations = listOf(
        Res.string.atlas__connections__add__cousinRemoved0,
        Res.string.atlas__connections__add__cousinRemoved1,
        Res.string.atlas__connections__add__cousinRemoved2,
        Res.string.atlas__connections__add__cousinRemoved3,
    ).mapIndexed { place, name -> PickChoice(place, stringResource(name)) }
    PickRow(stringResource(Res.string.atlas__connections__add__cousinDegree), degrees, draft.cousinDegree) { degree ->
        onChange(draft.changed { copy(cousinDegree = degree) })
    }
    PickRow(stringResource(Res.string.atlas__connections__add__cousinRemoved), generations, draft.cousinRemoved) { removed ->
        onChange(draft.changed { copy(cousinRemoved = removed) })
    }
}

/** "Ana is the parent of Dan": what the picks say, before they are saved. */
@Composable
private fun SentencePreview(new: NewRelationship, character: AtlasCharacter, names: CastNames) =
    HintLine(relationshipSentence(new.asLink(), character.id, names))

/** The database's shape of a relationship that isn't saved yet. */
private fun NewRelationship.asLink(): AtlasRelationship =
    AtlasRelationship(from = from, to = to, kind = kind, cousinDegree = cousinDegree, cousinRemoved = cousinRemoved)

/** Both sentences stand in the note, so the writer sees what doesn't fit together. */
@Composable
private fun ClashNote(clash: AtlasRelationship, new: NewRelationship, names: CastNames) {
    val existing = relationshipSentence(clash, clash.from, names)
    val proposed = relationshipSentence(new.asLink(), new.from, names)
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        ProblemLine(stringResource(Res.string.atlas__connections__clash__title))
        Text(
            stringResource(Res.string.atlas__connections__clash__explain, existing, proposed),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
        )
    }
}

/** "Add"; after a clash "Go back" is the main button. */
@Composable
private fun SaveButtons(isAsking: Boolean, isBusy: Boolean, onSave: () -> Unit, onSaveAnyway: () -> Unit, onGoBack: () -> Unit) {
    if (isAsking) {
        MainButton(stringResource(Res.string.atlas__connections__clash__back), onGoBack)
        QuietButton(stringResource(Res.string.atlas__connections__clash__save), onSaveAnyway)
    } else {
        MainButton(stringResource(Res.string.atlas__connections__add__button), onSave, isResting = isBusy)
    }
}
