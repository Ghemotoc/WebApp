/**
 * BlockSharedFields: the fields of a block that are the same in both languages: the key dates,
 * the age groups who can enter and the Rules link (story S1-E11-14; bundle CONTESTS-13a1).
 *
 * Part a2a adds how a Featured stories block picks its stories (FeaturedFields). BOOKS-A10 adds
 * the hero's link (where its buttons go) and its live count switch (HeroFields). LANDING-CTA adds
 * the hero's product picture and its direct button (HeroShowcaseFields). S1-E11-92 adds a band's
 * tint and the closing band's offer line, S1-E11-93 its picture and the Atlas map's link.
 * Dates are plain dates in Romanian time, shown without a countdown (no countdown timers, plan
 * 13a1). The Rules link is one of our own pages ("/help/contest-rules") or an https address; the
 * database checks it before publishing.
 * Who shows it: BlockCard, under the two language columns. What it calls: nothing on the server.
 */
import type { ReactNode } from 'react';

import { Chip } from '@/components/ui/Chip';
import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import type { FieldProblem } from '@/features/website/api/websiteContentStore';
import { placeIconNames } from '@/lib/place-icons';
import {
  landingAgeGroups,
  landingClosingPictures,
  landingLinkKinds,
  landingTintKinds,
  landingTints,
  type LandingBlock,
} from '@/schemas/landingPages';

import { problemFor } from '../../lib/problemLabels';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { FeaturedFields } from './FeaturedFields';
import { HeroShowcaseFields } from './HeroShowcaseFields';

/** What the fields need. */
interface BlockSharedFieldsProps {
  block: LandingBlock;
  index: number;
  problems: readonly FieldProblem[];
  onChange: (block: LandingBlock) => void;
}

/** The product pictures whose hero is a tinted band, so staff pick its tint. */
const tintedShowcases: readonly string[] = ['tool', 'who_can_read', 'words_card', 'fluff'];

/** The three key dates, in the order they happen, with their labels' keys. */
const dateParts = [
  { part: 'entries_open', labelKey: 'dates.entriesOpen' },
  { part: 'entries_close', labelKey: 'dates.entriesClose' },
  { part: 'results', labelKey: 'dates.results' },
] as const;

/**
 * The key dates: entries open, entries close and results.
 *
 * @returns the three date fields and the server's problem, if any
 */
function KeyDatesFields({ block, index, problems, onChange }: BlockSharedFieldsProps) {
  const { t } = useLandingPageTranslation();
  const dates = block.dates ?? { entries_open: '', entries_close: '', results: '' };
  const problem = problemFor(problems, `blocks.${index}.dates`);
  return (
    <fieldset className="m-0 flex flex-col gap-2 border-0 p-0">
      <legend className="mb-2 p-0 type-body font-semibold text-ink">
        {t('editor.datesLegend')}
      </legend>
      <div className="flex flex-wrap gap-4">
        {dateParts.map(({ part, labelKey }) => (
          <div key={part} className="w-[200px]">
            <TextInput
              id={`landing-b${index}-${part}`}
              type="date"
              label={t(labelKey)}
              value={dates[part]}
              aria-invalid={problem === null ? undefined : true}
              onChange={(event) =>
                onChange({ ...block, dates: { ...dates, [part]: event.target.value } })
              }
            />
          </div>
        ))}
      </div>
      {problem !== null && (
        <p className="m-0 type-body text-destructive">{t(`editor.problems.dates_${problem}`)}</p>
      )}
    </fieldset>
  );
}

/**
 * The age groups who can enter, as toggle chips.
 *
 * @returns the chips and the server's problem, if any
 */
function AgeGroupFields({ block, index, problems, onChange }: BlockSharedFieldsProps) {
  const { t } = useLandingPageTranslation();
  const chosen = block.age_groups ?? [];
  const problem = problemFor(problems, `blocks.${index}.age_groups`);
  return (
    <fieldset className="m-0 flex flex-col gap-2 border-0 p-0">
      <legend className="mb-2 p-0 type-body font-semibold text-ink">{t('ageGroupsLabel')}</legend>
      <div className="flex flex-wrap gap-2">
        {landingAgeGroups.map((group) => (
          <Chip
            key={group}
            isPressed={chosen.includes(group)}
            onPressedChange={(isPressed) => {
              // Keep the platform order, whatever order the admin ticks them in.
              const next = landingAgeGroups.filter((each) =>
                each === group ? isPressed : chosen.includes(each),
              );
              onChange({ ...block, age_groups: next });
            }}
          >
            {t(`ageGroups.${group}`)}
          </Chip>
        ))}
      </div>
      {problem !== null && (
        <p className="m-0 type-body text-destructive">{t('editor.problems.age_groups')}</p>
      )}
    </fieldset>
  );
}

