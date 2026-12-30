import { apply, answerSender, gatekeeperWaiting, ThreadRow, undoSenderAnswer } from 'libhitechcloud_mail_harmony.so';
import { shortDate } from '../mail/Dates';
import { MailError } from '../mail/MailError';
import { AvatarView } from '../views/AvatarView';
import { ThreadParams } from './ThreadPage';

export interface GatekeeperParams {
  /** None for every account. */
  accountId?: string;
  closed: () => void;
}

/** Someone who waits, with their newest mail. */
class Waiting {
  readonly accountId: string;
  readonly address: string;
  readonly newest: ThreadRow;
  readonly count: number;

  constructor(accountId: string, newest: ThreadRow, count: number) {
    this.accountId = accountId;
    this.address = newest.senderAddress ?? '';
    this.newest = newest;
    this.count = count;
  }

  get key(): string {
    return `${this.accountId} ${this.address.toLowerCase()} ${this.newest.id} ${this.count}`;
  }
}

/** Each sender once, in the order of their newest mail. */
function bySender(rows: ThreadRow[], accountId: string): Waiting[] {
  const senders = new Map<string, ThreadRow[]>();
  rows.forEach((row: ThreadRow) => {
    const key = `${row.accountId ?? accountId} ${(row.senderAddress ?? '').toLowerCase()}`;
    senders.set(key, (senders.get(key) ?? []).concat(row));
  });
  return Array.from(senders.values())
    .map((mail: ThreadRow[]) => new Waiting(mail[0].accountId ?? accountId, mail[0], mail.length));
}

/** People whose mail waits for an answer: let in, or blocked. */
@Component
export struct GatekeeperPage {
  params: GatekeeperParams | undefined = undefined;
  @Consume('pages') pages: NavPathStack;
  @State private waiting: Waiting[] = [];
  @State private loading: boolean = true;
  @State private busy: boolean = false;
  @State private notice: ResourceStr = '';
  /** Answered last, while that can be undone. */
  @State private answered: Waiting | undefined = undefined;
  @State private letIn: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  aboutToDisappear(): void {
    this.params?.closed();
  }

  private async load(): Promise<void> {
    this.loading = true;
    try {
      await this.list(false);
      await this.list(true);
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.loading = false;
    }
  }

  private async list(look: boolean): Promise<void> {
    const rows = await gatekeeperWaiting(this.params?.accountId, look);
    this.waiting = bySender(rows, this.params?.accountId ?? '');
  }

  /** Runs one change at a time, then lists who waits still. */
  private async run(work: () => Promise<void>): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = '';
    try {
      await work();
      await this.list(false);
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.busy = false;
    }
  }

  private answer(one: Waiting, letIn: boolean): void {
    this.run(async () => {
      this.answered = undefined;
      await answerSender(one.accountId, one.address, letIn);
      this.letIn = letIn;
      this.answered = one;
    });
  }

  private undo(one: Waiting): void {
    this.run(async () => {
      this.answered = undefined;
      await undoSenderAnswer(one.accountId, one.address);
    });
  }

  private openMail(one: Waiting): void {
    const params: ThreadParams = {
      accountId: one.accountId,
      mailbox: 'inbox',
      threadId: one.newest.id,
      subject: one.newest.subject,
      unread: one.newest.unread,
      read: () => {
      },
      leave: (change: () => Promise<Object | void>) => {
        this.run(async () => {
          await change();
        });
      },
      starred: one.newest.starred,
      markUnread: () => {
        this.run(async () => {
          await apply(one.accountId, one.newest.id, 'markUnread');
        });
      }
    };
    this.pages.pushPathByName('thread', params);
  }

  @Builder
  private row(one: Waiting) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        AvatarView({ name: one.newest.sender, address: one.address, authenticity: one.newest.authenticity })
        Column({ space: 2 }) {
          Row({ space: 8 }) {
            Text(one.newest.sender.length > 0 ? one.newest.sender : one.address)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            Text(shortDate(one.newest.timestampMs)).fontSize(12).fontColor($r('app.color.text_secondary'))
          }
          Text(one.address)
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(one.newest.subject.length > 0 ? one.newest.subject : $r('app.string.no_subject'))
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (one.count > 1) {
            Text($r('app.string.gatekeeper_more', one.count)).fontSize(12).fontColor($r('app.color.text_secondary'))
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .onClick(() => {
        this.openMail(one);
      })
      Row({ space: 8 }) {
        Button($r('app.string.let_in'), { controlSize: ControlSize.SMALL }).onClick(() => {
          this.answer(one, true);
        })
        Button($r('app.string.block'), { buttonStyle: ButtonStyleMode.NORMAL, controlSize: ControlSize.SMALL })
          .fontColor($r('app.color.bad'))
          .onClick(() => {
            this.answer(one, false);
          })
      }
      .enabled(!this.busy)
      .margin({ left: 52 })
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
  }

  build() {
    NavDestination() {
      Column() {
        if (this.notice !== '') {
          Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding(16)
        }
        if (this.answered !== undefined) {
          Row({ space: 8 }) {
            Text(this.letIn ? $r('app.string.sender_let_in', this.answered.address) :
              $r('app.string.sender_blocked', this.answered.address))
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Button($r('app.string.undo'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
              .enabled(!this.busy)
              .onClick(() => {
                if (this.answered !== undefined) {
                  this.undo(this.answered);
                }
              })
          }
          .padding({ left: 16, right: 8, top: 8, bottom: 8 })
          .margin({ left: 16, right: 16, bottom: 6 })
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))
        }
        List() {
          ListItem() {
            Text($r('app.string.gatekeeper_detail'))
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .padding({ left: 16, right: 16, bottom: 8 })
          }
          ForEach(this.waiting, (one: Waiting) => {
            ListItem() {
              this.row(one)
            }
          }, (one: Waiting) => one.key)
          if (this.waiting.length === 0) {
            ListItem() {
              if (this.loading) {
                LoadingProgress().width(36).color($r('app.color.accent')).margin(32)
              } else {
                Text($r('app.string.nobody_waits'))
                  .fontSize(15)
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding(48)
              }
            }
            .width('100%')
          }
        }
        .divider({ strokeWidth: 1, color: $r('app.color.line'), startMargin: 68 })
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
    }
    .title($r('app.string.gatekeeper'))
    .backgroundColor($r('app.color.background'))
  }
}
