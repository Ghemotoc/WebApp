/**
 * ClassInviteTitle: the class's name as the title of the class invite (board G02-ClassInvite,
 * user story 8.2; the joining page's left column since NEWLOOK-10).
 *
 * Who shows it: JoinClassPage, at /class/:code. What it calls: useClassInvitePreview →
 * class_invite_preview().
 */
import { useState } from 'react';

import { joinTitleClasses } from '@/components/ui/joinBandStyles';

import { useClassInvitePreview } from '../hooks/useClassSpaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * The page's title: the class's name once the code is known to work, otherwise "Join a class".
 * The name is remembered, because joining may use the code's last place and the preview then
 * says it ended while the page should still name the class.
 *
 * @param props.code - the code from the link
 * @returns the h1
 */
export function ClassInviteTitle({ code }: { code: string }) {
  const { t } = useSpacesTranslation();
  const preview = useClassInvitePreview(code);
  const [className, setClassName] = useState<string | null>(null);
  const validName = preview.data?.status === 'valid' ? preview.data.space.name : null;
  if (validName !== null && validName !== className) setClassName(validName);
  return <h1 className={joinTitleClasses}>{className ?? t('joinClass.title')}</h1>;
}
