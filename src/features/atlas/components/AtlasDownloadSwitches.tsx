/**
 * AtlasDownloadSwitches: Pictures and Private notes in "Download the Atlas" (story PREMIUM-3;
 * board E43), each a switch with its name and a quieter line, a hairline above. Both start on.
 * Who uses it: AtlasDownloadForm. What it calls: Switch.
 */
import { Switch } from '@/components/ui/Switch';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/** One switch with its name and its quieter line under it. */
function SwitchRow(props: {
  id: string;
  label: string;
  note: string;
  isOn: boolean;
  onToggle: () => void;
}) {
  return (
    <div className="flex min-w-0 items-center justify-between gap-4 border-t border-border pt-4">
      <div className="flex min-w-0 flex-col">
        <span className="type-body font-semibold text-ink-heading">{props.label}</span>
        <span id={`${props.id}-note`} className="type-meta text-ink-muted">
          {props.note}
        </span>
      </div>
      <Switch
        label={props.label}
        isOn={props.isOn}
        onToggle={props.onToggle}
        describedBy={`${props.id}-note`}
      />
    </div>
  );
}

/** What the two switches need. */
interface AtlasDownloadSwitchesProps {
  withPictures: boolean;
  onPicturesChange: (isOn: boolean) => void;
  withPrivate: boolean;
  onPrivateChange: (isOn: boolean) => void;
}

/**
 * Renders the two switches.
 *
 * @returns Pictures, then Private notes
 */
export function AtlasDownloadSwitches({
  withPictures,
  onPicturesChange,
  withPrivate,
  onPrivateChange,
}: AtlasDownloadSwitchesProps) {
  const { t } = useAtlasTranslation();
  return (
    <>
      <SwitchRow
        id="atlas-download-pictures"
        label={t('download.pictures')}
        note={t('download.picturesNote')}
        isOn={withPictures}
        onToggle={() => onPicturesChange(!withPictures)}
      />
      <SwitchRow
        id="atlas-download-private"
        label={t('download.private')}
        note={t('download.privateNote')}
        isOn={withPrivate}
        onToggle={() => onPrivateChange(!withPrivate)}
      />
    </>
  );
}
