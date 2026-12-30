import { AvatarView } from './AvatarView';
import { ListLine } from '../mail/Senders';
import { RowState } from './ThreadRowView';

/** The line of all the conversations with one sender: how many, and the newest two subjects. */
@Component
export struct SenderGroupView {
  line: ListLine | undefined = undefined;
  /** The picture was tapped: all of them are chosen, or no more. */
  pick: () => void = () => {
  };

  /** Whom they are with: named by the newest they wrote, else by their address. */
  private name(line: ListLine): string {
    const wrote = line.group.find((row: RowState) => row.address.toLowerCase() === line.row.correspondent);
    return wrote?.sender ?? line.row.correspondent;
  }

  private authenticity(line: ListLine): string {
    return line.row.address.toLowerCase() === line.row.correspondent ? line.row.authenticity : 'unknown';
  }

  @Builder
  private subject(row: RowState, first: boolean) {
    Text(row.subject.length > 0 ? row.subject : $r('app.string.no_subject'))
      .fontSize(first ? 14 : 13)
      .fontWeight(row.unread ? FontWeight.Bold : FontWeight.Regular)
      .fontColor(first || row.unread ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .width('100%')
  }

  @Builder
  private content(line: ListLine) {
    Row({ space: 12 }) {
      Stack() {
        if (line.chosen) {
          Circle().width(40).height(40).fill($r('app.color.accent'))
          Image($r('app.media.archive')).width(22).height(22).fillColor(Color.White)
        } else {
          AvatarView({ name: this.name(line), address: line.row.correspondent, authenticity: this.authenticity(line) })
        }
      }
      .width(40)
      .height(40)
      .accessibilityText(line.chosen ? $r('app.string.selected') : $r('app.string.unread'))
      .accessibilityLevel(line.chosen || line.unread ? 'yes' : 'no')
      .onClick(() => {
        this.pick();
      })
      Column({ space: 2 }) {
        Row({ space: 6 }) {
          Text(this.name(line))
            .fontSize(16)
            .fontWeight(line.unread ? FontWeight.Bold : FontWeight.Regular)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .flexShrink(1)
          Text(`${line.group.length}`)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .accessibilityText($r('app.string.group_count', line.group.length))
          Image($r('app.media.expand'))
            .width(18)
            .height(18)
            .fillColor($r('app.color.text_secondary'))
            .rotate({ angle: line.open ? 180 : 0 })
            .accessibilityText(line.open ? $r('app.string.group_close') : $r('app.string.group_open'))
          Blank()
          Text(line.row.date)
            .fontSize(12)
            .fontWeight(line.unread ? FontWeight.Bold : FontWeight.Regular)
            .fontColor(line.unread ? $r('app.color.accent') : $r('app.color.text_secondary'))
        }
        .width('100%')
        this.subject(line.group[0], true)
        this.subject(line.group[1], false)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .backgroundColor(line.chosen ? $r('app.color.surface') : Color.Transparent)
    .accessibilityGroup(true)
  }

  build() {
    Column() {
      if (this.line !== undefined) {
        this.content(this.line)
      }
    }
    .width('100%')
  }
}
