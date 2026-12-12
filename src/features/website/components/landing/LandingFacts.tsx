/**
 * LandingFacts: the lilac strip under the landing's hero (NEWLOOK-3b; board A02, the faces strip).
 *
 * It holds the faces of members writing right now with "128 people writing right
 * now" (HERO-2; Robert, 4 Dec 2026, 09:18 and 21:11 UTC: adults only, each face a link to the
 * profile, with an opt-out in Settings › Privacy); only when nobody wrote in the last 7 days does
 * the facts line from the CMS take its place (Robert, 12 Dec 2026, 16:15 UTC). Faces never shrink: 44 px, round, the same 12 px overlap at every width; the words
 * beside them wrap instead (Robert, 4 Dec 2026, Q03 comment). The strip stays away while nobody is
 * writing and the facts line is empty. It runs the full width of the page, under both hero columns
 * (Robert, 12 Dec 2026, 16:14 UTC); the facts line is a paragraph, so it lifts the 66ch paragraph
 * limit with max-w-none.
 * Who shows it: WebsiteHomePage. What it calls: useWritingRightNow (writing_right_now()),
 * PersonAvatar.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { languageAttributes } from '@/lib/text-direction';

import type { WritingFace, WritingRightNow } from '../../api/writingRightNow';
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
 * The faces and the count.
 *
 * @param props.writing - who is writing right now: the total and the faces
 * @returns the faces with the count line
 */
function WritingRightNowLine({ writing }: { writing: WritingRightNow }) {
  const { t } = useTranslation();
  return (
    <div className="flex min-w-0 flex-wrap items-center gap-4">
      {writing.faces.length > 0 && <WritingFaces faces={writing.faces} />}
      <p className="m-0 min-w-0 max-w-none type-long font-semibold text-ink-heading">
        {t('website.landing.writingNow', { count: writing.count })}
      </p>
    </div>
  );
}

/**
 * Renders the strip: the faces of members writing right now, or, when nobody wrote in the last
 * 7 days (or the switch is off), the facts line from the CMS instead (Robert, 12 Dec 2026,
 * 16:15 UTC: the faces replace "Free classics · chapter 1 opens without signing in…"). While the
 * first read is on its way the strip waits, so the facts line never flashes before the faces.
 *
 * @param props.facts - the facts line from the CMS
 * @param props.language - the copy's language
 * @returns the strip, or nothing while loading or when both parts are empty
 */
export function LandingFacts({ facts, language }: { facts: string; language: string }) {
  const writing = useWritingRightNow();
  // Step 1: wait for the first read; an error falls through to the facts line.
  if (writing.isPending) return null;
  // Step 2: someone is writing, so the faces take the strip.
  const isSomeoneWriting = writing.data !== undefined && writing.data.count > 0;
  // Step 3: otherwise the facts line, or nothing when staff left it empty.
  if (!isSomeoneWriting && facts.trim() === '') return null;
  return (
    <div className="flex flex-wrap items-center gap-x-8 gap-y-4 rounded-card bg-tint px-6 py-6 lg:px-8">
      {isSomeoneWriting ? (
        <WritingRightNowLine writing={writing.data} />
      ) : (
        <p {...languageAttributes(language)} className="m-0 min-w-0 max-w-none text-ink-heading">
          {withBrand(facts)}
        </p>
      )}
    </div>
  );
}
