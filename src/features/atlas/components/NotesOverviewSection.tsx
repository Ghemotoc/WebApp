/**
 * NotesOverviewSection: "Notes" on a book of poems' At a glance (NEWLOOK-8a-2, board E38).
 *
 * A book of poems keeps its notes where a novel keeps its story world (the same sections and
 * entries, named Notes). This section lists the sections two to a row as white boxes: the
 * section's name, then "3 notes · Cold, neighbours, what pipes carry" (the count in bold, then
 * the first three notes' titles). Each box opens the section's first note, or the Notes page
 * while it has none. "Add a section of notes" at the heading's right opens the Notes page, where
 * Manage sections adds one (builder's reading: the board draws the button, not where it goes).
 * Who uses it: AtAGlance (books of poems). What it calls: useStoryBible.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import type { BibleEntry, BibleSection } from '../api/bible';
import { useStoryBible } from '../hooks/useStoryBible';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasFlatSection } from './AtlasFlatSection';

/** How many note titles a box lists after its count. */
const titlesShown = 3;

/** One section's box. */
function NotesBox({
  slug,
  section,
  notes,
}: {
  slug: string;
  section: BibleSection;
  notes: BibleEntry[];
}) {
  const { t } = useAtlasTranslation();
  const name = section.name !== '' ? section.name : t(`bible.presets.${section.preset ?? ''}`);
  const titles = notes.slice(0, titlesShown).map((note) => note.title);
  const address =
    notes[0] === undefined ? `/plan/s/${slug}/world` : `/plan/s/${slug}/world/${notes[0].id}`;
  return (
    <li className="min-w-0">
      <Link
        to={address}
        className="flex h-full min-w-0 flex-col gap-1 rounded-field border border-border bg-editor-paper px-4 py-3 no-underline hover:bg-tint"
      >
        <span className="type-label font-semibold break-words text-ink-heading">{name}</span>
        <span className="type-meta">
          <span className="font-semibold text-ink-heading">
            {t('poetry.notes.count', { count: notes.length })}
          </span>
          {titles.length > 0 && ` · ${titles.join(', ')}`}
        </span>
      </Link>
    </li>
  );
}

/**
 * Renders the section.
 *
 * @param props.slug - the story's address
 * @returns the heading, Add a section of notes and one box per section, or nothing while loading
 */
export function NotesOverviewSection({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const { bible } = useStoryBible(slug);
  if (bible === undefined || bible === null) return null;
  return (
    <AtlasFlatSection
      headingId="atlas-notes-heading"
      heading={t('poetry.notes.heading')}
      aside={
        <Link
          to={`/plan/s/${slug}/world`}
          className={buttonClassName({ variant: 'secondary', size: 'small' })}
        >
          <ActionIcon name="plus" size={16} />
          {t('poetry.notes.add')}
        </Link>
      }
    >
      <ul className="m-0 grid list-none grid-cols-1 gap-3 p-0 min-[640px]:grid-cols-2">
        {bible.sections.map((section) => (
          <NotesBox
            key={section.id}
            slug={slug}
            section={section}
            notes={bible.entries.filter((entry) => entry.sectionId === section.id)}
          />
        ))}
      </ul>
    </AtlasFlatSection>
  );
}
