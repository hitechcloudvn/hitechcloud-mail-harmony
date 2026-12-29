import { apply, Attachment, cachedThread, downloadAttachment, MailThread, Message, Person, readThread } from
  'libhitechcloud_mail_harmony.so';
import { fileIo, picker } from '@kit.CoreFileKit';
import { Avatar, Avatars } from '../mail/Avatars';
import { whole } from '../mail/Bytes';
import { longDate, shortDate } from '../mail/Dates';
import { MailError } from '../mail/MailError';
import { fileSize } from '../mail/Names';
import { Draft, replyTo } from '../mail/Reply';
import { AvatarView } from '../views/AvatarView';
import { HtmlView } from '../views/HtmlView';
import { SecurityView } from '../views/SecurityView';

export interface ThreadParams {
  accountId: string;
  threadId: string;
  subject: string;
  unread: boolean;
  /** It was opened and marked read. */
  read: () => void;
  /** Done or Trash, for the list to do and take the row away. */
  act: (action: string) => void;
}

@Component
export struct ThreadPage {
  params: ThreadParams | undefined = undefined;
  @Consume('pages') pages: NavPathStack;
  @State private messages: Message[] = [];
  @State private loading: boolean = true;
  @State private notice: ResourceStr = '';
  private thread: MailThread | undefined = undefined;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    const params = this.params;
    if (params === undefined) {
      return;
    }
    this.loading = true;
    this.notice = '';
    try {
      const kept = await cachedThread(params.accountId, params.threadId);
      if (kept) {
        this.show(kept);
      }
    } catch (_) {
      // Read from the server instead.
    }
    try {
      this.show(await readThread(params.accountId, params.threadId));
    } catch (error) {
      const failure = MailError.from((error as Error).message);
      // Kept on the device: it reads the same offline.
      if (this.messages.length === 0 || failure.kind !== 'offline') {
        this.notice = failure.text;
      }
    } finally {
      this.loading = false;
    }
    if (this.messages.length > 0 && (params.unread || this.messages.some((message: Message) => message.unread))) {
      this.markRead(params);
    }
  }

  private async markRead(params: ThreadParams): Promise<void> {
    try {
      await apply(params.accountId, params.threadId, 'markRead');
      params.read();
    } catch (_) {
      // It stays unread in the list, and is marked the next time it is opened.
    }
  }

  private show(thread: MailThread): void {
    this.thread = thread;
    this.messages = thread.messages;
  }

  private act(action: string): void {
    this.params?.act(action);
    this.pages.pop();
  }

  private reply(message: Message): void {
    if (this.params !== undefined && this.thread !== undefined) {
      const draft: Draft = replyTo(this.params.accountId, this.thread, this.params.subject, message);
      this.pages.pushPathByName('compose', draft);
    }
  }

  @Builder
  private tools() {
    Row({ space: 8 }) {
      Button({ type: ButtonType.Circle }) {
        Image($r('app.media.archive')).width(22).height(22).fillColor($r('app.color.text_primary'))
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .accessibilityText($r('app.string.done'))
      .onClick(() => {
        this.act('done');
      })
      Button({ type: ButtonType.Circle }) {
        Image($r('app.media.trash_can')).width(22).height(22).fillColor($r('app.color.text_primary'))
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .accessibilityText($r('app.string.move_to_trash'))
      .onClick(() => {
        this.act('trash');
      })
    }
    .margin({ right: 12 })
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: 12 }) {
          Text(this.params?.subject ? this.params.subject : $r('app.string.no_subject'))
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .copyOption(CopyOptions.LocalDevice)
            .width('100%')
          if (this.notice !== '') {
            Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%')
          }
          if (this.loading && this.messages.length === 0) {
            LoadingProgress().width(36).color($r('app.color.accent')).margin(32)
          }
          ForEach(this.messages, (message: Message, at: number) => {
            MessageView({
              accountId: this.params?.accountId,
              message: message,
              open: at === this.messages.length - 1 || message.unread,
              reply: () => {
                this.reply(message);
              }
            })
          }, (message: Message, at: number) => `${message.key} ${message.messageId} ${at}`)
        }
        .padding({ left: 16, right: 16, top: 8, bottom: 40 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title('')
    .menus(this.tools)
    .backgroundColor($r('app.color.background'))
  }
}

@Component
struct MessageView {
  accountId: string = '';
  @Prop message: Message;
  @State open: boolean = false;
  reply: () => void = () => {
  };
  @State private avatar: Avatar | undefined = undefined;
  @State private saving: string = '';

  aboutToAppear(): void {
    Avatars.of(this.message.from.address, this.message.authenticity).then((avatar) => {
      this.avatar = avatar;
    });
  }

  private people(): string {
    return this.message.to.concat(this.message.cc)
      .map((one: Person) => one.name.length > 0 ? one.name : one.address).join(', ');
  }

  /** Saves a file where the reader picks. */
  private async save(file: Attachment): Promise<void> {
    if (this.saving.length > 0) {
      return;
    }
    this.saving = file.attachmentId;
    const prompt = this.getUIContext().getPromptAction();
    try {
      const bytes = whole(await downloadAttachment(this.accountId, file.messageId, file.attachmentId));
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = [file.name];
      const places = await new picker.DocumentViewPicker(this.getUIContext().getHostContext()!).save(options);
      if (places.length === 0) {
        return;
      }
      const target = await fileIo.open(places[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        let written = 0;
        while (written < bytes.byteLength) {
          written += await fileIo.write(target.fd, bytes.slice(written));
        }
      } finally {
        await fileIo.close(target);
      }
      prompt.showToast({ message: $r('app.string.saved') });
    } catch (error) {
      prompt.showToast({ message: MailError.from((error as Error).message).text });
    } finally {
      this.saving = '';
    }
  }

  @Builder
  private header() {
    Row({ space: 12 }) {
      AvatarView({
        name: this.message.from.name,
        address: this.message.from.address,
        authenticity: this.message.authenticity
      })
      Column({ space: 2 }) {
        Row({ space: 6 }) {
          Text(this.message.from.name.length > 0 ? this.message.from.name : this.message.from.address)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .flexShrink(1)
          if (this.avatar?.mark !== undefined) {
            Image($r('app.media.verified')).width(16).height(16)
              .accessibilityText($r('app.string.verified_brand', this.avatar.mark.organisation))
          }
        }
        if (this.open) {
          Text(this.message.from.address).fontSize(12).fontColor($r('app.color.text_secondary'))
            .copyOption(CopyOptions.LocalDevice)
          Text($r('app.string.to_people', this.people())).fontSize(12).fontColor($r('app.color.text_secondary'))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        } else {
          Text(this.message.snippet).fontSize(13).fontColor($r('app.color.text_secondary'))
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(this.open ? longDate(this.message.timestampMs) : shortDate(this.message.timestampMs))
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .constraintSize({ maxWidth: '32%' })
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .onClick(() => {
      this.open = !this.open;
    })
  }

  build() {
    Column({ space: 12 }) {
      this.header()
      if (this.open) {
        if (this.avatar?.mark !== undefined) {
          Text($r('app.string.verified_brand_detail', this.avatar.mark.organisation, this.avatar.mark.domain,
            this.avatar.mark.issuer))
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }
        if (this.message.authenticity === 'fail') {
          Text($r('app.string.not_authentic')).fontSize(13).fontColor($r('app.color.bad'))
        }
        if (this.message.security !== undefined) {
          SecurityView({ security: this.message.security })
        }
        if (this.message.html !== undefined && this.message.html.length > 0) {
          HtmlView({ html: this.message.html })
        } else {
          Text(this.message.text)
            .fontSize(16)
            .lineHeight(24)
            .fontColor($r('app.color.text_primary'))
            .copyOption(CopyOptions.LocalDevice)
            .enableDataDetector(true)
            .width('100%')
        }
        ForEach(this.message.attachments, (file: Attachment) => {
          Row({ space: 8 }) {
            Image($r('app.media.attachment')).width(18).height(18).fillColor($r('app.color.text_secondary'))
            Text(file.name)
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            if (this.saving === file.attachmentId) {
              LoadingProgress().width(20).height(20).color($r('app.color.accent'))
            } else {
              Text(fileSize(file.size)).fontSize(12).fontColor($r('app.color.text_secondary'))
            }
          }
          .width('100%')
          .padding(12)
          .borderRadius(10)
          .backgroundColor($r('app.color.surface'))
          .onClick(() => {
            this.save(file);
          })
        }, (file: Attachment) => file.attachmentId)
        Button($r('app.string.reply'), { buttonStyle: ButtonStyleMode.NORMAL, controlSize: ControlSize.NORMAL })
          .onClick(() => {
            this.reply();
          })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .border({ width: { bottom: 1 }, color: $r('app.color.line') })
  }
}
