import { send } from 'libhitechcloud_mail_harmony.so';
import { MailError } from '../mail/MailError';
import { Draft } from '../mail/Reply';

@Component
export struct ComposePage {
  draft: Draft | undefined = undefined;
  @Consume('pages') pages: NavPathStack;
  @State private to: string = '';
  @State private cc: string = '';
  @State private bcc: string = '';
  @State private subject: string = '';
  @State private body: string = '';
  @State private more: boolean = false;
  @State private busy: boolean = false;
  @State private notice: ResourceStr = '';

  aboutToAppear(): void {
    const message = this.draft?.message;
    if (message !== undefined) {
      this.to = message.to;
      this.cc = message.cc;
      this.bcc = message.bcc;
      this.subject = message.subject;
      this.body = message.body;
    }
  }

  private written(): boolean {
    const message = this.draft?.message;
    return this.to !== message?.to || this.cc !== message?.cc || this.bcc !== message?.bcc ||
      this.subject !== message?.subject || this.body !== message?.body;
  }

  private async send(): Promise<void> {
    if (this.busy || this.draft === undefined) {
      return;
    }
    this.busy = true;
    this.notice = '';
    const prompt = this.getUIContext().getPromptAction();
    try {
      const outcome = await send(this.draft.accountId, {
        to: this.to,
        cc: this.cc,
        bcc: this.bcc,
        subject: this.subject,
        body: this.body,
        replyThreadId: this.draft.message.replyThreadId,
        replyMessageId: this.draft.message.replyMessageId
      });
      this.pages.pop();
      switch (outcome) {
        case 'sent':
          prompt.showToast({ message: $r('app.string.message_sent') });
          break;
        case 'waiting':
          prompt.showToast({ message: $r('app.string.message_waiting'), duration: 5000 });
          break;
        default:
          prompt.showToast({ message: $r('app.string.message_unsure'), duration: 8000 });
      }
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.busy = false;
    }
  }

  /** Whether leaving waits for an answer: what is written is not kept anywhere yet. */
  private asksFirst(): boolean {
    if (this.busy) {
      return true;
    }
    if (!this.written()) {
      return false;
    }
    this.getUIContext().showAlertDialog({
      message: $r('app.string.discard_message'),
      primaryButton: {
        value: $r('app.string.keep_writing'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.discard'),
        fontColor: $r('app.color.bad'),
        action: () => {
          this.pages.pop();
        }
      }
    });
    return true;
  }

  @Builder
  private tools() {
    Button({ type: ButtonType.Circle }) {
      if (this.busy) {
        LoadingProgress().width(22).height(22).color(Color.White)
      } else {
        Image($r('app.media.send')).width(20).height(20).fillColor(Color.White)
      }
    }
    .width(40)
    .height(40)
    .margin({ right: 16 })
    .backgroundColor($r('app.color.accent'))
    .enabled(!this.busy && this.to.trim().length > 0)
    .accessibilityText($r('app.string.send'))
    .onClick(() => {
      this.send();
    })
  }

  build() {
    NavDestination() {
      Column() {
        TextInput({ text: $$this.to, placeholder: $r('app.string.to') })
          .type(InputType.Email)
          .backgroundColor(Color.Transparent)
          .onEditChange((editing: boolean) => {
            if (editing) {
              this.more = true;
            }
          })
        Divider().color($r('app.color.line'))
        if (this.more) {
          TextInput({ text: $$this.cc, placeholder: $r('app.string.cc') })
            .type(InputType.Email)
            .backgroundColor(Color.Transparent)
          Divider().color($r('app.color.line'))
          TextInput({ text: $$this.bcc, placeholder: $r('app.string.bcc') })
            .type(InputType.Email)
            .backgroundColor(Color.Transparent)
          Divider().color($r('app.color.line'))
        }
        TextInput({ text: $$this.subject, placeholder: $r('app.string.subject') }).backgroundColor(Color.Transparent)
        Divider().color($r('app.color.line'))
        if (this.notice !== '') {
          Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding(12)
        }
        TextArea({ text: $$this.body, placeholder: $r('app.string.write_here') })
          .backgroundColor(Color.Transparent)
          .borderRadius(0)
          .layoutWeight(1)
      }
      .enabled(!this.busy)
      .padding({ left: 4, right: 4 })
    }
    .title(this.draft?.message.replyThreadId !== undefined ? $r('app.string.reply') : $r('app.string.new_message'))
    .menus(this.tools)
    .onBackPressed(() => this.asksFirst())
    .backgroundColor($r('app.color.background'))
  }
}
