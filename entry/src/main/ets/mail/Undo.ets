import { apply, applyMany, undoing } from 'libhitechcloud_mail_harmony.so';

/** How to take back a change that took conversations out of a list, and what to say was done. */
export interface Undo {
  words: ResourceStr;
  change: () => Promise<Object | void>;
}

function done(action: string, count: number): ResourceStr | undefined {
  switch (action) {
    case 'done':
      return count > 1 ? $r('app.string.did_done_many', count) : $r('app.string.did_done');
    case 'trash':
      return count > 1 ? $r('app.string.did_trash_many', count) : $r('app.string.did_trash');
    case 'spam':
      return count > 1 ? $r('app.string.did_spam_many', count) : $r('app.string.did_spam');
    case 'notSpam':
    case 'untrash':
      return $r('app.string.did_put_back');
    default:
      return undefined;
  }
}

/** The way back from `action` on these conversations; none when there is none. */
export function undoOf(ids: Map<string, string[]>, action: string): Undo | undefined {
  let count = 0;
  ids.forEach((threads: string[]) => {
    count += threads.length;
  });
  const words = done(action, count);
  const back = undoing(action);
  if (words === undefined || back === null || back === undefined || count === 0) {
    return undefined;
  }
  return {
    words: words,
    change: async () => {
      let failed = 0;
      await Promise.all(Array.from(ids.keys()).map(async (account: string) => {
        const threads = ids.get(account) ?? [];
        if (threads.length === 1) {
          await apply(account, threads[0], back);
        } else {
          failed += (await applyMany(account, threads, back)).length;
        }
      }));
      if (failed > 0) {
        throw new Error('failed: Some conversations could not be put back.');
      }
    }
  };
}

export function undoOne(accountId: string, threadId: string, action: string): Undo | undefined {
  return undoOf(new Map<string, string[]>([[accountId, [threadId]]]), action);
}
