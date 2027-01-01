/**
 * HubGuideRows: "Writing guides" on the Writers' hub (user story 1.3; GUIDES-5 and HUBMATCH-4;
 * since NEWLOOK-3c four cards, board A03 of the website new look, kit .g4 and .gcard).
 *
 * Four writing guides staff picked for the hub (admin site › Guides, "Also show on"), each a card
 * with a book icon, the title and "Guide · 6 min · <card line>", two a line on phones and four
 * from 1024 px, with "Guides" at the heading's right opening the Guides home. The
 * Help centre's how-to pages never show here: they are site help, not craft (DESIGN, 29 Nov
 * 2026). With no guide picked, the section is left out rather than shown empty.
 * Who shows it: WritersHubPage. What it calls: usePickedGuides, MetaLine and ActionIcon.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { useGuideAhead } from '@/features/guides/hooks/useGuide';
import { usePickedGuides } from '@/features/guides/hooks/usePickedGuides';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { useHubTranslation } from '../registerHubTranslations';

/** Four guides, as the board draws. */
const guidesShown = 4;

/** One guide as the card draws it. */
interface GuideCard {
  key: string;
  title: string;
  href: string;
  lang?: string;
  facts: MetaFact[];
}

/**
 * One guide's card: a book icon, the title in Literata and "Guide · 6 min · <card line>" under it.
 * The whole card is one link (kit .gcard).
 *
 * @param props.guide - the guide
 * @returns the list item
 */
function GuideCardItem({ guide }: { guide: GuideCard }) {
  // The guide is asked for a moment before it opens, because this page holds only its card (S1-E5-42).
  const askAhead = useGuideAhead(guide.key);
  return (
    <li {...languageAttributes(guide.lang)} className="flex">
      <Link
        to={guide.href}
        onPointerEnter={askAhead}
        onFocus={askAhead}
        className="box-surface flex w-full flex-col gap-2 rounded-card p-5 text-ink-heading no-underline hover:underline"
      >
        <ActionIcon name="book" size={20} />
        <span className="type-subheading break-words">{guide.title}</span>
        <MetaLine facts={guide.facts} />
      </Link>
    </li>
  );
}

/**
 * Renders the heading, the Guides link and the guide cards.
 *
 * @returns the section, or nothing while loading or when no guide is picked
 */
export function HubGuideRows() {
  const { t } = useHubTranslation();
  const picks = usePickedGuides('hub', guidesShown);
  if (!picks.isLoaded || picks.guides.length === 0) return null;
  // Step 1: each guide as a card: its title, then the kind, the minutes and the card line.
  const cards: GuideCard[] = picks.guides.map((guide) => ({
    key: guide.key,
    title: withBrand(guide.title),
    href: guide.href,
    lang: guide.languageCode,
    facts: [
      { text: t('hub.guides.kind') },
      { text: t('hub.guides.minutesShort', { count: guide.minutes }) },
      ...(guide.summary === '' ? [] : [{ text: withBrand(guide.summary) }]),
    ],
  }));
  // Step 2: the heading with "Guides" at its right, then two cards a line, four from 1024 px.
  return (
    <section aria-labelledby="hub-guides" className="flex flex-col gap-4">
      <div className="flex flex-wrap items-baseline justify-between gap-4">
        <h2 id="hub-guides" className="m-0 type-h2 text-ink-heading">
          {t('hub.guides.heading')}
        </h2>
        <Link to={picks.guidesHome} className={buttonClassName({ variant: 'text' })}>
          {t('hub.tools.guidesLink')}
        </Link>
      </div>
      <ul className="m-0 grid list-none grid-cols-2 gap-4 p-0 lg:grid-cols-4">
        {cards.map((guide) => (
          <GuideCardItem key={guide.key} guide={guide} />
        ))}
      </ul>
    </section>
  );
}
