/**
 * ProofBandIntro: the left side of the proof-of-age pages, the big title, its lead and the two
 * white notes (DIDIT-1b; boards H10b, H20, H20b and H22: "Keep reading" and "A person decides").
 *
 * Who shows it: AgeProofPage, ProofSentPage and GuardianProofPage (with its own notes).
 * What it calls: JoinBandTitle and JoinNotes, as every joining page does (NEWLOOK-11).
 */
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { JoinNotes, type JoinNote } from '@/components/ui/JoinNotes';

import { useAgeProofTranslation } from '../registerAgeProofTranslations';

/** What the intro needs. */
export interface ProofBandIntroProps {
  /** The title's lines; an empty line (a one-line title in a language) is left out. */
  lines: string[];
  lead: string;
  /** Notes of the page's own; the two proof notes otherwise. */
  notes?: readonly [JoinNote, JoinNote, ...JoinNote[]];
}

/**
 * Renders the title, the lead and the notes.
 *
 * @returns the intro
 */
export function ProofBandIntro({ lines, lead, notes }: ProofBandIntroProps) {
  const { t } = useAgeProofTranslation();
  // The boards' two notes: reading goes on, and a person decides then deletes the file.
  const proofNotes: readonly [JoinNote, JoinNote] = [
    { title: t('notes.readTitle'), text: t('notes.readText') },
    { title: t('notes.personTitle'), text: t('notes.personText') },
  ];
  return (
    <>
      <JoinBandTitle lines={lines.filter((line) => line !== '')} lead={lead} />
      <JoinNotes notes={notes ?? proofNotes} />
    </>
  );
}
