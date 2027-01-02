# Safeguarding: a child or someone at risk (S1-E10-10)

A safeguarding case is any case about a child at risk or a risk to someone's life or safety:
self-harm, a threat to a minor, sexual content involving a minor, or grooming. Only staff with the
safeguarding permission see these cases. DSA art. 18 asks us to tell the police when we learn of a
threat to someone's life or safety.

## Moving a case into safeguarding

Reports for self-harm, a threat to a minor or sexual content involving a minor open as safeguarding
cases on their own. Any other case can be moved: on the case page, **Move to safeguarding**, with
the reason. After that only safeguarding staff see it.

## The steps (the checklist on the case page)

1. **Is anyone at risk right now?** Read the reports and the content.
2. **If a life is at risk, call 112 first.** You reach the emergency center of the country you call
   from. Say which country the person is in and ask them to pass it on. If they can't, call the police
   where you are. Then carry on in the app. Short emergency numbers work only inside their own country, so 112 is the number staff in
   Europe can dial.
3. **Support contacts.** The case page lists the children's helpline and the emergency numbers for
   the person's country (two international directories when we have none for that country, or don't know it:
   then find the local emergency number for the message to the person, S1-E10-25). Put the right one in
   "What we tell the person", in their language.
4. **Evidence pack.** If the police or a helpline needs it, press **Build the evidence pack** and
   say why. It downloads a file with the content, the account's details (including the email),
   the reports and every timestamp. Building it is logged as a sensitive read. Hand it over
   through the authority's own channel, then **delete your copy**: we never keep it.
5. **Report a child sexual abuse image the same day to the police of the country concerned.** If the
   country is unclear, call the Swedish police on 114 14. If a child is in danger now, call 112
   first. The police pass it on (in Romania to DIICOT, the prosecutors for organised crime). **[lawyer to check]**: who we must tell, and
   whether a national hotline report is also expected. Then log the referral and tick
   **This is the police report**: only that one lets the uploader's notice leave (S1-E10-18). A
   helpline or another authority can be logged before or after, without the tick.
6. **Log every referral.** Under "Referrals to authorities": the authority, their reference and a
   short note. This is our record that we told them.
7. **Decide the case.** The usual Decision panel: the action, the note for the log, and what we tell
   the person. Remember the person may be a child: plain, kind words, and the helpline.
   With "No action" you can send a message from the team instead (S1-E10-41). If a copy of the
   member's data for the member was made without the safeguarding permission, it leaves that message
   out: a person with the permission makes the copy again.

## Who to call

- Emergency: 112 (anywhere in the EU).
- The contacts on the case page come from `content/safety-contacts.json` (S1-E10-13a). If a
  country is missing, the gap is noted for the next update of that list.

- To report a suspected sexual image of a minor: the police of the country concerned. If the country
  is unclear, the Swedish police on 114 14. If a child is in danger now, 112 first.

## A suspected child sexual abuse image (ADMIN-2e2b, S1-E10-18)

Robert's brief of 2 Nov 2026, section 4, and Nora's (SAFETY) of 22 Dec 2026. It starts in one of
three ways:

- **Someone reports a picture.** While uploads aren't checked first, this is the usual way. Open the
  case and press **Sexual image of a minor** under Decide. It needs the picture review permission,
  and on a safeguarding case the safeguarding permission too.

- **A picture reviewer presses red with "Sexual image of a minor".** The form asks for a few words
  for the police, as on the case page.
- **Arachnid Shield matches a known image.** This is off now: the picture check has been off since
  18 December 2026 (PICTURES-LIVE), so nothing is matched on upload. When it is on, the file is deleted at once and the evidence is kept,
  with a stand-in description. The case opens in safeguarding, same day. A person
  decides: **Sexual image of a minor**, or **Close the account for good** in "Evidence about the
  image" on the case page.

If the page says that the account is still open because you have no right to close accounts, safeguarding
staff close it on the case page.

One press hides the picture from everyone at once, saves the record, deletes the file, moves the case
to safeguarding and closes the uploader's account for good. A staff account stays open and the page says so: an owner
removes its role first, then safeguarding staff close it on the case page. If the record can't be saved, the page
says so: the picture stays hidden, the file is kept, and **Try again** finishes the job.

If only the file can't be deleted (the server tries three times), the page says that the file is not
deleted yet. The picture stays hidden and the record stays saved. **Try again** deletes only the
file; a file that is already gone counts as done. Until the file is gone, the case page and Today keep
saying so (S1-E10-28). Any picture reviewer can press **Try again** there, also one without the
safeguarding permission: they see the case's number, never the picture or the file's name. The staff log
says who tried and who deleted it. A picture that turned out to be fine
(see "When the decision was wrong") is not listed, so nobody deletes it by mistake. The nightly storage sweep is only a fallback.

