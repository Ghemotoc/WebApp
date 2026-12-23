/**
 * HomeTips: "New here? Three things worth knowing", the box of tips for new members at the top of
 * member Home, under the greeting (board A16; doc "Content: tips for new members", approved by
 * Robert on 5 Dec 2026, copy from its Copy tab).
 *
 * An Isabelline box: the heading and Hide these tips on one row, then three tips side by side
 * from 1024 px (one under the other below), each a 44 px white icon tile, a short title, one or
 * two plain sentences and one link to the place it describes. It shows from day 1 to day 14 after
 * the account was made; Hide these tips or day 15 ends it for good (lib/hintRules.ts). The box is
 * a labelled region, "Tips for new members". No analytics (Robert, 5 Dec 2026: no KPIs).
 * Who shows it: MemberHomePage, through LazyHomeTips, for a signed-in member.
 * What it calls: useMemberHints and useCloseHint, isHomeBoxDue, ActionIcon.
 */
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';
import { CrossIcon } from '@/components/icons/CrossIcon';

import { useCloseHint, useMemberHints } from '../hooks/useMemberHints';
import { isHomeBoxDue } from '../lib/hintRules';
import { useTipsTranslation } from '../registerTipsTranslations';

/** The three tips, in the board's order: their text key, icon and where the link goes. */
const homeTips: { key: 'genres' | 'comments' | 'stats'; icon: ActionIconName; linkTo: string }[] = [
  { key: 'genres', icon: 'openBook', linkTo: '/discover' },
  { key: 'comments', icon: 'comment', linkTo: '/write' },
  { key: 'stats', icon: 'chart', linkTo: '/write/stats' },
];

/**
 * One tip: the icon tile, the title, the sentence and the link.
 *
 * @param props.tip - which tip
 * @returns the tip
 */
function HomeTip({ tip }: { tip: (typeof homeTips)[number] }) {
  const { t } = useTipsTranslation();
  return (
    <li className="grid grid-cols-[44px_minmax(0,1fr)] content-start items-start gap-x-4 gap-y-1 lg:grid-cols-1 lg:gap-y-2">
      <span
        aria-hidden="true"
        className="row-span-3 inline-flex size-11 items-center justify-center rounded-field bg-surface-inner text-ink-heading lg:row-span-1"
      >
        <ActionIcon name={tip.icon} size={22} />
      </span>
      <p className="m-0 type-label font-semibold text-ink-heading">
        {t(`onboarding.homeTips.${tip.key}.title`)}
      </p>
      <p className="m-0 type-body text-ink">{t(`onboarding.homeTips.${tip.key}.text`)}</p>
      <Link
        to={tip.linkTo}
        className="justify-self-start type-meta font-semibold text-link underline"
      >
        {t(`onboarding.homeTips.${tip.key}.link`)}
      </Link>
    </li>
  );
}

/**
 * Renders the box while it is due, and nothing otherwise.
 *
 * @returns the box, or nothing
 */
export function HomeTips() {
  const { t } = useTipsTranslation();
  const { state } = useMemberHints();
  const closeHint = useCloseHint();
  if (state === null || !isHomeBoxDue(state)) return null;
  return (
    <section
      aria-label={t('onboarding.homeTips.regionLabel')}
      className="box-surface grid gap-5 rounded-card border border-border bg-surface p-6"
    >
      <div className="flex flex-wrap items-baseline justify-between gap-4">
        <h2 className="m-0 type-subheading text-ink-heading lg:type-heading">
          {t('onboarding.homeTips.heading')}
        </h2>
        <Button
          type="button"
          variant="secondary"
          size="small"
          onClick={() => closeHint.mutate('home_tips')}
        >
          <CrossIcon size={18} />
          {t('onboarding.homeTips.hide')}
        </Button>
      </div>
      <ul className="m-0 grid list-none grid-cols-1 gap-5 p-0 lg:grid-cols-3 lg:gap-4">
        {homeTips.map((tip) => (
          <HomeTip key={tip.key} tip={tip} />
        ))}
      </ul>
    </section>
  );
}

export default HomeTips;
