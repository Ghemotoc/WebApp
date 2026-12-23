# notices

The public report form at `/report`: anyone, with or without an account, can report illegal
content, and authorities send removal orders here (story S1-E10-02; DSA art. 16; Regulation (EU)
2021/784 art. 15).

- `components/NoticePage.tsx`: the page on the joining band (NEWLOOK-12b, board J11): the title,
  the two phone notes (`SafetyContactNotes` in features/safety) and the line for authorities at
  the left; the form or "Report received" and the contact details line in the card.
- `components/NoticeForm.tsx`: the card; `NoticeKindPicker`, `ContentNoticeFields`,
  `RemovalOrderFields` and `NoticeFieldParts` are its pieces.
- `components/NoticeReceived.tsx`: the reference and the time of receipt after sending.
- `lib/noticeDraft.ts`: the answers, what is missing and the request they become.
- `hooks/useNoticeForm.ts` and `api/notice.ts`: the send to `POST /api/notice`
  (`server/notice.ts`), which signs it and calls `submit_public_notice()`. Every report is saved; past the limit only the
  receipt stops (S1-E10-19) and `NoticeReceived` shows the support address.

The texts are the `notices` namespace, registered when the page opens
(`registerNoticeTranslations.ts`).

Bundle 10 (board J11): the kind of content is a drop-down (`NoticeKindPicker`, the shared `Select`). NEWLOOK-12b drops the side column: the card's meta line says what happens next, and the account route is the Report button on the thing itself.
