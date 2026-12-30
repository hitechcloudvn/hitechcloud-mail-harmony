import { ThreadRow } from 'libhitechcloud_mail_harmony.so';
import { shortDate } from '../mail/Dates';
import { AvatarView } from './AvatarView';

@Component
export struct ThreadRowView {
  @ObjectLink row: RowState;
  /** The account it is in, where several are listed together. */
  @Prop account: string = '';
  /** Several are being chosen: a mark stands where the picture is. */
  @Prop selecting: boolean = false;

  build() {
    Row({ space: 12 }) {
      if (this.selecting) {
        Stack() {
          Circle()
            .width(24)
            .height(24)
            .fill(this.row.chosen ? $r('app.color.accent') : Color.Transparent)
            .stroke(this.row.chosen ? $r('app.color.accent') : $r('app.color.text_secondary'))
            .strokeWidth(1.5)
          if (this.row.chosen) {
            Image($r('app.media.archive')).width(16).height(16).fillColor(Color.White)
              .accessibilityText($r('app.string.selected'))
          }
        }
        .width(40)
        .height(40)
      } else {
        AvatarView({ name: this.row.sender, address: this.row.address, authenticity: this.row.authenticity })
      }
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
          Text(this.row.date).fontSize(12).fontColor($r('app.color.text_secondary'))
        }
        Row({ space: 6 }) {
          Text(this.row.subject.length > 0 ? this.row.subject : $r('app.string.no_subject'))
            .fontSize(14)
            .fontWeight(this.row.unread ? FontWeight.Medium : FontWeight.Regular)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (this.row.hasAttachments) {
            Image($r('app.media.attachment')).width(14).height(14).fillColor($r('app.color.text_secondary'))
          }
          if (this.row.starred) {
            Image($r('app.media.star')).width(14).height(14).fillColor('#E58A2E')
          }
          if (this.row.unread) {
            Circle().width(8).height(8).fill($r('app.color.accent'))
          }
        }
        Text(this.row.snippet)
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.account.length > 0) {
          Text(this.account)
            .fontSize(11)
            .fontColor($r('app.color.accent'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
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
    this.unread = row.unread;
    this.starred = row.starred;
  }

  /** Whether it is the thread of `other`, maybe read again since. */
  is(other: RowState): boolean {
    return this.id === other.id && this.accountId === other.accountId;
  }

  /** What makes a row another one to the list. */
  get key(): string {
    return `${this.accountId} ${this.id} ${this.count} ${this.date} ${this.unread} ${this.starred} ${this.hasAttachments}`;
  }
}
