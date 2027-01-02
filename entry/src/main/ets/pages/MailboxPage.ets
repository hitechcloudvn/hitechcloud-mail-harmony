import {
  Account,
  allInboxes,
  apply,
  applyMany,
  cachedAllInboxes,
  cachedThreads,
  catchUp,
  doDue,
  emptyBin,
  gatekeeperWaiting,
  loadMore,
  MailboxCount,
  mailboxCounts,
  MailboxEntry,
  mailboxes,
  preferences,
  refreshMailbox,
  search,
  snooze,
  ThreadPage as Page,
  ThreadRow,
  unsnooze
} from 'libhitechcloud_mail_harmony.so';
import { accountName, firstChoice } from '../mail/Accounts';
import { longDate } from '../mail/Dates';
import { MailError } from '../mail/MailError';
import { mailboxGlyph, mailboxName } from '../mail/Names';
import { Compose } from '../mail/Compose';
import { GROUP_BY_SENDER, linesOf, ListLine } from '../mail/Senders';
import { asks, SEARCH_WORDS, SearchWord, toggled } from '../mail/SearchWords';
import { snoozeChoices } from '../mail/Snoozes';
import { Undo, undoOf, undoOne } from '../mail/Undo';
import { AvatarView } from '../views/AvatarView';
import { GlyphButton, MenuButton } from '../views/GlyphButton';
import { TimeChoice, TimeSheet } from '../views/TimeSheet';
import { SenderGroupView } from '../views/SenderGroupView';
import { RowState, ThreadRowView } from '../views/ThreadRowView';
import { FilterParams } from './FiltersPage';
import { GatekeeperParams } from './GatekeeperPage';
import { ThreadParams } from './ThreadPage';

const INBOX: MailboxEntry = { mailbox: 'inbox' };
/** Shown as the account: every account's inbox together. */
const ALL = '';
/** How many more of each account's threads a page of ALL has. */
const PAGE = 50;
/** How long a change can be undone from the bar, in ms. */
const UNDO_TIME = 7000;
/** How far from the left edge a swipe that draws the drawer out may start. */
const EDGE = 48;
const SEARCH_FIELD = 'searchField';

@Component
export struct MailboxPage {
  @Prop @Watch('accountsChanged') accounts: Account[];
  @Consume('pages') pages: NavPathStack;
  @State private accountId: string = '';
  @State private entry: MailboxEntry = INBOX;
  @State private entries: MailboxEntry[] = [];
  @State private rows: RowState[] = [];
  /** Mail is grouped by sender: Settings says so here when that changes. */
  @StorageProp(GROUP_BY_SENDER) @Watch('groupingChanged') private grouping: boolean = preferences().groupBySender;
  /** The senders whose conversations are shown under their line. */
  @State private openSenders: string[] = [];
  /** Counts the changes to rows that a sender's line shows too, to draw it again. */
  @State private turn: number = 0;
  @State private refreshing: boolean = false;
  @State private loadingMore: boolean = false;
  @State private notice: ResourceStr = '';
  /** The drawer with the accounts and mailboxes is out. */
  @Consume('drawer') private drawer: boolean;
  /** The search has the top bar. */
  @Consume('searching') @Watch('searchingChanged') private searching: boolean;
  /** What stands in the search field. */
  @State private typed: string = '';
  /** The Compose button is its glyph alone: the list is scrolling down. */
  @State private small: boolean = false;
  /** What is searched for; empty shows the mailbox. */
  @State private query: string = '';
  /** The thread a time is being chosen for. */
  @State private snoozing: boolean = false;
  /** Several threads are being chosen (Back ends it), and how many are. */
  @Consume('choosing') @Watch('choosingChanged') private selecting: boolean;
  @State private chosen: number = 0;
  @State private chosenUnread: boolean = false;
  /** How many people Gatekeeper holds back from this inbox. */
  @State private waiting: number = 0;
  @State private emptying: boolean = false;
  /** The number beside each mailbox, by its name. */
  @State private counts: Map<string, number> = new Map();
  /** The last change, while it can be undone. */
  @State private undo: Undo | undefined = undefined;
  private undoTimer: number = -1;
  private toSnooze: RowState | undefined = undefined;
  private nextPage: string | undefined = undefined;
  /** How many of each account's threads ALL lists. */
  private perAccount: number = PAGE;
  /** Counts what the list shows, so that an answer about an earlier list is dropped. */
  private showing: number = 0;
  /** Which of those a refresh is under way for: Refresh asks for one of its own when it starts to spin. */
  private refreshingFor: number = 0;

  aboutToAppear(): void {
    if (this.accounts.length > 1) {
      this.show(ALL, INBOX);
    } else {
      this.show(this.accounts[0].id, INBOX);
    }
  }

  private accountsChanged(): void {
    const there = this.accountId === ALL ? this.accounts.length > 1 :
      this.accounts.some((one: Account) => one.id === this.accountId);
    if (this.accounts.length > 0 && !there) {
      this.show(this.accounts[0].id, INBOX);
    } else if (this.accountId === ALL && this.accounts.length > 0) {
      const ids = this.accounts.map((one: Account) => one.id);
      if (this.rows.some((row: RowState) => !ids.includes(row.accountId))) {
        this.rows = this.rows.filter((row: RowState) => ids.includes(row.accountId));
        this.refresh();
      }
    }
  }

  private groupingChanged(): void {
    // A search lists each conversation; the mailbox is read again after it.
    if (this.query.length === 0) {
      this.show(this.accountId, this.entry);
    }
  }

