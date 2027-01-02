/*
 * Adds a relationship from the character whose page is open to another one (S1-E16-28; board E24), or
 * changes one that is there (S1-E16-113; ChangeRelationshipDialog.tsx on the website).
 * Who calls it: CharacterPage.
 * What it calls next: AtlasRepository.addRelationship() and AtlasChangeRepository.changeRelationship();
 * clashWith() and isAlreadyThere() in AtlasRules.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCast
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.AtlasRelationship
import tech.ghemotoc.data.CUSTOM_KIND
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
import tech.ghemotoc.ui.components.TextField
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
import tech.ghemotoc.ui.resources.atlas__connections__add__customHint
import tech.ghemotoc.ui.resources.atlas__connections__add__customLabel
import tech.ghemotoc.ui.resources.atlas__connections__add__failed
import tech.ghemotoc.ui.resources.atlas__connections__add__heading
import tech.ghemotoc.ui.resources.atlas__connections__add__kind
import tech.ghemotoc.ui.resources.atlas__connections__add__labelRequired
import tech.ghemotoc.ui.resources.atlas__connections__add__note
import tech.ghemotoc.ui.resources.atlas__connections__add__notePlaceholder
import tech.ghemotoc.ui.resources.atlas__connections__add__reverseHint
import tech.ghemotoc.ui.resources.atlas__connections__add__reverseLabel
import tech.ghemotoc.ui.resources.atlas__connections__change__changedUndo
import tech.ghemotoc.ui.resources.atlas__connections__change__heading
import tech.ghemotoc.ui.resources.atlas__connections__change__save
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

/** The longest own words and the longest note (the database's limits). */
private const val LONGEST_LABEL = 60
private const val LONGEST_NOTE = 1000

/**
 * What the writer picked and typed.
 *
 * @property label and [reverseLabel] the writer's own words, for a relationship of their own kind.
 * @property isAsking true once Save met a relationship that says the opposite, and the window waits for
 *   "Go back" or "Save anyway".
 * @property isLabelMissing true once Save met a relationship of the writer's own kind without words.
 */
private data class RelationshipDraft(
    val otherId: String,
    val kind: String = relationshipKinds.first(),
    val isOtherWay: Boolean = false,
    val cousinDegree: Int = 1,
    val cousinRemoved: Int = 0,
    val label: String = "",
    val reverseLabel: String = "",
    val note: String = "",
    val isAsking: Boolean = false,
    val isAlreadyThere: Boolean = false,
    val isLabelMissing: Boolean = false,
) {
    /** The relationship as the database takes it. */
    fun newFor(characterId: String): NewRelationship = NewRelationship(
        from = if (isOtherWay) otherId else characterId,
        to = if (isOtherWay) characterId else otherId,
        kind = kind,
        cousinDegree = cousinDegree.takeIf { kind == COUSIN },
        cousinRemoved = cousinRemoved.takeIf { kind == COUSIN },
        customLabel = if (kind == CUSTOM_KIND) label.trim() else "",
        reverseLabel = if (kind == CUSTOM_KIND) reverseLabel.trim() else "",
        note = note.trim(),
    )

    /** Another pick, so what was said about the last one no longer counts. */
    fun changed(change: RelationshipDraft.() -> RelationshipDraft) = 
        change().copy(isAsking = false, isAlreadyThere = false, isLabelMissing = false)

    companion object {
        /** The relationship that is there, as the page of [characterId] reads it. */
        fun of(link: AtlasRelationship, characterId: String) = RelationshipDraft(
            otherId = if (link.from == characterId) link.to else link.from,
            kind = link.kind,
            isOtherWay = link.from != characterId,
            cousinDegree = link.cousinDegree ?: 1,
            cousinRemoved = link.cousinRemoved ?: 0,
            label = link.customLabel,
            reverseLabel = link.reverseLabel,
            note = link.note,
        )

        /** Keeps what was picked and typed while the phone turns. */
        val Saver = listSaver<RelationshipDraft, Any>(
            save = { listOf(it.otherId, it.kind, it.isOtherWay, it.cousinDegree, it.cousinRemoved, it.label, it.reverseLabel, it.note) },
            restore = {
                RelationshipDraft(
                    it[0] as String,
                    it[1] as String,
                    it[2] as Boolean,
                    it[3] as Int,
                    it[4] as Int,
                    label = it[LABEL_PLACE] as String,
                    reverseLabel = it[LABEL_PLACE + 1] as String,
                    note = it[LABEL_PLACE + 2] as String,
                )
            },
        )

        private const val LABEL_PLACE = 5
    }
}

/** What [AtlasRelationship] holds, as the writer would send it. */
private fun AtlasRelationship.asNew() =
    NewRelationship(from, to, kind, customLabel, cousinDegree, cousinRemoved, reverseLabel, note)

/**
 * The window.
 *
 * @param character whose page is open; a new relationship starts from them.
 * @param changing the relationship to change, or null to add one. The two people stay the same.
 */