**Report to the police the same day.** The case page lists the steps. Log the report under "Referrals
to authorities" and tick **This is the police report**. Until then the uploader hears nothing: their notice says only that the picture was
removed because it may show someone under 18 in a sexual way, that the account is closed and how to
appeal. Never tell them about the police. The notice leaves when that ticked report is logged, or 24 hours
after the decision whatever happens; from then on a missing report stays on Today and shows in the
warning colour. If the police ask us to wait, press **Record a police request to wait** and give who
asked, their reference and the last day.

If the police ask for the file before it is deleted, follow their written instruction and don't
press the button until they answer.

**When nobody can open the case.** Staff without the safeguarding permission see only how many such
cases wait, on Today. Staff › Roles warns while nobody active holds the safeguarding or the picture
review permission.

**Copies in link pictures.** The picture that shows when someone shares a story's link can hold a copy
of the cover (S1-E18-61). Hiding, removing or changing the cover deletes these copies by themselves,
and the site tries again every two minutes. If a copy is still there after 30 minutes, Today tells
safeguarding staff how many (S1-E10-45). It names no file, story or picture. If the line is still there
after an hour, tell an owner, who asks the technical lead. A copy that an app or a browser has already
saved is out of our reach.

The image is never kept, and there is no quarantine bucket. "Evidence about the image" on the case
page shows what is kept: the times, the file's SHA-256 fingerprint, the IP addresses, the
description, and how long it is kept (5 years). Rewrite the description in plain words (**Change the
description**). If the police ask for the evidence, put a **legal hold** on it; the nightly purge then
leaves it. The evidence pack carries all of it, the addresses and the months of their keys included.

**The IP addresses go after 12 months**, also under a legal hold, unless the hold carries a police
request made within those months (S1-E10-23). So when the police ask, tick **The police asked for it**
and give who asked, their reference and the day. On a hold without one, press **Add the police
request**. The session address may not be the address the picture was uploaded from: tell the police.
The addresses are for the police only: **before a pack goes to anyone other than the police, take the
addresses out.** "None held" means we had no address when the image was confirmed. When an earlier
case about the same person holds one, the page and the pack name that case: give the police both
packs. An owner or admin turns the copying on with the switch `abuse_image_addresses` (Staff ›
Settings), only once Privacy notice 1.2 and "Reverse the decision" (S1-E10-29) are live.
**[lawyer to check]**: the 5 years, the legal hold and handing over the scrambled IP.

### When the decision was wrong

Safeguarding staff press **Reverse the decision** on the case page (S1-E10-29). It is the only way back:
restoring the picture, lifting the ban or accepting the appeal in the usual places is refused, and the
answer links here. Staff without the permission read only that another staff member decides it.
Everything changes together, or nothing does.

1. **Choose what was wrong.**
   - **It was not a sexual image of a child:** the record, its addresses, the description and the file's
     fingerprint are deleted at once, and the account opens. The picture shows again only if its file
     still exists; else the member can upload it again. If the police asked us to keep the record, it
     stays until staff lift the legal hold, and is deleted then. This answer never waits for the police.
     If they asked us to wait, call them before you press the button; the case page keeps their request.
   - **It was one, but someone else used the account:** the account opens and the member is asked to
     change the password. The picture stays removed. The record stays for the police, with its usual
     time limits, because a crime did happen. **Report the image to the police first**: until that
     report is logged, and while the police ask us to wait, the page refuses this answer, also when the
     second person confirms. The person who uploaded the picture may still read the account, and the
     member's answer would warn them.
2. **Write why.** For the team only: don't describe the image and don't name anyone.
3. **A second person confirms** when you made the first decision. They find it on Today. Nothing changes
   until then, and you can withdraw the request. If nobody else active has the permission, you decide
   alone, and the case page and the staff log say so.
4. **If the police know the case, tell them the same day** that the decision changed, with the
   reference of the first report. Write the day on the case page. Today shows it until you do.

The account stays closed while another record about it stands, also a match by the picture check that
nobody has decided yet: reverse that one too, if it is wrong as well. A ban for something else stays.

The member gets one answer, in the appeal or as a message from the moderation team. It never mentions the
police, so don't mention them either when the member writes back. The staff log keeps who, when and which
case, never the reason or the description.
