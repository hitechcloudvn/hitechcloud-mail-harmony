import { parseTime, timeExamples } from 'libhitechcloud_mail_harmony.so';
import { longDate } from '../mail/Dates';
import { isEnglish } from '../mail/Language';

/** A time to snooze or send at, under its words when it has some. */
export interface TimeChoice {
  words?: ResourceStr;
  atMs: number;
  /** A reminder: only if nobody replied by then. */
  onlyIfNoReply: boolean;
}

/** Times to choose from, and any other typed or through the system's picker. */
@Component
export struct TimeSheet {
  heading: ResourceStr = '';
  choices: TimeChoice[] = [];
  chose: (choice: TimeChoice) => void = () => {
  };
  /** What the typed words say. */
  @State private guess: number | undefined = undefined;

  private pick(): void {
    const now = new Date();
    this.getUIContext().showDatePickerDialog({
      start: now,
      end: new Date(now.getFullYear() + 5, 11, 31),
      selected: new Date(now.getTime() + 24 * 60 * 60 * 1000),
      showTime: true,
      useMilitaryTime: true,
      onDateAccept: (date: Date) => {
        if (date.getTime() <= Date.now()) {
          this.getUIContext().getPromptAction().showToast({ message: $r('app.string.time_passed') });
          return;
        }
        this.chose({ atMs: date.getTime(), onlyIfNoReply: false });
      }
    });
  }

  @Builder
  private row(words: ResourceStr, detail: string, chose: () => void) {
    Row({ space: 12 }) {
      Text(words).fontSize(16).fontColor($r('app.color.text_primary')).layoutWeight(1)
      Text(detail).fontSize(13).fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 13, bottom: 13 })
    .onClick(chose)
  }

  build() {
    Scroll() {
      Column() {
        Text(this.heading)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .padding({ left: 20, top: 20, bottom: 8 })
        TextInput({ placeholder: timeExamples(isEnglish()) })
          .margin({ left: 16, right: 16, bottom: 4 })
          .onChange((text: string) => {
            // Vietnamese and most languages say the day first; English as the engine's other apps do.
            this.guess = parseTime(text, isEnglish()) ?? undefined;
          })
        if (this.guess !== undefined) {
          this.row(longDate(this.guess), '', () => {
            if (this.guess !== undefined) {
              this.chose({ atMs: this.guess, onlyIfNoReply: false });
            }
          })
        }
        ForEach(this.choices, (choice: TimeChoice) => {
          this.row(choice.words ?? longDate(choice.atMs), choice.words === undefined ? '' : longDate(choice.atMs), () => {
            this.chose(choice);
          })
        }, (choice: TimeChoice) => `${choice.atMs} ${choice.onlyIfNoReply}`)
        this.row($r('app.string.another_time'), '', () => {
          this.pick();
        })
      }
      .padding({ bottom: 32 })
    }
    .align(Alignment.Top)
    .width('100%')
  }
}
