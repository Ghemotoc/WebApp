/**
 * SettingsGroup and SettingsHistoryLink: the staff settings pattern (story S1-E11-49 criterion 4,
 * STAFF-7; staff redesign approved by Robert, 27 Nov 2026; staff canvas v12).
 *
 * A settings page (content settings, forums, roles, custom roles, safety contacts, on call) shows
 * each topic as a folding group: open by default, and when folded a one-line summary of what is
 * on ("On call now: @owner · 3 shifts ahead"). Every change on such a page asks for a reason and
 * is written to the audit log by its admin_* function; SettingsHistoryLink opens that History,
 * filtered to the page's own actions.
 * Who uses it: OnCallRotaPage first; the other settings pages move onto it in S1-E11-55. What it
 * calls: FoldingSection, and the audit log page through a link.
 */
import { useState, type ReactNode } from 'react';
import { Link } from 'react-router';

import { FoldingSection } from '../record/FoldingSection';

/** What a group needs. */
interface SettingsGroupProps {
  /** The topic ("Shifts"). */
  title: string;
  /** What is on, in one line, shown while the group is folded. */
  summary: string;
  children: ReactNode;
}

/**
 * Renders one topic as a folding group.
 *
 * @returns the folding section
 */
export function SettingsGroup({ title, summary, children }: SettingsGroupProps) {
  // Open by default, so every setting is in sight the first time the page opens.
  const [isOpen, setIsOpen] = useState(true);
  return (
    <FoldingSection
      title={title}
      summary={summary}
      isOpen={isOpen}
      onToggle={() => setIsOpen(!isOpen)}
    >
      {children}
    </FoldingSection>
  );
}

/** What the History link needs. */
interface SettingsHistoryLinkProps {
  /** The start of the page's audit actions ("on_call."), so History shows only them. */
  actionPrefix: string;
  /** The link's words ("See every rota change in History"). */
  children: ReactNode;
}

/**
 * Renders the link to the page's History in the audit log.
 *
 * @returns the link
 */
export function SettingsHistoryLink({ actionPrefix, children }: SettingsHistoryLinkProps) {
  return (
    <Link
      to={`/staff/audit-log?action=${encodeURIComponent(actionPrefix)}`}
      className="inline-flex min-h-6 items-center type-body text-link underline"
    >
      {children}
    </Link>
  );
}
