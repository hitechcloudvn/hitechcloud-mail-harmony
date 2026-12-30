import { Mailto, OutgoingFile, Start } from 'libhitechcloud_mail_harmony.so';

/** Where EntryAbility puts a mailto: link the app was opened with. */
export const MAILTO = 'mailto';

/** What the composer opens for. */
export interface Compose {
  accountId: string;
  /** 'new', 'reply', 'replyAll', 'forward', 'draft', or 'again' for one taken back from sending. */
  kind: string;
  /** The thread it answers, or Drafts lists it in. */
  threadId?: string;
  messageKey?: string;
  /** The answered message's date, as the quote gives it. */
  dateText?: string;
  /** For 'again': as it was. */
  written?: Start;
  files?: OutgoingFile[];
  /** For 'new': what a mailto: link fills in. */
  link?: Mailto;
  /** Why it is back. */
  notice?: ResourceStr;
  /** The composer was left, however. */
  closed?: () => void;
}

/** A message sent, that can still be taken back. */
export interface Undoable {
  id: number;
  deliverAtMs: number;
  again: Compose;
}

/** The words after the last comma of a recipients field: what is being typed. */
export function typing(field: string): string {
  return field.substring(field.lastIndexOf(',') + 1).trim();
}

/** `field` with what is being typed made into this person. */
export function chosen(field: string, name: string, address: string): string {
  const before = field.substring(0, field.lastIndexOf(',') + 1).trim();
  // Quoted, a name's own commas and brackets don't end it.
  const quoted = name.replace(/["\\]/g, '');
  const person = quoted.length > 0 && name !== address ? `"${quoted}" <${address}>` : address;
  return `${before.length > 0 ? before + ' ' : ''}${person}, `;
}

/** The addresses in a recipients field. */
export function addresses(field: string): string[] {
  return field.match(/[^\s<>,;"]+@[^\s<>,;"]+/g) ?? [];
}

/** A recipients field to send: without the comma left for the next one. */
export function recipients(field: string): string {
  return field.trim().replace(/,+$/, '').trim();
}