/**
 * The address a Rules block or a call to action links to (S1-E11-34 added the call to action).
 *
 * @returns the field
 */
function LinkField({ block, index, problems, onChange }: BlockSharedFieldsProps) {
  const { t } = useLandingPageTranslation();
  const problem = problemFor(problems, `blocks.${index}.link`);
  return (
    <div className="w-full max-w-[480px]">
      <TextInput
        id={`landing-b${index}-link`}
        label={t('editor.fields.link')}
        hint={t('editor.linkHint')}
        value={block.link ?? ''}
        errorMessage={problem === null ? undefined : t(`editor.problems.link_${problem}`)}
        onChange={(event) => onChange({ ...block, link: event.target.value })}
      />
    </div>
  );
}

/**
 * The background tint of a product page's band (S1-E11-92): the hero with a try box, the rename
 * box and the closing band.
 *
 * @returns the drop-down
 */
function TintField({ block, index, onChange }: BlockSharedFieldsProps) {
  const { t } = useLandingPageTranslation();
  return (
    <Select
      id={`landing-b${index}-tint`}
      label={t('editor.fields.tint')}
      isLabelAbove
      placement="form"
      value={block.tint ?? 'lilac'}
      options={landingTints.map((tint) => ({ value: tint, label: t(`editor.tints.${tint}`) }))}
      onChange={(value) =>
        onChange({ ...block, tint: landingTints.find((tint) => tint === value) })
      }
    />
  );
}

/**
 * The closing band's picture (S1-E11-93).
 *
 * @returns the drop-down
 */
function ClosingPictureField({ block, index, onChange }: BlockSharedFieldsProps) {
  const { t } = useLandingPageTranslation();
  return (
    <Select
      id={`landing-b${index}-closing-picture`}
      label={t('editor.fields.closing_picture')}
      isLabelAbove
      placement="form"
      value={block.closing_picture ?? 'unravel'}
      options={landingClosingPictures.map((picture) => ({
        value: picture,
        label: t(`editor.closingPictures.${picture}`),
      }))}
      onChange={(value) =>
        onChange({
          ...block,
          closing_picture: landingClosingPictures.find((picture) => picture === value),
        })
      }
    />
  );
}

/**
 * The closing band's fields (S1-E11-92): where its second link goes, its tint, its picture
 * (S1-E11-93) or none (S1-E20-16) and whether it shows the live early-member offer.
 *
 * @returns the fields
 */
function ClosingFields(props: BlockSharedFieldsProps) {
  return (
    <div className="flex flex-col gap-3">
      <LinkField {...props} />
      <TintField {...props} />
      {props.block.picture_hidden !== true && <ClosingPictureField {...props} />}
      <SwitchField {...props} name="picture_hidden" />
      <SwitchField {...props} name="main_button_hidden" />
      <SwitchField {...props} name="offer_line" />
    </div>
  );
}

/**
 * The hero's shared fields (BOOKS-A10, board A10): where its buttons go, and whether it shows the
 * words every writer wrote this month; then its product picture and direct button (LANDING-CTA).
 *
 * @returns the link field, the switch and the picture fields
 */
function HeroFields(props: BlockSharedFieldsProps) {
  const { t } = useLandingPageTranslation();
  const { block, index, onChange } = props;
  const switchId = `landing-b${index}-live-count`;
  return (
    <div className="flex flex-col gap-3">
      <LinkField {...props} />
      <label
        htmlFor={switchId}
        className="inline-flex min-h-6 items-center gap-2 type-body text-ink"
      >
        <input
          id={switchId}
          type="checkbox"
          className="h-5 w-5"
          checked={block.live_count === true}
          onChange={(event) => onChange({ ...block, live_count: event.target.checked })}
        />
        {t('editor.liveCount')}
      </label>
      <HeroShowcaseFields {...props} />
      {/* Only these heroes are a tinted band: a product page's (S1-E11-92), Where to post (S1-E20-22),
          Plans (S1-E20-14) and Team up with us (S1-E20-16). */}
      {tintedShowcases.includes(block.showcase ?? '') && <TintField {...props} />}
    </div>
  );
}

