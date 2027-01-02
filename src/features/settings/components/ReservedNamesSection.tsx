/**
 * ReservedNamesSection: the names nobody can take as a username or pen name, and adding or freeing
 * one (stories S1-E11-03 and S1-E2-04; board AdminSettings, "Reserved names").
 *
 * First come the members whose name holds a staff title already (S1-E18-62), because the list of titles
 * is long: nothing changes by itself, staff open the account and decide.
 *
 * The platform's own names (reason "system") are listed but can't be freed. Who shows it:
 * SettingsPage. What it calls: useNameRules (shared with NameWordsSection).
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';

import type { MatchRule, NameLikeStaff, ReservedName } from '../api/nameRules';
import type { NameRulesState } from '../hooks/useNameRules';

import { SettingsSection } from './SettingsSection';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** The match rules a staff member can pick for a reserved name. */
const nameRules: MatchRule[] = ['whole_name', 'whole_word', 'anywhere'];

/**
 * One reserved name: the name, how it matches, and Free for the ones staff added.
 *
 * @returns the list item
 */
function ReservedNameItem({ name, state }: { name: ReservedName; state: NameRulesState }) {
  const { t } = useTranslation('settings');
  return (
    <li className="flex flex-wrap items-center justify-between gap-2 border-t border-border pt-2 first:border-t-0 first:pt-0">
      <span className="type-body text-ink">
        <span className="font-semibold">{name.name}</span>{' '}
        <span className="text-ink-muted">
          · {t(`names.rules.${name.matchRule}`)}
          {name.isSystem && ` · ${t('names.system')}`}
        </span>
      </span>
      {!name.isSystem && (
        <Button
          variant="secondary"
          disabled={state.isChanging}
          onClick={() =>
            void state.change({ kind: 'remove_name', id: name.id }).catch(errorShownByHook)
          }
        >
          {t('names.remove', { name: name.name })}
        </Button>
      )}
    </li>
  );
}

/**
 * The form that reserves a new name.
 *
 * @returns the form
 */
function AddReservedName({ state }: { state: NameRulesState }) {
  const { t } = useTranslation('settings');
  const [name, setName] = useState('');
  const [matchRule, setMatchRule] = useState<MatchRule>('whole_name');

  /** Reserves the typed name and clears the field once it is saved. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    if (name.trim() === '') return;
    void state
      .change({ kind: 'add_name', name: name.trim(), matchRule })
      .then(() => setName(''))
      .catch(errorShownByHook);
  }

  return (
    <form
      onSubmit={handleSubmit}
      className="flex flex-wrap items-end gap-3"
      aria-label={t('names.addLabel')}
    >
      <div className="min-w-0 flex-1 basis-[200px]">
        <TextInput
          id="reserved-name-new"
          label={t('names.addLabel')}
          value={name}
          onChange={(event) => setName(event.target.value)}
        />
      </div>
      <Select
        id="reserved-name-rule"
        label={t('names.matchLabel')}
        isLabelVisible
        value={matchRule}
        onChange={(value) => setMatchRule(value as MatchRule)}
        options={nameRules.map((rule) => ({ value: rule, label: t(`names.rules.${rule}`) }))}
      />
      <Button type="submit" disabled={state.isChanging || name.trim() === ''}>
        {t('names.add')}
      </Button>
    </form>
  );
}

/**
 * The members' names that hold a staff title, each a link to the account.
 *
 * @param props.names - the names, or undefined while they are read
 * @returns the heading with the list, or one line when there are none; nothing while it loads
 */
function NamesLikeStaff({ names }: { names: NameLikeStaff[] | undefined }) {
  const { t } = useTranslation('settings');
  if (names === undefined) return null;
  return (
    <div className="flex flex-col gap-2">
      <h3 className="m-0 type-body font-bold text-ink-heading">{t('names.likeStaff.heading')}</h3>
      <p className="m-0 type-body text-ink-muted">
        {t(names.length === 0 ? 'names.likeStaff.empty' : 'names.likeStaff.intro')}
      </p>
      {names.length > 0 && (
        <ul
          className="m-0 flex list-none flex-col gap-2 p-0"
          aria-label={t('names.likeStaff.heading')}
        >
          {names.map((name) => (
            <li key={`${name.userId}-${name.kind}`} className="type-body text-ink">
              <Link
                to={`/staff/users/${name.userId}`}
                className="text-link underline wrap-anywhere"
              >
                <bdi>{name.name}</bdi>
              </Link>{' '}
              <span className="text-ink-muted">· {t(`names.likeStaff.${name.kind}`)}</span>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

/**
 * Renders the section.
 *
 * @param props.state - the name rules hook's state
 * @returns the names and the add form
 */
export function ReservedNamesSection({ state }: { state: NameRulesState }) {
  const { t } = useTranslation('settings');
  return (
    <SettingsSection id="names" heading={t('sections.names')} intro={t('names.intro')}>
      <NamesLikeStaff names={state.namesLikeStaff} />
      <AddReservedName state={state} />
      <ul className="m-0 flex list-none flex-col gap-2 p-0" aria-label={t('names.listLabel')}>
        {state.names.map((name) => (
          <ReservedNameItem key={name.id} name={name} state={state} />
        ))}
      </ul>
    </SettingsSection>
  );
}
