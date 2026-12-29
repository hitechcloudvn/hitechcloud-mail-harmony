import {
  Account,
  apply,
  cachedThreads,
  catchUp,
  coreVersion,
  loadMore,
  MailboxEntry,
  mailboxes,
  refreshMailbox,
  removeAccount,
  search,
  ThreadPage as Page
} from 'libhitechcloud_mail_harmony.so';
import { MailError } from '../mail/MailError';
import { mailboxName } from '../mail/Names';
import { Draft, emptyDraft } from '../mail/Reply';
import { RowState, ThreadRowView } from '../views/ThreadRowView';
import { ThreadParams } from './ThreadPage';

const INBOX: MailboxEntry = { mailbox: 'inbox' };

@Component
export struct MailboxPage {
  @Prop @Watch('accountsChanged') accounts: Account[];
  changed: () => void = () => {
  };
  @Consume('pages') pages: NavPathStack;
  @State private accountId: string = '';
  @State private entry: MailboxEntry = INBOX;
  @State private entries: MailboxEntry[] = [];
  @State private rows: RowState[] = [];
  @State private refreshing: boolean = false;
  @State private loadingMore: boolean = false;
  @State private notice: ResourceStr = '';
  @State private menu: boolean = false;
  /** What is searched for; empty shows the mailbox. */
  @State private query: string = '';
  private nextPage: string | undefined = undefined;
  /** Counts what the list shows, so that an answer about an earlier list is dropped. */
  private showing: number = 0;
  /** Which of those a refresh is under way for: Refresh asks for one of its own when it starts to spin. */
  private refreshingFor: number = 0;

  aboutToAppear(): void {
    const account = this.accounts.find((one: Account) => one.isDefault) ?? this.accounts[0];
    this.show(account.id, INBOX);
  }

  private accountsChanged(): void {
    if (this.accounts.length > 0 && !this.accounts.some((one: Account) => one.id === this.accountId)) {
      this.show(this.accounts[0].id, INBOX);
    }
  }

