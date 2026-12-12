/**
 * LandingFacts: the lilac strip under the landing's hero (NEWLOOK-3b; board A02, the faces strip).
 *
 * It holds, left to right, the faces of members writing right now with "128 people writing right
 * now" (HERO-2; Robert, 4 Dec 2026, 09:18 and 21:11 UTC: adults only, each face a link to the
 * profile, hidden when nobody writes, with an opt-out in Settings › Privacy), then the facts line
 * from the CMS. Faces never shrink: 44 px, round, the same 12 px overlap at every width; the words
 * beside them wrap instead (Robert, 4 Dec 2026, Q03 comment). The strip stays away while nobody is
 * writing and the facts line is empty.
 * Who shows it: WebsiteHomePage. What it calls: useWritingRightNow (writing_right_now()),
 * PersonAvatar.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { languageAttributes } from '@/lib/text-direction';

import type { WritingFace } from '../../api/writingRightNow';
import { useWritingRightNow } from '../../hooks/useWritingRightNow';
import { withBrand } from '../../lib/brandText';

/**
 * The overlapping faces, each a link to the profile whose text is the person's name, read by screen
 * readers only (the avatar itself is decorative).
 *
 * @param props.faces - the faces, latest save first
 * @returns the row of faces
 */
function WritingFaces({ faces }: { faces: WritingFace[] }) {
  return (
    <ul className="m-0 flex flex-none list-none p-0">
      {faces.map((face, index) => (
        <li key={face.handle} className={index === 0 ? 'flex-none' : '-ml-3 flex-none'}>
          {/* The name is the link's own text, hidden from sight, and the initials are hidden from
              screen readers: an aria-label beside the visible initials breaks WCAG 2.5.3 (label in
              name), which axe flags as label-content-name-mismatch (Mac job DK, 12 Dec 2026). */}
          <Link
            to={`/u/${encodeURIComponent(face.handle)}`}
            className="block rounded-full no-underline ring-[3px] ring-tint"
          >
            <span aria-hidden="true" className="block">
              <PersonAvatar name={face.displayName} handle={face.handle} size="card" />
            </span>
            <span className="sr-only">{face.displayName}</span>
          </Link>
        </li>
      ))}
    </ul>
  );
}

/**
 * The faces and the count, or nothing while nobody is writing.
 *
 * @returns the faces with the count line, or null
 */
function WritingRightNowLine() {
  const { t } = useTranslation();
  const writing = useWritingRightNow();
  const count = writing.data?.count ?? 0;
  if (count < 1) return null;
  return (
    <div className="flex min-w-0 flex-wrap items-center gap-4">
      {writing.data !== undefined && writing.data.faces.length > 0 && (
        <WritingFaces faces={writing.data.faces} />
      )}
      <p className="m-0 min-w-0 type-long font-semibold text-ink-heading">
        {t('website.landing.writingNow', { count })}
      </p>
    </div>
  );
}

/**
 * Renders the strip.
 *
 * @param props.facts - the facts line from the CMS
 * @param props.language - the copy's language
 * @returns the strip; it collapses to nothing when both parts are empty
 */
export function LandingFacts({ facts, language }: { facts: string; language: string }) {
  const hasFacts = facts.trim() !== '';
  return (
    <div className="flex flex-wrap items-center gap-x-8 gap-y-4 rounded-card bg-tint px-6 py-6 empty:hidden lg:px-8">
      <WritingRightNowLine />
      {hasFacts && (
        <p {...languageAttributes(language)} className="m-0 min-w-0 flex-1 text-ink-heading">
          {withBrand(facts)}
        </p>
      )}
    </div>
  );
}
