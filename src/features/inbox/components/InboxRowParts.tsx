/**
 * InboxRowParts: the pieces every Inbox row shares (NEWLOOK-9a; board E11, kit .ixl .it): the
 * first line ("New" in bold while unread, the name in bold, then "· message · 2 min" in the meta
 * style) and the second line, one line of text with an ellipsis.
 *
 * Board E11: "Unread rows say New in bold at the start of the line … No left bars." The word, not
 * the weight alone, says a row is unread, so screen readers hear it too.
 * Who shows it: InboxChatRow and InboxRequestRow (and rowBoxClasses InboxNoteRow). What it calls: shortAgo.
 */
import { shortAgo } from '../lib/shortAgo';
import { useInboxTranslation } from '../registerInboxTranslations';

/** The classes of a row's box: 16 px corners, 12 by 16 px inside, the avatar beside the words. */
export const rowBoxClasses = 'flex items-start gap-3 rounded-card px-4 py-3 text-ink no-underline';

/**
 * The first line of a row.
 *
 * @param props.name - who the row is about, in bold
 * @param props.what - the kind of row ("message", "message request"), or null for a note
 * @param props.at - when, as an ISO date
 * @param props.isUnread - true to start with a bold "New"
 * @returns the line
 */
export function RowFirstLine(props: {
  name: string;
  what: string | null;
  at: string;
  isUnread: boolean;
}) {
  const { t, i18n } = useInboxTranslation();
  const ago = shortAgo(props.at, i18n.language);
  const meta = props.what === null ? `· ${ago}` : `· ${props.what} · ${ago}`;
  return (
    <span className="type-body">
      {props.isUnread && <b className="text-ink-heading">{t('row.new')} </b>}
      <b className="text-ink-heading">
        <bdi>{props.name}</bdi>
      </b>{' '}
      <span className="type-meta">
        <time dateTime={props.at}>{meta}</time>
      </span>
    </span>
  );
}

/**
 * The second line: one line of text, cut with an ellipsis when it runs long.
 *
 * @param props.text - the words
 * @returns the line
 */
export function RowTextLine({ text }: { text: string }) {
  return <span className="member-words block truncate type-body text-ink">{text}</span>;
}