  private async show(accountId: string, entry: MailboxEntry): Promise<void> {
    this.showing += 1;
    const showing = this.showing;
    if (accountId !== this.accountId) {
      this.entries = [];
    }
    this.accountId = accountId;
    this.entry = entry;
    this.query = '';
    this.rows = [];
    this.nextPage = undefined;
    this.notice = '';
    this.listMailboxes();
    try {
      const kept = await cachedThreads(accountId, entry.mailbox);
      if (showing === this.showing) {
        this.rows = kept.map((row) => new RowState(row));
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
    try {
      const entries = await mailboxes(accountId);
      if (accountId === this.accountId) {
        this.entries = entries;
      }
    } catch (_) {
      // The menu then offers the inbox alone.
    }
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
      let page: Page;
      if (this.query.length > 0) {
        page = await search(accountId, this.query);
      } else {
        await catchUp(accountId).catch(() => {
        });
        page = await refreshMailbox(accountId, this.entry.mailbox);
      }
      if (showing === this.showing) {
        this.rows = page.threads.map((row) => new RowState(row));
        this.nextPage = page.nextPage;
        this.listMailboxes();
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
    try {
      const next = this.query.length > 0 ? await search(this.accountId, this.query, page) :
        await loadMore(this.accountId, this.entry.mailbox, page);
      if (showing === this.showing) {
        const shown = new Set(this.rows.map((row: RowState) => row.id));
        this.rows = this.rows.concat(next.threads.filter((row) => !shown.has(row.id)).map((row) => new RowState(row)));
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
      if (this.query.length > 0) {
        this.show(this.accountId, this.entry);
      }
      return;
    }
    this.showing += 1;
    this.query = query;
    this.rows = [];
    this.nextPage = undefined;
    this.refresh();
  }

  /** Takes the row away at once, and puts it back if the change was refused. */
  private async act(row: RowState, action: string): Promise<void> {
    // By its id: refreshing meanwhile (the thread was open) made another row of it.
    const at = this.rows.findIndex((one: RowState) => one.id === row.id);
    const showing = this.showing;
    if (at >= 0) {
      this.rows.splice(at, 1);
    }
    try {
      await apply(this.accountId, row.id, action);
    } catch (error) {
      if (at >= 0 && showing === this.showing && !this.rows.some((one: RowState) => one.id === row.id)) {
        this.rows.splice(Math.min(at, this.rows.length), 0, row);
      }
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private async star(row: RowState): Promise<void> {
    const starred = !row.starred;
    row.starred = starred;
    try {
      await apply(this.accountId, row.id, starred ? 'star' : 'unstar');
    } catch (error) {
      row.starred = !starred;
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private openThread(row: RowState): void {
    const params: ThreadParams = {
      accountId: this.accountId,
      threadId: row.id,
      subject: row.subject,
      unread: row.unread,
      read: () => {
        const shown = this.rows.find((one: RowState) => one.id === row.id) ?? row;
        shown.unread = false;
      },
      act: (action: string) => {
        this.act(row, action);
      }
    };
    this.pages.pushPathByName('thread', params);
  }

  private email(): string {
    return this.accounts.find((one: Account) => one.id === this.accountId)?.email ?? '';
  }

  private askToRemove(): void {
    const accountId = this.accountId;
    this.getUIContext().showAlertDialog({
      title: this.email(),
      message: $r('app.string.remove_account_detail'),
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.remove'),
        fontColor: $r('app.color.bad'),
        action: () => {
          removeAccount(accountId).then(() => {
            this.menu = false;
            this.changed();
          }).catch((error: Error) => {
            this.toast(MailError.from(error.message).text);
          });
        }
      }
    });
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
  private menuRow(text: ResourceStr, chosen: boolean, chose: () => void) {
    Text(text)
      .fontSize(16)
      .fontColor(chosen ? $r('app.color.accent') : $r('app.color.text_primary'))
      .fontWeight(chosen ? FontWeight.Medium : FontWeight.Regular)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .width('100%')
      .padding({ left: 20, right: 20, top: 12, bottom: 12 })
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

  @Builder
  private sheet() {
    Scroll() {
      Column() {
        this.heading($r('app.string.accounts'))
        ForEach(this.accounts, (one: Account) => {
          this.menuRow(one.email, one.id === this.accountId, () => {
            this.menu = false;
            this.show(one.id, INBOX);
          })
        }, (one: Account) => one.id)
        this.menuRow($r('app.string.add_account'), false, () => {
          this.menu = false;
          this.pages.pushPathByName('addAccount', undefined);
        })
        this.menuRow($r('app.string.remove_account'), false, () => {
          this.askToRemove();
        })
        this.heading($r('app.string.mailboxes'))
        ForEach(this.entries.length > 0 ? this.entries : [INBOX], (one: MailboxEntry) => {
          this.menuRow(mailboxName(one), one.mailbox === this.entry.mailbox, () => {
            this.menu = false;
            this.show(this.accountId, one);
          })
        }, (one: MailboxEntry) => `${one.mailbox} ${one.name ?? ''}`)
        Text(`HiTechCloud Mail · ${coreVersion()}`)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 20, bottom: 32 })
      }
    }
    .align(Alignment.Top)
    .width('100%')
    .height('100%')
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Row({ space: 8 }) {
          Button({ type: ButtonType.Circle }) {
            Image($r('app.media.menu')).width(22).height(22).fillColor($r('app.color.text_primary'))
          }
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .accessibilityText($r('app.string.mailboxes'))
          .onClick(() => {
            this.menu = true;
          })
          .bindSheet($$this.menu, this.sheet, {
            detents: [SheetSize.MEDIUM, SheetSize.LARGE],
            backgroundColor: $r('app.color.background')
          })
          Column() {
            Text(mailboxName(this.entry))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
            Text(this.email())
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .padding({ left: 8, right: 16, top: 8, bottom: 4 })
        Search({ value: this.query, placeholder: $r('app.string.search') })
          .margin({ left: 16, right: 16, bottom: 4 })
          .onSubmit((text: string) => {
            this.find(text);
          })
          .onChange((text: string) => {
            if (text.length === 0) {
              this.find('');
            }
          })
        if (this.notice !== '') {
          Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding({ left: 16, right: 16, top: 8 })
        }
        Refresh({ refreshing: $$this.refreshing }) {
          List() {
            ForEach(this.rows, (row: RowState) => {
              ListItem() {
                ThreadRowView({ row: row })
              }
              .swipeAction({ end: () => {
                this.swipe(row);
              } })
              .onClick(() => {
                this.openThread(row);
              })
              .gesture(LongPressGesture().onAction(() => {
                this.star(row);
              }))
            }, (row: RowState) => row.key)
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

      Button({ type: ButtonType.Circle }) {
        Image($r('app.media.compose')).width(24).height(24).fillColor(Color.White)
      }
      .width(56)
      .height(56)
      .margin(20)
      .backgroundColor($r('app.color.accent'))
      .shadow(ShadowStyle.OUTER_DEFAULT_MD)
      .accessibilityText($r('app.string.new_message'))
      .onClick(() => {
        const draft: Draft = emptyDraft(this.accountId);
        this.pages.pushPathByName('compose', draft);
      })
    }
    .width('100%')
    .height('100%')
  }
}
