/**
 * ReadingSettingsMoreRow: the settings bar's second line, opened by More options (board
 * B04-ReaderSettings, kit `.aamore`; bundle NEWLOOK-5b): Line spacing, Line width, Time left,
 * Night by the clock, Reading ruler and Use the device's size, in the board's order, under a
 * hairline in the bar's own line colour.
 *
 * Night by the clock opens its two times under the line once it is on (NightHours). Use the
 * device's size is on while the text size follows the device; turning it off keeps the size now
 * showing as the reader's own, and turning it on gives the device back its say (S1-E4-02, third
 * criterion). The hints the old panel showed stay for screen readers.
 * Who uses it: ReadingSettingsBar. What it calls: CompactSegments, BarGroup, BarSwitch, NightHours.
 */
import { CompactSegments } from '@/components/ui/CompactSegments';

import type {
  ReadingLineSpacing,
  ReadingLineWidth,
  ReadingTimeLeftPlace,
} from '../api/readingSettings';
import { useReadingSettingsTranslation } from '../registerReadingSettingsTranslations';

import { BarGroup, BarSwitch, type BarGroupProps } from './ReadingSettingsBarGroups';
import { NightHours } from './NightHours';

/** The choices in the board's order. */
const spacings: ReadingLineSpacing[] = ['compact', 'normal', 'wide'];
const widths: ReadingLineWidth[] = ['narrow', 'medium', 'wide'];
const timeLeftPlaces: ReadingTimeLeftPlace[] = ['bar', 'page'];

/** The words for each Time left place. */
const timeLeftKeys: Record<ReadingTimeLeftPlace, string> = {
  bar: 'settings.timeLeftBar',
  page: 'settings.timeLeftPage',
};

/**
 * Line spacing, Line width and Time left: the three small tracks.
 *
 * @returns the three groups
 */
function LayoutGroups({ settings, change }: BarGroupProps) {
  const { t } = useReadingSettingsTranslation();
  return (
    <>
      <BarGroup label={t('settings.lineSpacing')}>
        <CompactSegments
          legend={t('settings.lineSpacing')}
          name="reading-line-spacing"
          options={spacings.map((value) => ({ value, label: t(`settings.spacings.${value}`) }))}
          value={settings.lineSpacing}
          onChange={(value) => change({ lineSpacing: value })}
        />
      </BarGroup>
      <BarGroup label={t('settings.lineWidth')}>
        <CompactSegments
          legend={t('settings.lineWidth')}
          name="reading-line-width"
          options={widths.map((value) => ({ value, label: t(`settings.widths.${value}`) }))}
          value={settings.lineWidth}
          onChange={(value) => change({ lineWidth: value })}
        />
      </BarGroup>
      <BarGroup label={t('settings.timeLeft')}>
        <CompactSegments
          legend={t('settings.timeLeft')}
          name="reading-time-left"
          options={timeLeftPlaces.map((value) => ({ value, label: t(timeLeftKeys[value]) }))}
          value={settings.timeLeft}
          onChange={(value) => change({ timeLeft: value })}
        />
      </BarGroup>
    </>
  );
}

/**
 * Night by the clock, Reading ruler and Use the device's size: the three switches, with the
 * hints read after their names.
 *
 * @returns the three groups and the night times when they apply
 */
function ComfortSwitches({ settings, change, deviceSize }: BarGroupProps & { deviceSize: number }) {
  const { t } = useReadingSettingsTranslation();
  const isFollowingDevice = settings.textSize === null;
  return (
    <>
      <BarSwitch
        label={t('settings.nightByClock')}
        isOn={settings.nightByClock}
        onToggle={() => change({ nightByClock: !settings.nightByClock })}
        describedBy="reading-night-by-clock-hint"
      />
      <BarSwitch
        label={t('settings.ruler')}
        isOn={settings.readingRuler}
        onToggle={() => change({ readingRuler: !settings.readingRuler })}
        describedBy="reading-ruler-hint"
      />
      <BarSwitch
        label={t('settings.followDevice')}
        isOn={isFollowingDevice}
        // Off keeps the size on screen as the reader's own; on hands it back to the device.
        onToggle={() => change({ textSize: isFollowingDevice ? deviceSize : null })}
      />
      <span id="reading-night-by-clock-hint" className="sr-only">
        {t('settings.nightByClockHint')}
      </span>
      <span id="reading-ruler-hint" className="sr-only">
        {t('settings.rulerHint')}
      </span>
      {settings.nightByClock && <NightHours settings={settings} change={change} />}
    </>
  );
}

/**
 * Renders the second line.
 *
 * @returns the line
 */
export function ReadingSettingsMoreRow(props: BarGroupProps & { id: string; deviceSize: number }) {
  return (
    <div
      id={props.id}
      className="flex basis-full flex-wrap items-center gap-x-8 gap-y-3 border-t border-hero-line pt-3"
    >
      <LayoutGroups settings={props.settings} change={props.change} />
      <ComfortSwitches
        settings={props.settings}
        change={props.change}
        deviceSize={props.deviceSize}
      />
    </div>
  );
}