/** The switches of a block: each is a yes or no of its own. */
type BlockSwitch =
  'offer_line' | 'picture_hidden' | 'main_button_hidden' | 'heading_hidden' | 'cards_open';

/** The words beside each switch. */
const switchLabelKeys = {
  offer_line: 'editor.offerLine',
  picture_hidden: 'editor.pictureHidden',
  main_button_hidden: 'editor.mainButtonHidden',
  heading_hidden: 'editor.headingHidden',
  cards_open: 'editor.cardsOpen',
} as const satisfies Record<BlockSwitch, string>;

/**
 * One of a block's switches, as a checkbox with its words.
 *
 * @param props.name - the block's field
 * @returns the checkbox
 */
function SwitchField({
  block,
  index,
  onChange,
  name,
}: BlockSharedFieldsProps & { name: BlockSwitch }) {
  const { t } = useLandingPageTranslation();
  const switchId = `landing-b${index}-${name.replaceAll('_', '-')}`;
  return (
    <label htmlFor={switchId} className="inline-flex min-h-6 items-center gap-2 type-body text-ink">
      <input
        id={switchId}
        type="checkbox"
        className="h-5 w-5"
        checked={block[name] === true}
        onChange={(event) => onChange({ ...block, [name]: event.target.checked })}
      />
      {t(switchLabelKeys[name])}
    </label>
  );
}

/**
 * The icon cards' switches: whether their heading is drawn or only read by screen readers
 * (S1-E20-22), and whether the cards stay open on phones (S1-E20-16).
 *
 * @returns the two switches
 */
function IconCardsFields(props: BlockSharedFieldsProps) {
  return (
    <div className="flex flex-col gap-3">
      <SwitchField {...props} name="heading_hidden" />
      <SwitchField {...props} name="cards_open" />
    </div>
  );
}

/**
 * The icons beside a block's rows, in order (S1-E20-25).
 *
 * @returns the text field
 */
function RowIconsField({ block, index, problems, onChange }: BlockSharedFieldsProps) {
  const { t } = useLandingPageTranslation();
  const problem = problemFor(problems, `blocks.${index}.row_icons`);
  return (
    <div className="w-full max-w-[480px]">
      <TextInput
        id={`landing-b${index}-row-icons`}
        label={t('editor.fields.row_icons')}
        hint={t('editor.rowIconsHint', { names: placeIconNames.join(', ') })}
        value={block.row_icons ?? ''}
        errorMessage={problem === null ? undefined : t('editor.problems.row_icons')}
        onChange={(event) => onChange({ ...block, row_icons: event.target.value })}
      />
    </div>
  );
}

/**
 * The facts table's fields: its tint (S1-E20-22) and the icons beside its labels.
 *
 * @returns the two fields
 */
function FactsTableFields(props: BlockSharedFieldsProps) {
  return (
    <div className="flex flex-col gap-3">
      <TintField {...props} />
      <RowIconsField {...props} />
    </div>
  );
}

/** The kinds whose shared fields are a component of their own. */
const ownFieldsByKind: Partial<
  Record<LandingBlock['kind'], (props: BlockSharedFieldsProps) => ReactNode>
> = {
  key_dates: KeyDatesFields,
  who_can_enter: AgeGroupFields,
  hero: HeroFields,
  closing: ClosingFields,
  icon_cards: IconCardsFields,
  featured: FeaturedFields,
  facts_table: FactsTableFields,
  two_lists: RowIconsField,
};

/**
 * Renders the shared fields this block kind has, or nothing.
 *
 * @returns the fields
 */
export function BlockSharedFields(props: BlockSharedFieldsProps) {
  // A kind with fields of its own, each in one component.
  const OwnFields = ownFieldsByKind[props.block.kind];
  if (OwnFields !== undefined) return <OwnFields {...props} />;
  // The Atlas map (S1-E11-93) and the classics (S1-E11-94): where the link goes, then the tint.
  if (props.block.kind === 'atlas_map' || props.block.kind === 'classics_languages') {
    return (
      <div className="flex flex-col gap-3">
        <LinkField {...props} />
        <TintField {...props} />
      </div>
    );
  }
  if (landingTintKinds.includes(props.block.kind)) return <TintField {...props} />;
  // A Rules block and a call to action both link to a page of ours or an https address.
  if (landingLinkKinds.includes(props.block.kind)) return <LinkField {...props} />;
  return null;
}
