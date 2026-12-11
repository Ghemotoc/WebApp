/**
 * BookPartsSection: "Parts of the book" on a book of poems' At a glance (NEWLOOK-8a-2, board E38).
 *
 * The plan's acts are a book of poems' parts ("Part one: Frost"). Under the heading and its note
 * ("Private to the writer…") each part is a tinted box, three to a row from 1024 px, with its name,
 * "3 poems" at the right and its poems as underlined links to each poem in the editor, in book
 * order. Poems in no part follow in a box of their own, "Not in a part". "Add a
 * part" at the heading's right is the board's own Add act, in poetry's words.
 * Who uses it: AtAGlance (books of poems). What it calls: useStoryline (the acts and chapters the
 * Order of poems board reads) and AddActForm.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import type { StorylineChapter } from '../api/storyline';
import { useStoryline } from '../hooks/useStoryline';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AddActButton, AddActForm } from './AddActForm';
import { AtlasFlatSection } from './AtlasFlatSection';

/** One part's box: its name, how many poems, and the poems as links. */
function PartBox({ slug, name, poems }: { slug: string; name: string; poems: StorylineChapter[] }) {
  const { t } = useAtlasTranslation();
  return (
    <li className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-surface p-4">
      <div className="flex items-start justify-between gap-3">
        <h3 className="m-0 type-subheading break-words text-ink-heading">{name}</h3>
        <p className="m-0 shrink-0 type-meta">{t('poetry.parts.poems', { count: poems.length })}</p>
      </div>
      {poems.length === 0 ? (
        <p className="m-0 type-meta">{t('poetry.parts.empty')}</p>
      ) : (
        <ul className="m-0 flex list-none flex-col gap-1 pl-5">
          {poems.map((poem) => (
            <li key={poem.code}>
              <Link to={`/write/s/${slug}/c/${poem.code}`} className="type-body text-ink underline">
                {poem.title === '' ? t('poetry.parts.untitled') : poem.title}
              </Link>
            </li>
          ))}
        </ul>
      )}
    </li>
  );
}

/**
 * Renders the section.
 *
 * @param props.slug - the story's address
 * @returns the heading, its note and one box per part, or nothing while the parts load
 */
export function BookPartsSection({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const { storyline } = useStoryline(slug);
  // "Add a part" opens the small name form above the parts (board E38).
  const [isAddingPart, setAddingPart] = useState(false);
  if (storyline === undefined || storyline === null) return null;
  // The poems in book order, then grouped by part; poems in no part come last.
  const inOrder = [...storyline.chapters].sort((first, second) => first.position - second.position);
  const loose = inOrder.filter((poem) => poem.actId === null);
  return (
    <AtlasFlatSection
      headingId="atlas-book-parts-heading"
      heading={t('poetry.parts.heading')}
      note={t('poetry.parts.note')}
      aside={<AddActButton isPart onOpen={() => setAddingPart(true)} />}
    >
      {isAddingPart && (
        <AddActForm slug={slug} isPart isOpen onClose={() => setAddingPart(false)} />
      )}
      <ul className="m-0 grid list-none grid-cols-1 gap-3 p-0 min-[640px]:grid-cols-2 min-[1024px]:grid-cols-3">
        {storyline.acts.map((part) => (
          <PartBox
            key={part.id}
            slug={slug}
            name={part.name}
            poems={inOrder.filter((poem) => poem.actId === part.id)}
          />
        ))}
        {loose.length > 0 && <PartBox slug={slug} name={t('poetry.parts.loose')} poems={loose} />}
      </ul>
    </AtlasFlatSection>
  );
}
