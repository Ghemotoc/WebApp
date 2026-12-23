/**
 * MemberDetails: the account page's "Member details" panel (bundle ADMIN-EDIT; Robert, 28 Nov
 * 2026: "Yes, admins can edit member details"). One row per detail staff may change (username, pen
 * name, bio, avatar, country, language), each with a Change button that opens MemberDetailForm.
 * The date of birth row never shows the date (staff see the age group only): Change corrects it,
 * year included, and AskBirthDateProof asks for the document an earlier date needs (S1-E2-28).
 *
 * Who shows it: AccountPage. Everyone who may open the account reads the rows; the Change buttons
 * show only for a role that may act (owner, admin, moderator; mayAct), and the database checks
 * the role again. What it calls: useMemberDetails.
 * Plain components, no doodles (DoD: staff screens).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';
import { useAgeRules } from '@/features/auth/hooks/useAgeRules';
import { countryName } from '@/features/safety/lib/countries';
import { unknownRegion } from '@/lib/age-rules';

import {
  memberDetailNames,
  type MemberDetailName,
  type MemberDetails as Details,
} from '../../api/memberDetails';
import { useMemberDetails } from '../../hooks/useMemberDetails';
import { placeFromValue, placeToValue, regionalRulesOf } from '../../lib/memberPlace';

import { AskBirthDateProof } from './AskBirthDateProof';
import { MemberDetailForm } from './MemberDetailForm';

/**
 * One detail's value as text: what the row shows and what the form starts with.
 *
 * @param details - the member's details
 * @param detail - which one
 * @returns the value, empty when there is none
 */
function rawValue(details: Details, detail: MemberDetailName): string {
  if (detail === 'handle') return details.handle ?? '';
  if (detail === 'pen_name') return details.penName ?? '';
  if (detail === 'bio') return details.bio;
  if (detail === 'country') {
    return placeToValue({
      countryCode: details.countryCode ?? '',
      regionCode: details.legalRegionCode,
    });
  }
  if (detail === 'locale') return details.locale;
  return '';
}

/**
 * The country in words, with the province or state after it when the account keeps one
 * ("Canada: Quebec", "Canada: province or state not known"; REGION-1).
 *
 * @returns the function that names a place
 */
function useShownPlace() {
  const { t, i18n } = useTranslation('staff');
  const rules = useAgeRules().data ?? [];
  return (value: string): string => {
    const { countryCode, regionCode } = placeFromValue(value);
    const country = countryName(countryCode, i18n.language);
    if (regionCode === '') return country;
    if (regionCode === unknownRegion) return `${country}: ${t('users.details.regionNotKnown')}`;
    // Until the rules load, the code stands in for the region's name.
    const rule = regionalRulesOf(rules, countryCode).find((one) => one.regionCode === regionCode);
    return `${country}: ${rule?.regionName ?? regionCode}`;
  };
}

/**
 * One detail's value as the row shows it, in words.
 *
 * @returns the words
 */
function useShownValue() {
  const { t } = useTranslation('staff');
  const shownPlace = useShownPlace();
  return (details: Details, detail: MemberDetailName): string => {
    if (detail === 'birth_date') return t('users.details.birthDateHidden');
    if (detail === 'avatar') {
      return details.hasOwnAvatar
        ? t('users.details.avatarOwn')
        : t('users.details.avatarInitials');
    }
    const value = rawValue(details, detail);
    if (value === '') return t('users.details.none');
    if (detail === 'country') return shownPlace(value);
    return value;
  };
}

/** What the rows need. */
interface DetailRowsProps {
  details: Details;
  mayAct: boolean;
  openDetail: MemberDetailName | null;
  onToggle: (detail: MemberDetailName) => void;
}

/**
 * The label rows, each with its Change button for a role that may act.
 *
 * @returns the rows
 */
function DetailRows({ details, mayAct, openDetail, onToggle }: DetailRowsProps) {
  const { t } = useTranslation('staff');
  const shownValue = useShownValue();
  return (
    <LabelRows
      rows={memberDetailNames.map((detail) => ({
        label: t(`users.details.labels.${detail}`),
        value: (
          <span className="flex flex-wrap items-center justify-end gap-2">
            <span className="break-words">{shownValue(details, detail)}</span>
            {mayAct && (
              <Button
                variant="secondary"
                aria-expanded={openDetail === detail}
                aria-label={t('users.details.changeLabel', {
                  detail: t(`users.details.labels.${detail}`),
                })}
                onClick={() => onToggle(detail)}
              >
                {t('users.details.change')}
              </Button>
            )}
          </span>
        ),
      }))}
    />
  );
}

/**
 * Renders the panel.
 *
 * @param props.userId - the account
 * @param props.mayAct - whether the caller's role may change details
 * @returns the section
 */
export function MemberDetails({ userId, mayAct }: { userId: string; mayAct: boolean }) {
  const { t } = useTranslation('staff');
  const member = useMemberDetails(userId);
  const [openDetail, setOpenDetail] = useState<MemberDetailName | null>(null);
  const details = member.details;

  /** Opens or closes one detail's form, forgetting the last answer. */
  function toggle(detail: MemberDetailName) {
    member.resetChange();
    setOpenDetail(openDetail === detail ? null : detail);
  }

  return (
    <section aria-labelledby="member-details-heading" className="flex flex-col gap-4">
      <h2 id="member-details-heading" className="m-0 type-heading text-ink-heading">
        {t('users.details.heading')}
      </h2>
      {member.readFailure !== null && (
        <Notice tone="error">{t(`users.details.failures.${member.readFailure}`)}</Notice>
      )}
      {member.changeFailure !== null && (
        <Notice tone="error">{t(`users.details.failures.${member.changeFailure}`)}</Notice>
      )}
      {member.doneDetail !== null && openDetail === null && (
        <Notice tone="success">
          {t('users.details.done', { detail: t(`users.details.labels.${member.doneDetail}`) })}
        </Notice>
      )}
      {details !== null && (
        <DetailRows details={details} mayAct={mayAct} openDetail={openDetail} onToggle={toggle} />
      )}
      {details !== null && openDetail !== null && (
        <MemberDetailForm
          key={openDetail}
          detail={openDetail}
          currentValue={rawValue(details, openDetail)}
          isBusy={member.isBusy}
          onSave={async (change) => {
            await member.change(change);
            setOpenDetail(null);
          }}
          onCancel={() => setOpenDetail(null)}
        />
      )}
      {openDetail === 'birth_date' && (
        <AskBirthDateProof
          failure={member.askFailure}
          hasAsked={member.hasAskedProof}
          isBusy={member.isAsking}
          onAsk={member.askProof}
        />
      )}
      <p className="m-0 type-body text-ink-muted">{t('users.details.birthYear')}</p>
    </section>
  );
}
