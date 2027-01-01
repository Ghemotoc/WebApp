/**
 * WhoCanReadCard: the choice a writer makes when publishing (Public, Unlisted or Private), in the
 * white card of a page's opening (S1-E20-22, Where to post). The choices work (S1-E20-26): press
 * one and the line below says who could read the story then. Nothing is saved. Nothing below the
 * card moves when the choice changes: the line always has the height of the longest of the three.
 *
 * Words: the title, one choice a line and the line for the first choice come from the hero's
 * showcase fields, so staff can edit them. The lines for the other two are the ones the story's own
 * setting shows (writing.json, visibility.hints), so the page and the setting say the same.
 * The hero's description (showcase_alt) belonged to the card as a picture. The page no longer reads
 * it, but the database still asks for it on every hero with a picture.
 * Who shows it: LandingHero, inside SideCardHero. What it calls: ChoiceChips, wordsOf, planLines.
 */
import { useId, useState } from 'react';
import { useTranslation } from 'react-i18next';

import { ChoiceChips } from '@/components/ui/ChoiceChips';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { storyVisibilities } from '@/schemas/story';

import { wordsOf } from '../../lib/blocks';
import { planLines } from '../../lib/planBlocks';

/**
 * Renders the card.
 *
 * @returns the card with its three choices and the line that explains the chosen one
 */
export function WhoCanReadCard({
  hero,
  language,
}: {
  hero: LandingBlock;
  language: LandingLanguage;
}) {
  const { t } = useTranslation('writing');
  const [chosen, setChosen] = useState<string>('public');
  const titleId = useId();
  const lineId = useId();
  // Staff write the names in the setting's own order: Public, Unlisted, Private.
  const names = planLines(wordsOf(hero, language, 'showcase_lines'));
  const options = storyVisibilities.flatMap((value, place) => {
    const label = names[place];
    return label === undefined ? [] : [{ value, label }];
  });
  const lines: Record<string, string> = {
    public: wordsOf(hero, language, 'showcase_text'),
    unlisted: t('visibility.hints.unlisted'),
    private: t('visibility.hints.private'),
  };
  return (
    <div
      data-showcase="who_can_read"
      className="flex min-w-0 flex-col gap-4 rounded-card bg-(--surface-box-inner) p-5 sm:p-8"
    >
      <p id={titleId} className="m-0 font-heading type-subheading text-ink-heading">
        {wordsOf(hero, language, 'showcase_title')}
      </p>
      <ChoiceChips
        look="narrow"
        labelledBy={titleId}
        options={options}
        value={chosen}
        onChange={setChosen}
        descriptionId={lineId}
      />
      <div className="grid">
        {/* Read out after each choice, because the focus stays on the choice. */}
        <p
          id={lineId}
          aria-live="polite"
          className="col-start-1 row-start-1 m-0 type-body text-ink"
        >
          {lines[chosen]}
        </p>
        {/* Unseen and unread: the three lines on top of each other keep the room of the longest. */}
        {Object.entries(lines).map(([value, line]) => (
          <p
            key={value}
            aria-hidden="true"
            className="invisible col-start-1 row-start-1 m-0 type-body"
          >
            {line}
          </p>
        ))}
      </div>
    </div>
  );
}
