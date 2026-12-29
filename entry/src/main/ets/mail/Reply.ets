import { MailThread, Message, OutgoingMessage } from 'libhitechcloud_mail_harmony.so';
import { longDate } from './Dates';

/** What the composer opens with. */
export interface Draft {
  accountId: string;
  message: OutgoingMessage;
}

export function emptyDraft(accountId: string): Draft {
  const message: OutgoingMessage = { to: '', cc: '', bcc: '', subject: '', body: '' };
  return { accountId: accountId, message: message };
}

/** An answer to one message: to its Reply-To, else its sender, with its text quoted. */
export function replyTo(accountId: string, thread: MailThread, subject: string, message: Message): Draft {
  const quoted = message.text.split('\n').map((line: string) => `> ${line}`).join('\n');
  const from = message.from.name.length > 0 ? message.from.name : message.from.address;
  const answer: OutgoingMessage = {
    to: (message.replyTo ?? message.from).address,
    cc: '',
    bcc: '',
    subject: /^re:/i.test(subject) ? subject : `Re: ${subject}`,
    body: `\n\n${longDate(message.timestampMs)}, ${from}:\n${quoted}`,
    replyThreadId: thread.id,
    replyMessageId: message.messageId
  };
  return { accountId: accountId, message: answer };
}
