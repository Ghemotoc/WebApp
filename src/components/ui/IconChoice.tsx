/**
 * IconChoice: "Icon", the 62 icons a forum or a space can show, as a radio group (S1-E20-28;
 * boards F06, F07 and F10 of Website design: forums and spaces).
 *
 * Every button is a real radio button hidden behind a 44 px square, so arrow keys move between the
 * icons and touch works; it is named by its icon. The chosen one gets the 2 px ring of the color
 * choices and its name stands as words under the rows, so the choice never rests on a ring alone
 * (WCAG 1.4.1). The groups are rows under their names; on phones one group is open and the others
 * are folded.
 * Who uses it: the space forms (SpaceForm) and the staff forum form (ForumForm). What it calls:
 * ForumIcon.
 */
import { useId, useState } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { ForumIcon } from '@/components/icons/ForumIcon';
import { forumIconGroups } from '@/lib/forumIcons';
import { cn } from '@/lib/utils';

import { useForumIconsTranslation } from './registerForumIconsTranslations';

/** One icon's radio button and square. */
function IconButton({
  icon,
  name,
  isChosen,
  onChoose,
}: {
  icon: string;
  name: string;
  isChosen: boolean;
  onChoose: () => void;
}) {
  const { t } = useForumIconsTranslation();
  const label = t(`names.${icon}`);
  return (
    <label className="relative inline-flex">
      <input
        type="radio"
        name={name}
        value={icon}
        aria-label={label}
        title={label}
        className="peer absolute inset-0 size-full cursor-pointer appearance-none rounded-field"
        checked={isChosen}
        onChange={onChoose}
      />
      <span
        aria-hidden="true"
        className="pointer-events-none inline-flex size-11 items-center justify-center rounded-field bg-surface text-ink-heading peer-checked:ring-2 peer-checked:ring-heading peer-focus-visible:outline-2 peer-focus-visible:outline-offset-4 peer-focus-visible:outline-focus-ring"
      >
        <ForumIcon name={icon} size={24} />
      </span>
    </label>
  );
}

/** One group's name (a button that folds it on phones) and its row of icons. */
function IconGroup({
  group,
  value,
  radioName,
  isOpen,
  onToggle,
  onChange,
}: {
  group: (typeof forumIconGroups)[number];
  value: string;
  radioName: string;
  isOpen: boolean;
  onToggle: () => void;
  onChange: (icon: string) => void;
}) {
  const { t } = useForumIconsTranslation();
  const rowId = useId();
  const heading = t(`groups.${group.key}`);
  return (
    <div className="flex flex-col gap-2">
      {/* A screen wider than a phone shows every group, so only phones have the fold button. */}
      <span className="type-label text-ink-muted max-md:hidden">{heading}</span>
      <button
        type="button"
        aria-expanded={isOpen}
        aria-controls={rowId}
        onClick={onToggle}
        className="flex min-h-11 items-center justify-between gap-3 border-b border-hairline bg-transparent p-0 text-left type-label text-ink-muted md:hidden"
      >
        {heading}
        <ChevronDownIcon size={16} className={cn(isOpen && 'rotate-180')} />
      </button>
      <div id={rowId} className={cn('flex flex-wrap gap-3', !isOpen && 'max-md:hidden')}>
        {group.icons.map((icon) => (
          <IconButton
            key={icon}
            icon={icon}
            name={radioName}
            isChosen={value === icon}
            onChoose={() => onChange(icon)}
          />
        ))}
      </div>
    </div>
  );
}

/**
 * Renders the choice.
 *
 * @param props.value - the icon picked
 * @param props.onChange - called with the new icon
 * @returns the fieldset
 */
export function IconChoice({
  value,
  onChange,
}: {
  value: string;
  onChange: (icon: string) => void;
}) {
  const { t } = useForumIconsTranslation();
  const radioName = useId();
  // On phones the group that holds the chosen icon starts open.
  const [openKey, setOpenKey] = useState<string>(
    () => forumIconGroups.find((group) => group.icons.some((icon) => icon === value))?.key ?? '',
  );
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0">
      <legend className="mb-2 p-0 type-body font-semibold text-ink-heading">{t('field')}</legend>
      {forumIconGroups.map((group) => (
        <IconGroup
          key={group.key}
          group={group}
          value={value}
          radioName={radioName}
          isOpen={openKey === group.key}
          onToggle={() => setOpenKey((open) => (open === group.key ? '' : group.key))}
          onChange={onChange}
        />
      ))}
      <p aria-live="polite" className="m-0 type-body text-ink-muted">
        {t(`names.${value}`)}
      </p>
    </fieldset>
  );
}