  private choosingChanged(): void {
    if (!this.selecting) {
      this.stopChoosing();
    }
  }

  private searchingChanged(): void {
    if (!this.searching) {
      this.typed = '';
      this.find('');
    }
  }

  /** Shows another list, picked in the drawer or the account menu. */
  private pick(accountId: string, entry: MailboxEntry): void {
    this.drawer = false;
    this.query = '';
    this.searching = false;
    this.show(accountId, entry);
  }

  /** Opens a page from the drawer. */
  private go(page: string, params?: Object): void {
    this.drawer = false;
    this.pages.pushPathByName(page, params);
  }

  /** The numbers in the drawer: as last counted, then counted again. */
  private async count(look: boolean): Promise<void> {
    const accountId = this.accountId;
    if (accountId === ALL) {
      return;
    }
    try {
      const counts = await mailboxCounts(accountId, look);
      if (accountId === this.accountId) {
        this.counts = new Map(counts.map((one: MailboxCount): [string, number] => [one.mailbox, one.count]));
      }
    } catch (_) {
      // Those shown stay.
    }
  }

  private openDrawer(): void {
    this.drawer = true;
    this.count(false).then(() => this.count(true));
  }

  private hideUndo(): void {
    clearTimeout(this.undoTimer);
    this.undo = undefined;
  }

  /** Offers `undo` for a while. It waits for `change` first, which may still be under way. */
  private offer(undo: Undo | undefined, change: Promise<Object | void>): void {
    this.hideUndo();
    if (undo === undefined) {
      return;
    }
    const offered: Undo = {
      words: undo.words,
      change: async () => {
        await change;
        await undo.change();
      }
    };
    this.undo = offered;
    this.undoTimer = setTimeout(() => {
      if (this.undo === offered) {
        this.undo = undefined;
      }
    }, UNDO_TIME);
  }

  private async takeBack(undo: Undo): Promise<void> {
    this.hideUndo();
    try {
      await undo.change();
    } catch (error) {
      this.toast(MailError.from((error as Error).message).text);
    }
    // As the server has them, once a refresh under way is done with.
    this.refreshingFor = 0;
    this.showing += 1;
    this.refresh();
  }

  private async show(accountId: string, entry: MailboxEntry): Promise<void> {
    this.showing += 1;
    const showing = this.showing;
    if (accountId !== this.accountId) {
      this.entries = [];
      this.counts = new Map();
    }
    this.accountId = accountId;
    this.entry = entry;
    this.query = '';
    this.rows = [];
    this.openSenders = [];
    this.nextPage = undefined;
    this.perAccount = PAGE;
    this.notice = '';
    this.small = false;
    this.waiting = 0;
    this.stopChoosing();
    this.listMailboxes();
    this.countWaiting();
    try {
      const kept = accountId === ALL ? await cachedAllInboxes() : await cachedThreads(accountId, entry.mailbox);
      if (showing === this.showing) {
        this.rows = kept.map((row) => new RowState(row, accountId));
      }
    } catch (_) {
      // Refreshing says what is wrong.
    }
    if (showing === this.showing) {
      this.refresh();
    }
  }

  private async listMailboxes(): Promise<void> {
    const accountId = this.accountId;
    if (accountId === ALL) {
      return;
    }
    try {
      const entries = await mailboxes(accountId);
      if (accountId === this.accountId) {
        this.entries = entries;
      }
    } catch (_) {
      // The menu then offers the inbox alone.
    }
  }

  /** Who waits in Gatekeeper, as the last look at the inbox left it. */
  private async countWaiting(): Promise<void> {
    const showing = this.showing;
    if (this.entry.mailbox !== 'inbox' || this.query.length > 0) {
      this.waiting = 0;
      return;
    }
    try {
      const rows = await gatekeeperWaiting(this.accountId === ALL ? undefined : this.accountId, false);
      if (showing === this.showing) {
        this.waiting = new Set(rows.map((row: ThreadRow) =>
        `${row.accountId ?? ''} ${(row.senderAddress ?? '').toLowerCase()}`)).size;
      }
    } catch (_) {
      // Counted again with the next refresh.
    }
  }

  /** Rows read again, those chosen still chosen. */
  private fresh(threads: ThreadRow[], accountId: string): RowState[] {
    const chosen = new Set(this.rows.filter((row: RowState) => row.chosen)
      .map((row: RowState) => `${row.accountId} ${row.id}`));
    const rows = threads.map((thread: ThreadRow) => new RowState(thread, accountId));
    rows.forEach((row: RowState) => {
      row.chosen = chosen.has(`${row.accountId} ${row.id}`);
    });
    this.countChosen(rows);
    return rows;
  }

  private stopChoosing(): void {
    this.selecting = false;
    this.rows.forEach((row: RowState) => {
      row.chosen = false;
    });
    this.countChosen(this.rows);
  }

  private countChosen(rows: RowState[]): void {
    const chosen = rows.filter((row: RowState) => row.chosen);
    this.chosen = chosen.length;
    this.chosenUnread = chosen.some((row: RowState) => row.unread);
    this.turn += 1;
  }

  /** Chooses it, or no more: the first one starts choosing, and the last one ends it. */
  private toggle(row: RowState): void {
    row.chosen = !row.chosen;
    this.countChosen(this.rows);
    this.selecting = this.chosen > 0;
  }

  /** Chooses all of a sender's conversations, or no more. */
  private toggleGroup(line: ListLine): void {
    const chosen = !line.chosen;
    line.group.forEach((row: RowState) => {
      row.chosen = chosen;
    });
    this.countChosen(this.rows);
    this.selecting = this.chosen > 0;
  }

