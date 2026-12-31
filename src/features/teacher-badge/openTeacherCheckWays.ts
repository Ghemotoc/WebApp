/**
 * openTeacherCheckWays: which ways to ask for the Teacher badge Settings offers today (story
 * S1-E2-34). This is the one place that switches the forms on or off for members.
 *
 * Who reads it: TeacherBadgePanel (form or SchoolSignsFirst), TeacherBadgeForm (which way to show),
 * WayPicker (the choice, once there are two) and TeacherBadgeStatus ("try again" only while
 * someone can).
 * Why it is empty (Robert, 28 Dec 2026, card: "No, contract first"): nobody new gets the badge
 * before the school has signed an agreement, so a form would ask for a document for nothing.
 * To bring a way back: add 'proof' or 'school_email' to the list. The form shows by itself, and
 * with two ways the picker too. Ask SAFETY and SECURITY before 'school_email': a .edu.ro address
 * gives the badge without staff, and an address shows a school, not a teacher.
 */
import type { TeacherCheckWay } from './api/teacherBadge';

/** The ways on offer, in the order they show. The first one is chosen when the form opens. */
export const openTeacherCheckWays: readonly TeacherCheckWay[] = [];
