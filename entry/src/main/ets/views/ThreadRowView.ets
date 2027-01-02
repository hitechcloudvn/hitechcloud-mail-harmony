import { ThreadRow } from 'libhitechcloud_mail_harmony.so';
import { longDate, shortDate } from '../mail/Dates';
import { AvatarView } from './AvatarView';

@Component
export struct ThreadRowView {
  @ObjectLink row: RowState;
  /** The account it is in, where several are listed together. */
  @Prop account: string = '';
  /** The picture was tapped: it is chosen, or no more. */
  pick: () => void = () => {
  };
  star: () => void = () => {
  };

  build() {
    Row({ space: 12 }) {
      Stack() {
        if (this.row.chosen) {
          Circle().width(40).height(40).fill($r('app.color.accent'))
          Image($r('app.media.archive')).width(22).height(22).fillColor(Color.White)
        } else {
          AvatarView({ name: this.row.sender, address: this.row.address, authenticity: this.row.authenticity })
        }
      }
      .width(40)
      .height(40)
      // The whole row is read as one: what its look says goes in words.
      .accessibilityText(this.row.chosen ? $r('app.string.selected') : $r('app.string.unread'))
      .accessibilityLevel(this.row.chosen || this.row.unread ? 'yes' : 'no')
      .onClick(() => {
        this.pick();
      })
      Column({ space: 2 }) {
        Row({ space: 6 }) {
          Text(this.row.sender)
            .fontSize(16)
            .fontWeight(this.row.unread ? FontWeight.Bold : FontWeight.Regular)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (this.row.count > 1) {
            Text(`${this.row.count}`).fontSize(12).fontColor($r('app.color.text_secondary'))
          }
          Text(this.row.date)
            .fontSize(12)
            .fontWeight(this.row.unread ? FontWeight.Bold : FontWeight.Regular)
            .fontColor(this.row.unread ? $r('app.color.accent') : $r('app.color.text_secondary'))
        }
        Row({ space: 6 }) {
          if (this.row.urgent) {
            Image($r('app.media.priority')).width(14).height(14).fillColor($r('app.color.bad'))
              .accessibilityText($r('app.string.high_importance'))
              .accessibilityLevel('yes')
          }
          Text(this.row.subject.length > 0 ? this.row.subject : $r('app.string.no_subject'))
            .fontSize(14)
            .fontWeight(this.row.unread ? FontWeight.Bold : FontWeight.Regular)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (this.row.hasAttachments) {
            Image($r('app.media.attachment')).width(14).height(14).fillColor($r('app.color.text_secondary'))
          }
        }
        Row({ space: 6 }) {
          Text() {
            if (this.account.length > 0) {
              Span(`${this.account}  `).fontColor($r('app.color.accent'))
            }
            if (this.row.untilMs > 0) {
              Span($r('app.string.until_time', longDate(this.row.untilMs))).fontColor($r('app.color.warning'))
              Span('  ')
            }
            Span(this.row.snippet)
          }
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          Image(this.row.starred ? $r('app.media.star') : $r('app.media.star_outline'))
            .width(36)
            .height(30)
            .padding({ left: 8, right: 8, top: 5, bottom: 5 })
            .margin({ right: -8 })
            .fillColor(this.row.starred ? $r('app.color.star') : $r('app.color.text_secondary'))
            .accessibilityText($r('app.string.starred'))
            .accessibilityLevel(this.row.starred ? 'yes' : 'no')
            .onClick(() => {
              this.star();
            })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .backgroundColor(this.row.chosen ? $r('app.color.surface') : Color.Transparent)
    .accessibilityGroup(true)
  }
}

/** A row as shown: what the app may change at once (read, starred) redraws it alone. */
@Observed
export class RowState {
  readonly id: string;
  readonly accountId: string;
  readonly timestampMs: number;
  readonly sender: string;
  readonly address: string;
  readonly authenticity: string;
  readonly subject: string;
  readonly snippet: string;
  readonly date: string;
  readonly count: number;
  readonly hasAttachments: boolean;
  /** The one address it is with, where the list groups mail by sender. */
  readonly correspondent: string;
  /** Marked as of high importance by its sender. */
  readonly urgent: boolean;
  /** When it comes back from being snoozed; 0 where that is not known. */
  readonly untilMs: number;
  unread: boolean;
  starred: boolean;
  /** Among those chosen, while several are being chosen. */
  chosen: boolean = false;

  constructor(row: ThreadRow, accountId: string) {
    this.id = row.id;
    this.accountId = row.accountId ?? accountId;
    this.timestampMs = row.timestampMs;
    this.sender = row.sender;
    this.address = row.senderAddress ?? '';
    this.authenticity = row.authenticity;
    this.subject = row.subject;
    this.snippet = row.snippet;
    this.date = shortDate(row.timestampMs);
    this.count = row.messageCount;
    this.hasAttachments = row.hasAttachments;
    this.correspondent = row.correspondent ?? '';
    this.urgent = row.urgent;
    this.untilMs = row.untilMs ?? 0;
    this.unread = row.unread;
    this.starred = row.starred;
  }

  /** Whether it is the thread of `other`, maybe read again since. */
  is(other: RowState): boolean {
    return this.id === other.id && this.accountId === other.accountId;
  }

  /** What makes a row another one to the list. */
  get key(): string {
    return `${this.accountId} ${this.id} ${this.count} ${this.date} ${this.unread} ${this.starred} ${this.hasAttachments} ${this.urgent} ${this.untilMs}`;
  }
}
