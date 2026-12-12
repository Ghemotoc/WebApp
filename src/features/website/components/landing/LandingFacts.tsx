/**
 * LandingFacts: the lilac strip under the landing's hero (NEWLOOK-3b; board A02, the faces strip).
 *
 * It holds the faces of members writing right now with "128 people writing right now" (HERO-2;
 * Robert, 4 Dec 2026, 09:18 and 21:11 UTC: adults only, each face a link to the profile, with an
 * opt-out in Settings › Privacy). It runs the full width of the page, under both hero columns, and
 * is not drawn at all when nobody wrote in the last 7 days; the CMS facts line no longer shows here
 * (Robert, 12 Dec 2026, 16:14-16:16 UTC). Faces never shrink: 44 px, round, the same 12 px overlap
 * at every width; the words beside them wrap instead (Robert, 4 Dec 2026, Q03 comment).
 * Who shows it: WebsiteHomePage. What it calls: useWritingRightNow (writing_right_now()),
 * PersonAvatar.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';

import type { WritingFace, WritingRightNow } from '../../api/writingRightNow';
import { useWritingRightNow } from '../../hooks/useWritingRightNow';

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
 * Renders the strip: the faces of members writing right now, or nothing at all when nobody wrote
 * in the last 7 days or the switch is off (Robert, 12 Dec 2026, 16:15-16:16 UTC: the faces replace
 * "Free classics · chapter 1 opens without signing in…", and the strip disappears rather than fall
 * back to it). The facts line stays in the CMS for the landing pages that still use it.
 *
 * @returns the strip, or nothing while loading or while nobody is writing
 */
export function LandingFacts() {
  const writing = useWritingRightNow();
  if (writing.data === undefined || writing.data.count < 1) return null;
  return (
    <div className="flex flex-wrap items-center gap-x-8 gap-y-4 rounded-card bg-tint px-6 py-6 lg:px-8">
      <WritingRightNowLine writing={writing.data} />
    </div>
  );
}