  /** Shows a sender's conversations under their line, or no more. */
  private openGroup(line: ListLine): void {
    const sender = line.row.correspondent;
    this.openSenders = line.open ? this.openSenders.filter((one: string) => one !== sender) :
      this.openSenders.concat(sender);
  }

  /** The lines of the list. `turn` is asked for so that a change to a row draws them again. */
  private lines(turn: number): ListLine[] {
    return turn < 0 ? [] : linesOf(this.rows, this.openSenders);
  }

  /** One change to all that are chosen; `leaves` takes them out of the list. */
  private async actOnChosen(action: string, leaves: boolean): Promise<void> {
    const rows = this.rows.filter((row: RowState) => row.chosen);
    this.stopChoosing();
    if (rows.length === 0) {
      return;
    }
    const showing = this.showing;
    if (leaves) {
      this.rows = this.rows.filter((row: RowState) => !rows.includes(row));
    } else {
      rows.forEach((row: RowState) => {
        if (action === 'markRead' || action === 'markUnread') {
          row.unread = action === 'markUnread';
        } else if (action === 'star') {
          row.starred = true;
        }
      });
      this.turn += 1;
    }
    const ids = new Map<string, string[]>();
    rows.forEach((row: RowState) => {
      ids.set(row.accountId, (ids.get(row.accountId) ?? []).concat(row.id));
    });
    let failure: ResourceStr = '';
    let failed = 0;
    const change = Promise.all(Array.from(ids.keys()).map(async (id: string) => {
      const threads = ids.get(id) ?? [];
      try {
        failed += (await applyMany(id, threads, action)).length;
      } catch (error) {
        failed += threads.length;
        failure = MailError.from((error as Error).message).text;
      }
    }));
    if (leaves) {
      this.offer(undoOf(ids, action), change);
    }
    await change;
    if (failed > 0) {
      this.hideUndo();
      this.toast(failure !== '' ? failure : $r('app.string.some_not_changed', failed));
      // As the server has them.
      if (showing === this.showing) {
        this.refresh();
      }
    }
  }

