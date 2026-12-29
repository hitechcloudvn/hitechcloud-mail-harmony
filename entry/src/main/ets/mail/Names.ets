import { MailboxEntry } from 'libhitechcloud_mail_harmony.so';

/** A mailbox's name: the app's for the ones every account has, a folder's own for the rest. */
export function mailboxName(entry: MailboxEntry): ResourceStr {
  switch (entry.mailbox) {
    case 'inbox':
      return $r('app.string.inbox');
    case 'starred':
      return $r('app.string.starred');
    case 'important':
      return $r('app.string.important');
    case 'snoozed':
      return $r('app.string.snoozed');
    case 'drafts':
      return $r('app.string.drafts');
    case 'sent':
      return $r('app.string.sent');
    case 'done':
      return $r('app.string.done_mailbox');
    case 'allMail':
      return $r('app.string.all_mail');
    case 'spam':
      return $r('app.string.spam');
    case 'trash':
      return $r('app.string.trash');
    default:
      return entry.name ?? entry.mailbox;
  }
}

export function fileSize(bytes: number): string {
  if (bytes < 1024) {
    return `${bytes} B`;
  }
  const kilobytes = bytes / 1024;
  return kilobytes < 1024 ? `${Math.round(kilobytes)} KB` : `${(kilobytes / 1024).toFixed(1)} MB`;
}
