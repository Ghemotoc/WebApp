/**
 * CharacterIdentityFields: the name, role, gender and "In a line" at the top of a character
 * sheet's Basics (stories S1-E17-08 and S1-E17-09; bundle G10a adds "In a line", the character
 * in one line that the cast cards and the sheet's header show under the name). The role decides
 * the group the character is listed in. The gender is optional and only picks family words
 * (mother, son, brother) on the relationships and the family tree (bundle GAPS-3).
 *
 * While the character still has the name it started with, "Find a name" leads to the names' pages,
 * and the name picked there comes back into the field (S1-E21-10).
 *
 * Who uses it: CharacterSheet. What it calls: PlanTextField and PlanSelectField with the save it
 * is given.
 */
import { useLocation } from 'react-router';

import {
  characterGenders,
  characterRoles,
  type CharacterChange,
  type CharacterGender,
  type StoryCharacter,
} from '../api/characters';
import { suggestedNameFrom } from '../hooks/useFocusNewItem';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { FindNameLink } from './FindNameLink';
import { PlanSelectField } from './PlanSelectField';
import { PlanTextField } from './PlanTextField';

/** What the fields need. */
interface CharacterIdentityFieldsProps {
  /** The character's story. */
  slug: string;
  character: StoryCharacter;
  /** Saves one change; throws when it can't. */
  saveChange: (change: CharacterChange) => Promise<void>;
}

/**
 * The name, and "Find a name" while it is still the one every new character starts with.
 *
 * @returns the field and the link
 */
function NameField({ slug, character, saveChange }: CharacterIdentityFieldsProps) {
  const { t } = useAtlasTranslation();
  const { state } = useLocation();
  // A name the writer gave is never written over, also after a reload.
  const isNameless = character.name === t('characters.newName');
  return (
    <PlanTextField
      id="atlas-character-name"
      label={t('characters.name')}
      maxLength={120}
      isValid={(name) => name.trim() !== ''}
      invalidMessage={t('characters.nameRequired')}
      savedValue={character.name}
      suggestedValue={isNameless ? suggestedNameFrom(state) : undefined}
      link={isNameless && <FindNameLink storySlug={slug} characterId={character.id} />}
      save={async (name) => saveChange({ name })}
    />
  );
}

/**
 * Renders the fields.
 *
 * @returns the name box, the role and gender drop-downs and the one-line summary
 */
export function CharacterIdentityFields({
  slug,
  character,
  saveChange,
}: CharacterIdentityFieldsProps) {
  const { t } = useAtlasTranslation();
  return (
    // Two columns from 768 px, like the group's own fields under it (board E23): the name and the
    // role, then the gender, then "In a line" across both.
    <div className="grid gap-x-6 gap-y-4 md:grid-cols-2">
      <NameField slug={slug} character={character} saveChange={saveChange} />
      <PlanSelectField
        id="atlas-character-role"
        label={t('characters.roleLabel')}
        options={characterRoles.map((role) => ({
          value: role,
          label: t(`characters.role.${role}`),
        }))}
        savedValue={character.role}
        save={async (role) => saveChange({ role: role as StoryCharacter['role'] })}
      />
      <PlanSelectField
        id="atlas-character-gender"
        label={t('characters.genderLabel')}
        hint={t('characters.genderHint')}
        options={[
          { value: '', label: t('characters.gender.none') },
          ...characterGenders.map((gender) => ({
            value: gender,
            label: t(`characters.gender.${gender}`),
          })),
        ]}
        savedValue={character.gender ?? ''}
        save={async (gender) => saveChange({ gender: gender as CharacterGender | '' })}
      />
      <div className="min-w-0 md:col-span-2">
        <PlanTextField
          id="atlas-character-summary"
          label={t('characters.fields.summary')}
          hint={t('characters.hints.summary')}
          maxLength={200}
          savedValue={character.sheet.summary ?? ''}
          save={async (summary) => saveChange({ sheet: { summary } })}
        />
      </div>
    </div>
  );
}