  private askToEmpty(): void {
    const accountId = this.accountId;
    const mailbox = this.entry.mailbox;
    this.getUIContext().showAlertDialog({
      title: mailbox === 'trash' ? $r('app.string.empty_trash') : $r('app.string.empty_spam'),
      message: $r('app.string.empty_detail'),
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.delete_for_good'),
        fontColor: $r('app.color.bad'),
        action: () => {
          this.empty(accountId, mailbox);
        }
      }
    });
  }

  private async empty(accountId: string, mailbox: string): Promise<void> {
    this.emptying = true;
    this.stopChoosing();
    try {
      await emptyBin(accountId, mailbox);
    } catch (error) {
      this.toast(MailError.from((error as Error).message).text);
    } finally {
      this.emptying = false;
    }
    if (this.accountId === accountId && this.entry.mailbox === mailbox) {
      this.show(accountId, this.entry);
    }
  }

  private openGatekeeper(): void {
    const params: GatekeeperParams = {
      accountId: this.accountId === ALL ? undefined : this.accountId,
      closed: () => {
        if (this.entry.mailbox === 'inbox' && this.query.length === 0) {
          this.countWaiting();
          this.refresh();
        }
      }
    };
    this.pages.pushPathByName('gatekeeper', params);
  }

  /** The accounts the list is of. */
  private listed(): string[] {
    return this.accountId === ALL ? this.accounts.map((one: Account) => one.id) : [this.accountId];
  }

  /** Sends and makes what waited, and what is due by now. */
  private async catchUp(): Promise<void> {
    await Promise.all(this.listed().map(async (id: string) => {
      try {
        await catchUp(id);
        await doDue(id);
      } catch (_) {
        // Refreshing says what is wrong.
      }
    }));
  }

  private async readPage(query: string): Promise<Page> {
    if (this.accountId !== ALL) {
      return query.length > 0 ? search(this.accountId, query) : refreshMailbox(this.accountId, this.entry.mailbox);
    }
    if (query.length === 0) {
      const all = await allInboxes(this.perAccount);
      if (all.failedAccounts > 0) {
        this.notice = $r('app.string.some_accounts_failed');
      }
      return { threads: all.threads, nextPage: all.threads.length >= this.perAccount ? 'more' : undefined };
    }
    // Every account's first page of answers, newest first; an account that fails is said.
    let threads: ThreadRow[] = [];
    let failed: Error | undefined = undefined;
    const ids = this.listed();
    const pages = await Promise.all(ids.map((id: string) => search(id, query).catch((error: Error) => {
      failed = error;
      return undefined;
    })));
    pages.forEach((page: Page | undefined, at: number) => {
      page?.threads.forEach((row: ThreadRow) => {
        row.accountId = ids[at];
        threads.push(row);
      });
    });
    if (failed !== undefined) {
      if (pages.every((page: Page | undefined) => page === undefined)) {
        throw failed as Error;
      }
      this.notice = $r('app.string.some_accounts_failed');
    }
    threads = threads.sort((a: ThreadRow, b: ThreadRow) => b.timestampMs - a.timestampMs);
    return { threads: threads };
  }

  private async refresh(): Promise<void> {
    const showing = this.showing;
    if (this.refreshingFor === showing) {
      return;
    }
    this.refreshingFor = showing;
    const accountId = this.accountId;
    this.refreshing = true;
    this.notice = '';
    try {
      if (this.query.length === 0) {
        await this.catchUp();
      }
      if (showing !== this.showing) {
        return;
      }
      const page = await this.readPage(this.query);
      if (showing === this.showing) {
        this.rows = this.fresh(page.threads, accountId);
        this.nextPage = page.nextPage;
        this.listMailboxes();
        this.countWaiting();
      }
    } catch (error) {
      if (showing === this.showing) {
        this.notice = MailError.from((error as Error).message).text;
      }
    } finally {
      if (showing === this.showing) {
        this.refreshing = false;
        this.refreshingFor = 0;
      }
    }
  }

  private async more(): Promise<void> {
    const page = this.nextPage;
    if (page === undefined || this.loadingMore || this.refreshing) {
      return;
    }
    const showing = this.showing;
    this.loadingMore = true;
    const accountId = this.accountId;
    try {
      let next: Page;
      if (accountId === ALL) {
        this.perAccount += PAGE;
        next = await this.readPage('');
      } else {
        next = this.query.length > 0 ? await search(accountId, this.query, page) :
          await loadMore(accountId, this.entry.mailbox, page);
      }
      if (showing === this.showing) {
        const read = accountId === ALL ? this.fresh(next.threads, accountId) :
          next.threads.map((row) => new RowState(row, accountId));
        const shown = new Set(this.rows.map((row: RowState) => `${row.accountId} ${row.id}`));
        const added = read.filter((row: RowState) => !shown.has(`${row.accountId} ${row.id}`));
        // ALL is read whole again, each account further back: in its order.
        this.rows = accountId === ALL ? read : this.rows.concat(added);
        if (added.length === 0) {
          next.nextPage = undefined;
        }
        this.nextPage = next.nextPage;
      }
    } catch (_) {
      // Scrolling to the end again asks again.
    } finally {
      this.loadingMore = false;
    }
  }

  private find(text: string): void {
    const query = text.trim();
    if (query.length === 0) {
      this.typed = '';
      if (this.query.length > 0) {
        this.show(this.accountId, this.entry);
      }
      return;
    }
    this.showing += 1;
    this.query = query;
    this.typed = query;
    this.searching = true;
    this.waiting = 0;
    this.stopChoosing();
    this.rows = [];
    this.nextPage = undefined;
    this.refresh();
  }

  /** Takes the row away at once, and puts it back if the change was refused. */
  private async leave(row: RowState, change: () => Promise<Object | void>, undo?: Undo): Promise<void> {
    // Found again: refreshing meanwhile (the thread was open) made another row of it.
    const at = this.rows.findIndex((one: RowState) => one.is(row));
    const showing = this.showing;
    if (at >= 0) {
      this.rows[at].chosen = false;
      this.rows.splice(at, 1);
      this.countChosen(this.rows);
    }
    const changed = change();
    this.offer(undo, changed);
    try {
      await changed;
    } catch (error) {
      this.hideUndo();
      if (at >= 0 && showing === this.showing && !this.rows.some((one: RowState) => one.is(row))) {
        this.rows.splice(Math.min(at, this.rows.length), 0, row);
      }
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private act(row: RowState, action: string): void {
    this.leave(row, () => apply(row.accountId, row.id, action), undoOne(row.accountId, row.id, action));
  }

  private snooze(row: RowState, choice: TimeChoice): void {
    this.leave(row, () => snooze(row.accountId, row.id, choice.atMs, choice.onlyIfNoReply), {
      words: $r('app.string.did_snooze', longDate(choice.atMs)),
      change: () => unsnooze(row.accountId, row.id)
    });
  }

  private unsnooze(row: RowState): void {
    this.leave(row, () => unsnooze(row.accountId, row.id));
  }

  private askWhen(row: RowState): void {
    this.toSnooze = row;
    this.snoozing = true;
  }

  private async star(row: RowState): Promise<void> {
    const starred = !row.starred;
    row.starred = starred;
    try {
      await apply(row.accountId, row.id, starred ? 'star' : 'unstar');
    } catch (error) {
      row.starred = !starred;
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private async markRead(row: RowState, read: boolean): Promise<void> {
    const before = row.unread;
    row.unread = !read;
    this.turn += 1;
    try {
      await apply(row.accountId, row.id, read ? 'markRead' : 'markUnread');
    } catch (error) {
      row.unread = before;
      this.turn += 1;
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private openThread(row: RowState): void {
    if (this.entry.mailbox === 'drafts' && this.query.length === 0) {
      const draft: Compose = {
        accountId: row.accountId,
        kind: 'draft',
        threadId: row.id,
        closed: () => {
          // Saved it is another draft on some servers, and sent or deleted it is gone.
          if (this.entry.mailbox === 'drafts') {
            this.refresh();
          }
        }
      };
      this.pages.pushPathByName('compose', draft);
      return;
    }
    const params: ThreadParams = {
      accountId: row.accountId,
      mailbox: this.query.length > 0 ? 'allMail' : this.entry.mailbox,
      threadId: row.id,
      subject: row.subject,
      unread: row.unread,
      read: () => {
        const shown = this.rows.find((one: RowState) => one.is(row)) ?? row;
        shown.unread = false;
        this.turn += 1;
      },
      starred: row.starred,
      starChanged: (starred: boolean) => {
        const shown = this.rows.find((one: RowState) => one.is(row)) ?? row;
        shown.starred = starred;
      },
      leave: (change: () => Promise<Object | void>, undo?: Undo) => {
        this.leave(row, change, undo);
      },
      markUnread: () => {
        this.markRead(this.rows.find((one: RowState) => one.is(row)) ?? row, false);
      }
    };
    this.pages.pushPathByName('thread', params);
  }

  private named(id: string): string {
    return accountName(this.accounts.find((one: Account) => one.id === id));
  }

  /** What was just done, with the way back. */
  @Builder
  private undoBar(undo: Undo) {
    Row({ space: 12 }) {
      Text(undo.words).fontSize(15).fontColor(Color.White).maxLines(2).layoutWeight(1)
      Button($r('app.string.undo'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
        .fontColor('#B9AEFF')
        .fontSize(15)
        .onClick(() => {
          this.takeBack(undo);
        })
    }
    .width('90%')
    .padding({ left: 16, right: 8, top: 8, bottom: 8 })
    .margin({ bottom: 92 })
    .constraintSize({ maxWidth: 480 })
    .borderRadius(14)
    .backgroundColor('#F0231F33')
  }

  /** Common searches, each one tap: they add up, and narrow what is typed. */
  @Builder
  private searchWords() {
    Scroll() {
      Row({ space: 8 }) {
        ForEach(SEARCH_WORDS, (one: SearchWord) => {
          Text(one.name)
            .fontSize(13)
            .fontColor(asks(this.query, one.word) ? Color.White : $r('app.color.text_primary'))
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .borderRadius(18)
            .backgroundColor(asks(this.query, one.word) ? $r('app.color.accent') : $r('app.color.surface'))
            .onClick(() => {
              this.find(toggled(this.query, one.word, this.entry.mailbox === 'inbox'));
            })
        }, (one: SearchWord) => `${one.word} ${asks(this.query, one.word)}`)
      }
      .padding({ left: 16, right: 16, top: 4, bottom: 6 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .align(Alignment.Start)
    .width('100%')
  }

  @Builder
  private snoozeSheet() {
    TimeSheet({
      heading: $r('app.string.snooze_until'),
      choices: snoozeChoices(),
      chose: (choice: TimeChoice) => {
        this.snoozing = false;
        if (this.toSnooze !== undefined) {
          this.snooze(this.toSnooze, choice);
        }
      }
    })
  }

  @Builder
  private rowMenu(row: RowState) {
    Menu() {
      MenuItem({ content: $r('app.string.select') }).onClick(() => {
        this.toggle(row);
      })
      MenuItem({ content: row.starred ? $r('app.string.unstar') : $r('app.string.star') }).onClick(() => {
        this.star(row);
      })
      MenuItem({ content: row.unread ? $r('app.string.mark_read') : $r('app.string.mark_unread') }).onClick(() => {
        this.markRead(row, row.unread);
      })
      if (this.entry.mailbox === 'snoozed' || this.entry.mailbox === 'reminders') {
        MenuItem({ content: $r('app.string.unsnooze') }).onClick(() => {
          this.unsnooze(row);
        })
      } else if (this.entry.mailbox !== 'spam' && this.entry.mailbox !== 'trash') {
        MenuItem({ content: $r('app.string.snooze') }).onClick(() => {
          this.askWhen(row);
        })
      }
      if (this.entry.mailbox === 'spam') {
        MenuItem({ content: $r('app.string.not_spam') }).onClick(() => {
          this.act(row, 'notSpam');
        })
      } else if (this.entry.mailbox === 'trash') {
        MenuItem({ content: $r('app.string.untrash') }).onClick(() => {
          this.act(row, 'untrash');
        })
      } else {
        MenuItem({ content: $r('app.string.report_spam') }).onClick(() => {
          this.act(row, 'spam');
        })
      }
    }
  }

  /** What can be done to those chosen, in place of the search bar. */
  @Builder
  private chosenBar() {
    Row() {
      GlyphButton({
        icon: $r('app.media.close'), words: $r('app.string.cancel'), act: () => {
          this.stopChoosing();
        }
      })
      Text(`${this.chosen}`)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .padding({ left: 8 })
        .layoutWeight(1)
      if (this.entry.mailbox === 'inbox' && this.query.length === 0) {
        GlyphButton({
          icon: $r('app.media.archive'), words: $r('app.string.done'), on: this.chosen > 0, act: () => {
            this.actOnChosen('done', true);
          }
        })
      }
      if (this.entry.mailbox !== 'trash') {
        GlyphButton({
          icon: $r('app.media.trash_can'), words: $r('app.string.move_to_trash'), on: this.chosen > 0, act: () => {
            this.actOnChosen('trash', true);
          }
        })
      }
      GlyphButton({
        icon: this.chosenUnread ? $r('app.media.mail_open') : $r('app.media.mail'),
        words: this.chosenUnread ? $r('app.string.mark_read') : $r('app.string.mark_unread'),
        on: this.chosen > 0,
        act: () => {
          this.actOnChosen(this.chosenUnread ? 'markRead' : 'markUnread', false);
        }
      })
      MenuButton({
        menu: () => {
          this.chosenMenu();
        }
      })
    }
    .width('100%')
    .height(64)
    .padding({ left: 8, right: 8 })
  }

  @Builder
  private chosenMenu() {
    Menu() {
      MenuItem({ content: $r('app.string.select_all') }).onClick(() => {
        this.rows.forEach((row: RowState) => {
          row.chosen = true;
        });
        this.countChosen(this.rows);
      })
      MenuItem({ content: $r('app.string.star') }).enabled(this.chosen > 0).onClick(() => {
        this.actOnChosen('star', false);
      })
      if (this.entry.mailbox === 'spam') {
        MenuItem({ content: $r('app.string.not_spam') }).enabled(this.chosen > 0).onClick(() => {
          this.actOnChosen('notSpam', true);
        })
      } else if (this.entry.mailbox === 'trash') {
        MenuItem({ content: $r('app.string.untrash') }).enabled(this.chosen > 0).onClick(() => {
          this.actOnChosen('untrash', true);
        })
      } else {
        MenuItem({ content: $r('app.string.report_spam') }).enabled(this.chosen > 0).onClick(() => {
          this.actOnChosen('spam', true);
        })
      }
    }
  }

  @Builder
  private swipe(row: RowState) {
    Row({ space: 8 }) {
      if (this.entry.mailbox === 'inbox') {
        Button({ type: ButtonType.Circle }) {
          Image($r('app.media.archive')).width(20).height(20).fillColor(Color.White)
        }
        .width(44)
        .height(44)
        .backgroundColor($r('app.color.good'))
        .accessibilityText($r('app.string.done'))
        .onClick(() => {
          this.act(row, 'done');
        })
      }
      if (this.entry.mailbox === 'inbox') {
        Button({ type: ButtonType.Circle }) {
          Image($r('app.media.clock')).width(20).height(20).fillColor(Color.White)
        }
        .width(44)
        .height(44)
        .backgroundColor($r('app.color.warning'))
        .accessibilityText($r('app.string.snooze'))
        .onClick(() => {
          this.askWhen(row);
        })
      }
      if (this.entry.mailbox !== 'trash') {
        Button({ type: ButtonType.Circle }) {
          Image($r('app.media.trash_can')).width(20).height(20).fillColor(Color.White)
        }
        .width(44)
        .height(44)
        .backgroundColor($r('app.color.bad'))
        .accessibilityText($r('app.string.move_to_trash'))
        .onClick(() => {
          this.act(row, 'trash');
        })
      }
    }
    .padding({ left: 12, right: 12 })
  }

  @Builder
  private menuRow(glyph: Resource, text: ResourceStr, chosen: boolean, count: number, chose: () => void) {
    Row({ space: 16 }) {
      Image(glyph)
        .width(22)
        .height(22)
        .fillColor(chosen ? $r('app.color.accent') : $r('app.color.text_secondary'))
        .accessibilityText($r('app.string.selected'))
        .accessibilityLevel(chosen ? 'yes' : 'no')
      Text(text)
        .fontSize(16)
        .fontColor(chosen ? $r('app.color.accent') : $r('app.color.text_primary'))
        .fontWeight(chosen ? FontWeight.Medium : FontWeight.Regular)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (count > 0) {
        Text(count > 999 ? '999+' : `${count}`)
          .fontSize(13)
          .fontColor(chosen ? $r('app.color.accent') : $r('app.color.text_secondary'))
      }
    }
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .margin({ right: 12 })
    .borderRadius({ topRight: 24, bottomRight: 24 })
    .backgroundColor(chosen ? $r('app.color.surface') : Color.Transparent)
    .accessibilityGroup(true)
    .onClick(chose)
  }

  @Builder
  private heading(text: Resource) {
    Text(text)
      .fontSize(13)
      .fontColor($r('app.color.text_secondary'))
      .width('100%')
      .padding({ left: 20, top: 16, bottom: 4 })
  }

  /** Everywhere to go: the accounts, the mailboxes of the one shown, and the app's own pages. */
  @Builder
  private places() {
    Scroll() {
      Column() {
        Text($r('app.string.app_name'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .padding({ left: 20, top: 20, bottom: 4 })
        this.heading($r('app.string.accounts'))
        if (this.accounts.length > 1) {
          this.menuRow($r('app.media.inbox'), $r('app.string.all_inboxes'), this.accountId === ALL, 0, () => {
            this.pick(ALL, INBOX);
          })
        }
        ForEach(this.accounts, (one: Account) => {
          this.menuRow($r('app.media.person'), accountName(one), one.id === this.accountId, 0, () => {
            this.pick(one.id, INBOX);
          })
        }, (one: Account) => `${one.id} ${accountName(one)} ${one.id === this.accountId}`)
        this.menuRow($r('app.media.add'), $r('app.string.add_account'), false, 0, () => {
          this.go('addAccount');
        })
        if (this.accountId !== ALL) {
          this.heading($r('app.string.mailboxes'))
          ForEach(this.entries.length > 0 ? this.entries : [INBOX], (one: MailboxEntry) => {
            this.menuRow(mailboxGlyph(one), mailboxName(one), one.mailbox === this.entry.mailbox,
              this.counts.get(one.mailbox) ?? 0, () => {
              this.pick(this.accountId, one);
            })
          }, (one: MailboxEntry) =>
          `${one.mailbox} ${one.name ?? ''} ${this.counts.get(one.mailbox) ?? 0} ${one.mailbox === this.entry.mailbox}`)
        }
        Divider().color($r('app.color.line')).margin({ top: 12, bottom: 8 })
        this.menuRow($r('app.media.seal'), $r('app.string.gatekeeper'), false, 0, () => {
          this.drawer = false;
          this.openGatekeeper();
        })
        this.menuRow($r('app.media.note'), $r('app.string.notes'), false, 0, () => {
          this.go('notes');
        })
        if (this.accountId !== ALL) {
          this.menuRow($r('app.media.filter'), $r('app.string.filters'), false, 0, () => {
            const params: FilterParams = { accountId: this.accountId };
            this.go('filters', params);
          })
          this.menuRow($r('app.media.folder'), $r('app.string.folders'), false, 0, () => {
            this.go('folders', this.accountId);
          })
        }
        this.menuRow($r('app.media.settings'), $r('app.string.settings'), false, 0, () => {
          this.go('settings');
        })
      }
      .padding({ bottom: 32 })
    }
    .align(Alignment.Top)
    .width('100%')
    .height('100%')
  }

  /** The drawer over the dimmed page: a tap beside it, a swipe back or Back closes it. */
  @Builder
  private drawerOver() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.scrim'))
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
      .accessibilityText($r('app.string.close'))
      .onClick(() => {
        this.drawer = false;
      })
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.background'))
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      this.places()
    }
    .width('84%')
    .constraintSize({ maxWidth: 320 })
    .height('100%')
    .transition(TransitionEffect.move(TransitionEdge.START).animation({ duration: 250, curve: Curve.EaseOut }))
    .gesture(PanGesture({ direction: PanDirection.Left, distance: 16 }).onActionEnd((event: GestureEvent) => {
      if (event.offsetX < -40) {
        this.drawer = false;
      }
    }))
  }

  /** The account whose picture is in the top bar. */
  private shownAccount(): Account {
    return this.accounts.find((one: Account) => one.id === this.accountId) ??
      firstChoice(this.accounts) ?? this.accounts[0];
  }

  @Builder
  private accountMenu() {
    Menu() {
      if (this.accounts.length > 1) {
        MenuItem({ content: $r('app.string.all_inboxes') }).selected(this.accountId === ALL).onClick(() => {
          this.pick(ALL, INBOX);
        })
      }
      ForEach(this.accounts, (one: Account) => {
        MenuItem({ content: accountName(one) }).selected(one.id === this.accountId).onClick(() => {
          this.pick(one.id, INBOX);
        })
      }, (one: Account) => `${one.id} ${accountName(one)}`)
      MenuItem({ content: $r('app.string.add_account') }).onClick(() => {
        this.go('addAccount');
      })
      MenuItem({ content: $r('app.string.settings') }).onClick(() => {
        this.go('settings');
      })
    }
  }

  /** The search bar: the drawer, the search, and the account whose mail is shown. */
  @Builder
  private topBar() {
    Row() {
      GlyphButton({
        icon: $r('app.media.menu'), words: $r('app.string.menu'), act: () => {
          this.openDrawer();
        }
      })
      Text($r('app.string.search_in_mail'))
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .height('100%')
        .padding({ left: 4 })
        .layoutWeight(1)
        .onClick(() => {
          this.searching = true;
        })
      if (this.accounts.length > 0) {
        Stack() {
          AvatarView({
            name: accountName(this.shownAccount()),
            address: this.shownAccount().email,
            authenticity: 'unknown',
            side: 32
          })
        }
        .width(44)
        .height(44)
        .accessibilityText($r('app.string.accounts'))
        .bindMenu(this.accountMenu)
      }
    }
    .height(48)
    .padding({ left: 4, right: 4 })
    .margin({ left: 16, right: 16, top: 8, bottom: 8 })
    .borderRadius(24)
    .backgroundColor($r('app.color.surface'))
  }

  /** The same bar while searching. */
  @Builder
  private searchBar() {
    Row() {
      GlyphButton({
        icon: $r('app.media.back'), words: $r('app.string.back'), act: () => {
          this.searching = false;
        }
      })
      TextInput({ text: $$this.typed, placeholder: $r('app.string.search_in_mail') })
        .id(SEARCH_FIELD)
        .enterKeyType(EnterKeyType.Search)
        .backgroundColor(Color.Transparent)
        .padding({ left: 4, right: 4 })
        .layoutWeight(1)
        .onAppear(() => {
          if (this.query.length === 0) {
            // Once it is laid out: only then can it take the keyboard.
            setTimeout(() => {
              try {
                this.getUIContext().getFocusController().requestFocus(SEARCH_FIELD);
              } catch (_) {
                // A tap on it does the same.
              }
            }, 50);
          }
        })
        .onSubmit(() => {
          this.find(this.typed);
        })
        .onChange((text: string) => {
          if (text.length === 0 && this.searching) {
            this.find('');
          }
        })
      if (this.typed.length > 0) {
        GlyphButton({
          icon: $r('app.media.close'), words: $r('app.string.clear_search'), act: () => {
            this.typed = '';
          }
        })
      }
    }
    .height(48)
    .padding({ left: 4, right: 4 })
    .margin({ left: 16, right: 16, top: 8, bottom: 8 })
    .borderRadius(24)
    .backgroundColor($r('app.color.surface'))
  }

  @Builder
  private listMenu() {
    Menu() {
      if (this.entry.mailbox === 'inbox') {
        MenuItem({ content: $r('app.string.unread') }).onClick(() => {
          this.find('in:inbox is:unread');
        })
      }
      MenuItem({ content: $r('app.string.select') }).enabled(this.rows.length > 0).onClick(() => {
        this.selecting = true;
      })
      if ((this.entry.mailbox === 'trash' || this.entry.mailbox === 'spam') && this.accountId !== ALL) {
        MenuItem({ content: this.entry.mailbox === 'trash' ? $r('app.string.empty_trash') : $r('app.string.empty_spam') })
          .enabled(!this.emptying && this.rows.length > 0)
          .onClick(() => {
            this.askToEmpty();
          })
      }
    }
  }

  /** Which list this is, and what can be done with all of it. */
  @Builder
  private listLine() {
    Row({ space: 8 }) {
      Text(this.accountId === ALL ? $r('app.string.all_inboxes') : mailboxName(this.entry))
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .flexShrink(1)
      Text(this.accountId === ALL ? '' : this.named(this.accountId))
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      MenuButton({
        tint: $r('app.color.text_secondary'),
        menu: () => {
          this.listMenu();
        }
      })
    }
    .width('100%')
    .height(40)
    .padding({ left: 16, right: 12 })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        if (this.selecting) {
          this.chosenBar()
        } else if (this.searching) {
          this.searchBar()
          this.searchWords()
        } else {
          this.topBar()
          this.listLine()
        }
        if (this.notice !== '') {
          Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding({ left: 16, right: 16, top: 8 })
        }
        if (this.waiting > 0 && !this.selecting) {
          Row({ space: 8 }) {
            Text($r('app.string.gatekeeper_waiting', this.waiting))
              .fontSize(15)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Text($r('app.string.gatekeeper_look')).fontSize(15).fontColor($r('app.color.accent'))
          }
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .margin({ left: 16, right: 16, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))
          .onClick(() => {
            this.openGatekeeper();
          })
        }
        Refresh({ refreshing: $$this.refreshing }) {
          List() {
            ForEach(this.lines(this.turn), (line: ListLine) => {
              if (line.group.length > 0) {
                ListItem() {
                  SenderGroupView({
                    line: line,
                    pick: () => {
                      this.toggleGroup(line);
                    }
                  })
                }
                .onClick(() => {
                  this.openGroup(line);
                })
              } else {
                ListItem() {
                  ThreadRowView({
                    row: line.row,
                    account: this.accountId === ALL ? this.named(line.row.accountId) : '',
                    pick: () => {
                      this.toggle(line.row);
                    },
                    star: () => {
                      this.star(line.row);
                    }
                  })
                }
                .padding({ left: line.inside ? 20 : 0 })
                .swipeAction({ end: () => {
                  this.swipe(line.row);
                } })
                .onClick(() => {
                  if (this.selecting) {
                    this.toggle(line.row);
                  } else {
                    this.openThread(line.row);
                  }
                })
                .bindContextMenu(this.rowMenu(line.row), ResponseType.LongPress)
              }
            }, (line: ListLine) => line.key)
            if (this.loadingMore) {
              ListItem() {
                LoadingProgress().width(28).height(28).color($r('app.color.accent'))
              }
              .width('100%')
              .padding(12)
            }
            if (this.rows.length === 0 && !this.refreshing && this.notice === '') {
              ListItem() {
                Text($r('app.string.nothing_here'))
                  .fontSize(15)
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding(48)
              }
            }
          }
          .divider({ strokeWidth: 1, color: $r('app.color.line'), startMargin: 68 })
          .contentEndOffset(88)
          .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
          .width('100%')
          .height('100%')
          .onDidScroll((offset: number, state: ScrollState) => {
            if (state !== ScrollState.Idle && Math.abs(offset) > 1) {
              this.small = offset > 0;
            }
          })
          .onReachStart(() => {
            this.small = false;
          })
          .onReachEnd(() => {
            this.more();
          })
        }
        .layoutWeight(1)
        .onRefreshing(() => {
          this.refresh();
        })
      }
      .width('100%')
      .height('100%')
      .accessibilityLevel(this.drawer ? 'no-hide-descendants' : 'auto')
      .parallelGesture(PanGesture({ direction: PanDirection.Right, distance: 16 }).onActionEnd((event: GestureEvent) => {
        const from = event.fingerList.length > 0 ? event.fingerList[0].localX - event.offsetX : EDGE;
        if (from < EDGE && event.offsetX > 40 && !this.selecting && !this.searching) {
          this.openDrawer();
        }
      }))

      Button({ type: ButtonType.Capsule }) {
        Row({ space: 10 }) {
          Image($r('app.media.compose')).width(24).height(24).fillColor(Color.White)
          if (!this.small) {
            Text($r('app.string.compose')).fontSize(16).fontWeight(FontWeight.Medium).fontColor(Color.White).maxLines(1)
          }
        }
        .padding({ left: 16, right: this.small ? 16 : 20 })
      }
      .height(56)
      .margin(20)
      .animation({ duration: 200, curve: Curve.EaseOut })
      .backgroundColor($r('app.color.accent'))
      .shadow(ShadowStyle.OUTER_DEFAULT_MD)
      .accessibilityText($r('app.string.compose'))
      .accessibilityLevel(this.drawer ? 'no-hide-descendants' : 'auto')
      .onClick(() => {
        const from = this.accountId !== ALL ? this.accountId :
          (firstChoice(this.accounts) ?? this.accounts[0]).id;
        const draft: Compose = { accountId: from, kind: 'new' };
        this.pages.pushPathByName('compose', draft);
      })
      if (this.undo !== undefined) {
        Column() {
          this.undoBar(this.undo)
        }
        .width('100%')
        .hitTestBehavior(HitTestMode.Transparent)
      }
      Stack({ alignContent: Alignment.TopStart }) {
        if (this.drawer) {
          this.drawerOver()
        }
      }
      .width('100%')
      .height('100%')
      .hitTestBehavior(this.drawer ? HitTestMode.Default : HitTestMode.Transparent)
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.snoozing, this.snoozeSheet, {
      detents: [SheetSize.FIT_CONTENT],
      backgroundColor: $r('app.color.background')
    })
  }
}