@Composable
internal fun RelationshipWindow(
    character: AtlasCharacter,
    cast: AtlasCast,
    model: AtlasPageModel<CharacterContent>,
    changing: AtlasRelationship? = null,
    onClose: () -> Unit,
) {
    val others = cast.characters.filter { it.id != character.id }
    val title = stringResource(if (changing == null) Res.string.atlas__connections__add__heading else Res.string.atlas__connections__change__heading)
    if (others.isEmpty()) {
        WindowPage(title, onClose) { WindowText(stringResource(Res.string.atlas__connections__noCharacters)) }
        return
    }
    val saving by model.saving.collectAsStateWithLifecycle()
    var draft by rememberSaveable(stateSaver = RelationshipDraft.Saver) {
        mutableStateOf(changing?.let { RelationshipDraft.of(it, character.id) } ?: RelationshipDraft(others.first().id))
    }
    val new = draft.newFor(character.id)
    // The relationship being changed is no double of itself.
    val existing = cast.relationships.filter { it.id != changing?.id }
    val clash = clashWith(new, existing)
    val send = sendRelationship(new, changing, model, onClose)
    val check = {
        val isThere = isAlreadyThere(new, existing)
        when {
            new == changing?.asNew() -> onClose()
            new.kind == CUSTOM_KIND && new.customLabel.isEmpty() -> draft = draft.copy(isLabelMissing = true)
            isThere || clash != null -> draft = draft.copy(isAlreadyThere = isThere, isAsking = !isThere)
            else -> send()
        }
    }
    WindowPage(
        title,
        onClose,
        buttons = {
            val save = stringResource(if (changing == null) Res.string.atlas__connections__add__button else Res.string.atlas__connections__change__save)
            SaveButtons(save, draft.isAsking, saving.isBusy, onSave = check, onSaveAnyway = send, onGoBack = { draft = draft.copy(isAsking = false) })
        },
        problem = when {
            draft.isAlreadyThere -> stringResource(Res.string.atlas__connections__add__alreadyThere)
            else -> failureWords(saving.failure, Res.string.atlas__connections__add__failed)
        },
    ) {
        val names = CastNames(cast.characters)
        RelationshipFields(draft, others, canPickPerson = changing == null) { draft = it }
        if (draft.kind == CUSTOM_KIND) OwnWords(draft, names.nameOf(new.from), names.nameOf(new.to)) { draft = it }
        if (draft.isAsking && clash != null) ClashNote(clash, new, names) else SentencePreview(new, character, names)
        TextField(
            stringResource(Res.string.atlas__connections__add__note),
            draft.note,
            onValueChange = { draft = draft.copy(note = it.take(LONGEST_NOTE)) },
            placeholder = stringResource(Res.string.atlas__connections__add__notePlaceholder),
            minLines = 2,
        )
    }
}

/** Adds [new], or puts it in the place of [changing] with a way back. */
@Composable
private fun sendRelationship(
    new: NewRelationship,
    changing: AtlasRelationship?,
    model: AtlasPageModel<CharacterContent>,
    onClose: () -> Unit,
): () -> Unit {
    val backend = LocalGhemotocBackend.current
    if (changing == null) return { model.save({ backend.atlas.addRelationship(new) }) { onClose() } }
    val changes = backend.atlasChanges
    return {
        model.saveWithUndo(
            Res.string.atlas__connections__change__changedUndo,
            change = { changes.changeRelationship(changing.id, new) },
            putBack = { changes.changeRelationship(changing.id, changing.asNew()) },
            onSaved = onClose,
        )
    }
}

/** The writer's own words for it, and how it reads from the other side (G10b on the website). */
@Composable
private fun OwnWords(draft: RelationshipDraft, from: String, to: String, onChange: (RelationshipDraft) -> Unit) {
    TextField(
        stringResource(Res.string.atlas__connections__add__customLabel, from, to),
        draft.label,
        onValueChange = { onChange(draft.changed { copy(label = it.take(LONGEST_LABEL)) }) },
        hint = stringResource(Res.string.atlas__connections__add__customHint),
        problem = if (draft.isLabelMissing) stringResource(Res.string.atlas__connections__add__labelRequired) else null,
    )
    TextField(
        stringResource(Res.string.atlas__connections__add__reverseLabel, to, from),
        draft.reverseLabel,
        onValueChange = { onChange(draft.changed { copy(reverseLabel = it.take(LONGEST_LABEL)) }) },
        hint = stringResource(Res.string.atlas__connections__add__reverseHint, to),
    )
}

/** Who, which relationship, and which way round it reads. */
@Composable
private fun RelationshipFields(
    draft: RelationshipDraft,
    others: List<AtlasCharacter>,
    canPickPerson: Boolean,
    onChange: (RelationshipDraft) -> Unit,
) {
    val people = others.map { PickChoice(it.id, it.name) }
    val kinds = (relationshipKinds + CUSTOM_KIND).map { PickChoice(it, stringResource(relationshipKindName(it))) }
    Column {
        if (canPickPerson) {
            PickRow(stringResource(Res.string.appAtlas__person), people, draft.otherId) { id -> onChange(draft.changed { copy(otherId = id) }) }
        }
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
private fun SentencePreview(new: NewRelationship, character: AtlasCharacter, names: CastNames) {
    // Without the writer's own words there is no sentence yet.
    if (new.kind != CUSTOM_KIND || new.customLabel.isNotEmpty()) HintLine(relationshipSentence(new.asLink(), character.id, names))
}

/** The database's shape of a relationship that isn't saved yet. */
private fun NewRelationship.asLink(): AtlasRelationship =
    AtlasRelationship(
        from = from,
        to = to,
        kind = kind,
        customLabel = customLabel,
        reverseLabel = reverseLabel,
        cousinDegree = cousinDegree,
        cousinRemoved = cousinRemoved,
    )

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

/** [save]; after a clash "Go back" is the main button. */
@Composable
private fun SaveButtons(
    save: String,
    isAsking: Boolean,
    isBusy: Boolean,
    onSave: () -> Unit,
    onSaveAnyway: () -> Unit,
    onGoBack: () -> Unit,
) {
    if (isAsking) {
        MainButton(stringResource(Res.string.atlas__connections__clash__back), onGoBack)
        QuietButton(stringResource(Res.string.atlas__connections__clash__save), onSaveAnyway)
    } else {
        MainButton(save, onSave, isResting = isBusy)
    }
}
