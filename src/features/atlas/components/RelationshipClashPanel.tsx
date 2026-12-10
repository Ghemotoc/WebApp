/**
 * RelationshipClashPanel: the warning shown when a new relationship clashes with one already
 * there (bundle G10 ATLAS, part b; handoff A5; NEWLOOK-8a, board E24: a yellow box with an info
 * icon, "This clashes with one already there" and what saving does, then Save anyway and Go
 * back; never a block).
 *
 * The form's own note stays above the panel, so the writer can say there how both are true. The
 * panel takes the focus when it opens, so a screen reader hears the warning first. Who uses it:
 * AddRelationshipForm. What it calls: the onBack and onSave props.
 */
import { useEffect, useRef } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the panel needs. */
export interface RelationshipClashPanelProps {
  /** The relationship already saved, as a sentence. */
  existing: string;
  /** The one about to be saved, as a sentence. */
  proposed: string;
  /** Closes the panel without saving. */
  onBack: () => void;
  /** Saves the relationship as it is. */
  onSave: () => void;
}

/**
 * Renders the warning and the two buttons.
 *
 * @returns the panel
 */
export function RelationshipClashPanel({
  existing,
  proposed,
  onBack,
  onSave,
}: RelationshipClashPanelProps) {
  const { t } = useAtlasTranslation();
  const panel = useRef<HTMLDivElement>(null);

  // The warning is read out first: the panel takes the focus as it opens.
  useEffect(() => {
    panel.current?.focus();
  }, []);

  return (
    <div ref={panel} tabIndex={-1} className="flex flex-col gap-4 outline-none">
      {/* The yellow box of the new look (kit .clash): the info icon, the title, what saving does. */}
      <div className="flex items-start gap-3 rounded-field bg-card-yellow px-4 py-3 text-on-card">
        <ActionIcon name="info" size={20} className="shrink-0" />
        <div>
          <p className="m-0 type-body font-semibold text-on-card">{t('connections.clash.title')}</p>
          <p className="m-0 type-body text-on-card">
            {t('connections.clash.explain', { existing, proposed })}
          </p>
        </div>
      </div>
      {/* Save anyway first, then Go back (ButtonRow; design books item 8). */}
      <ButtonRow>
        <Button type="button" variant="primary" onClick={onSave}>
          {t('connections.clash.save')}
        </Button>
        <Button type="button" variant="secondary" onClick={onBack}>
          {t('connections.clash.back')}
        </Button>
      </ButtonRow>
    </div>
  );
}
