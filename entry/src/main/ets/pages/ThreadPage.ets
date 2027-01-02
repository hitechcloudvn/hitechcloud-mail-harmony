import {
  apply,
  Attachment,
  blockSender,
  cachedThread,
  downloadAttachment,
  leaveList,
  MailboxEntry,
  mailboxes,
  MailThread,
  Message,
  moveTo,
  note,
  Person,
  readThread,
  setNote,
  snooze,
  unsnooze
} from 'libhitechcloud_mail_harmony.so';
import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { Avatar, Avatars } from '../mail/Avatars';
import { longDate, shortDate } from '../mail/Dates';
import { MailError } from '../mail/MailError';
import { Undo, undoOne } from '../mail/Undo';
import { Compose } from '../mail/Compose';
import { saveFile } from '../mail/Files';
import { opensOutside } from '../mail/Html';
import { fileSize } from '../mail/Names';
import { snoozeChoices } from '../mail/Snoozes';
import { AvatarView } from '../views/AvatarView';
import { GlyphButton, MenuButton } from '../views/GlyphButton';
import { FilterParams } from './FiltersPage';
import { HtmlView } from '../views/HtmlView';
import { SecurityView } from '../views/SecurityView';
import { TimeChoice, TimeSheet } from '../views/TimeSheet';

export interface ThreadParams {
  accountId: string;
  /** The mailbox it was opened from. */
  mailbox: string;
  threadId: string;
  subject: string;
  unread: boolean;
  /** It was opened and marked read. */
  read: () => void;
  /** Makes a change that takes it out of the list, for the list to put back if refused. */
  leave: (change: () => Promise<Object | void>, undo?: Undo) => void;
  markUnread: () => void;
  /** None where it is not known. */
  starred?: boolean;
  starChanged?: (starred: boolean) => void;
}

/** Whether Reply all writes to anyone Reply does not. */
function reachesOthers(message: Message): boolean {
  return message.to.length + message.cc.length > 1;
}

@Component
export struct ThreadPage {
  params: ThreadParams | undefined = undefined;
  @Consume('pages') pages: NavPathStack;
  @State private messages: Message[] = [];
  @State private loading: boolean = true;
  @State private notice: ResourceStr = '';
  @State private snoozing: boolean = false;
  @State private moving: boolean = false;
  @State private folders: MailboxEntry[] = [];
  /** A sign-in code to copy. */
  @State private code: string = '';
  @State private note: string = '';
  @State private writingNote: boolean = false;
  @State private newNote: string = '';
  @State private starred: boolean | undefined = undefined;

  aboutToAppear(): void {
    this.starred = this.params?.starred;
    this.load();
    this.readNote();
  }

  private async load(): Promise<void> {
    const params = this.params;
    if (params === undefined) {
      return;
    }
    this.loading = true;
    this.notice = '';
    try {
      const kept = await cachedThread(params.accountId, params.threadId, params.subject);
      if (kept) {
        this.show(kept);
      }
    } catch (_) {
      // Read from the server instead.
    }
    try {
      this.show(await readThread(params.accountId, params.threadId, params.subject));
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
    this.messages = thread.messages;
    this.code = this.params?.mailbox === 'spam' || this.params?.mailbox === 'drafts' ? '' : thread.code ?? '';
  }

  private async readNote(): Promise<void> {
    try {
      this.note = await note(this.params?.accountId ?? '', this.params?.threadId ?? '');
    } catch (_) {
      // Writing one says what is wrong.
    }
  }

  private async keepNote(text: string): Promise<void> {
    const params = this.params;
    if (params === undefined) {
      return;
    }
    try {
      this.note = await setNote(params.accountId, params.threadId, text, params.subject);
      this.writingNote = false;
    } catch (error) {
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private async openNote(): Promise<void> {
    // Read again: one that could not be read must not be written over unseen.
    try {
      this.note = await note(this.params?.accountId ?? '', this.params?.threadId ?? '');
      this.newNote = this.note;
      this.writingNote = true;
    } catch (error) {
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private async copyCode(): Promise<void> {
    try {
      const copied = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.code);
      await pasteboard.getSystemPasteboard().setData(copied);
      this.toast($r('app.string.code_copied'));
    } catch (error) {
      this.toast((error as Error).message);
    }
  }

  private leave(change: (params: ThreadParams) => Promise<Object | void>, undo?: Undo): void {
    const params = this.params;
    if (params !== undefined) {
      params.leave(() => change(params), undo);
      this.pages.pop();
    }
  }

  private act(action: string): void {
    this.leave((params: ThreadParams) => apply(params.accountId, params.threadId, action),
      undoOne(this.params?.accountId ?? '', this.params?.threadId ?? '', action));
  }

  private async star(): Promise<void> {
    const params = this.params;
    if (params === undefined) {
      return;
    }
    const starred = !this.starred;
    this.starred = starred;
    try {
      await apply(params.accountId, params.threadId, starred ? 'star' : 'unstar');
      params.starChanged?.(starred);
    } catch (error) {
      this.starred = !starred;
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private answer(message: Message, kind: string): void {
    if (this.params !== undefined) {
      const answer: Compose = {
        accountId: this.params.accountId,
        kind: kind,
        threadId: this.params.threadId,
        messageKey: message.key,
        dateText: longDate(message.timestampMs)
      };
      this.pages.pushPathByName('compose', answer);
    }
  }

  private toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async chooseFolder(): Promise<void> {
    try {
      const all = await mailboxes(this.params?.accountId ?? '');
      this.folders = all.filter((one: MailboxEntry) => one.mailbox.startsWith('label:') &&
        one.mailbox !== this.params?.mailbox);
      if (this.folders.length === 0) {
        this.toast($r('app.string.no_folders'));
      } else {
        this.moving = true;
      }
    } catch (error) {
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  /** Whoever wrote last, of the messages here. */
  private sender(): string {
    return this.messages.length > 0 ? this.messages[this.messages.length - 1].from.address : '';
  }

  private askToBlock(): void {
    const address = this.sender();
    this.getUIContext().showAlertDialog({
      title: address,
      message: $r('app.string.block_detail'),
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.block'),
        fontColor: $r('app.color.bad'),
        action: () => {
          this.leave((params: ThreadParams) => blockSender(params.accountId, address));
        }
      }
    });
  }

  /** The list's own link, when the last message has one that opens outside. */
  private unsubscribeLink(): string | undefined {
    const link = this.messages.length > 0 ? this.messages[this.messages.length - 1].unsubscribe : undefined;
    return link !== undefined && opensOutside(link) ? link : undefined;
  }

  /** Asks the list itself where it takes that, else opens its page. */
  private unsubscribe(link: string): void {
    if (!this.latest().oneClick) {
      this.openUnsubscribe(link);
      return;
    }
    this.getUIContext().showAlertDialog({
      title: $r('app.string.unsubscribe'),
      message: $r('app.string.unsubscribe_detail', this.sender()),
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.unsubscribe'),
        action: () => {
          this.askList(link);
        }
      }
    });
  }

  private async askList(link: string): Promise<void> {
    try {
      if (await leaveList(link)) {
        this.toast($r('app.string.list_left'));
      } else {
        // It did not take the request: its page may.
        this.openUnsubscribe(link);
      }
    } catch (error) {
      this.toast(MailError.from((error as Error).message).text);
    }
  }

  private openUnsubscribe(link: string): void {
    (this.getUIContext().getHostContext() as common.UIAbilityContext).openLink(link).catch(() => {
      this.toast($r('app.string.link_failed'));
    });
  }

  @Builder
  private snoozeSheet() {
    TimeSheet({
      heading: $r('app.string.snooze_until'),
      choices: snoozeChoices(),
      chose: (choice: TimeChoice) => {
        this.snoozing = false;
        this.leave((params: ThreadParams) =>
        snooze(params.accountId, params.threadId, choice.atMs, choice.onlyIfNoReply), {
          words: $r('app.string.did_snooze', longDate(choice.atMs)),
          change: () => unsnooze(this.params?.accountId ?? '', this.params?.threadId ?? '')
        });
      }
    })
  }

  @Builder
  private folderSheet() {
    Scroll() {
      Column() {
        Text($r('app.string.move_to'))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .padding({ left: 20, top: 20, bottom: 8 })
        ForEach(this.folders, (one: MailboxEntry) => {
          Text(one.name ?? one.mailbox)
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
            .padding({ left: 20, right: 20, top: 13, bottom: 13 })
            .onClick(() => {
              this.moving = false;
              this.leave((params: ThreadParams) =>
              moveTo(params.accountId, params.threadId, one.mailbox, params.mailbox));
            })
        }, (one: MailboxEntry) => one.mailbox)
      }
      .padding({ bottom: 32 })
    }
    .align(Alignment.Top)
    .width('100%')
    .height('100%')
  }

  @Builder
  private noteSheet() {
    Column({ space: 12 }) {
      Text($r('app.string.note'))
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
      Text($r('app.string.note_detail')).fontSize(13).fontColor($r('app.color.text_secondary')).width('100%')
      TextArea({ text: $$this.newNote, placeholder: $r('app.string.note_hint') })
        .backgroundColor($r('app.color.surface'))
        .borderRadius(14)
        .constraintSize({ minHeight: 120, maxHeight: 320 })
      Row({ space: 8 }) {
        Button($r('app.string.save')).onClick(() => {
          this.keepNote(this.newNote);
        })
        if (this.note.length > 0) {
          Button($r('app.string.delete_note'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor($r('app.color.bad'))
            .onClick(() => {
              this.keepNote('');
            })
        }
      }
      .width('100%')
    }
    .padding({ left: 20, right: 20, top: 20, bottom: 32 })
  }

  @Builder
  private moreMenu() {
    Menu() {
      MenuItem({ content: this.note.length > 0 ? $r('app.string.edit_note') : $r('app.string.add_note') })
        .onClick(() => {
          this.openNote();
        })
      MenuItem({ content: $r('app.string.snooze') }).onClick(() => {
        this.snoozing = true;
      })
      MenuItem({ content: $r('app.string.move_to') }).onClick(() => {
        this.chooseFolder();
      })
      if (this.params?.mailbox === 'spam') {
        MenuItem({ content: $r('app.string.not_spam') }).onClick(() => {
          this.act('notSpam');
        })
      } else {
        MenuItem({ content: $r('app.string.report_spam') }).onClick(() => {
          this.act('spam');
        })
      }
      if (this.sender().length > 0) {
        MenuItem({ content: $r('app.string.filter_like_this') }).onClick(() => {
          const filter: FilterParams = { accountId: this.params?.accountId ?? '', from: this.sender() };
          this.pages.pushPathByName('filters', filter);
        })
        MenuItem({ content: $r('app.string.block_sender') }).onClick(() => {
          this.askToBlock();
        })
      }
      if (this.unsubscribeLink() !== undefined) {
        MenuItem({ content: $r('app.string.unsubscribe') }).onClick(() => {
          this.unsubscribe(this.unsubscribeLink() ?? '');
        })
      }
    }
  }

  @Builder
  private tools() {
    Row() {
      GlyphButton({
        icon: $r('app.media.archive'), words: $r('app.string.done'), act: () => {
          this.act('done');
        }
      })
      GlyphButton({
        icon: $r('app.media.trash_can'), words: $r('app.string.move_to_trash'), act: () => {
          this.act('trash');
        }
      })
      GlyphButton({
        icon: $r('app.media.mail'), words: $r('app.string.mark_unread'), act: () => {
          this.params?.markUnread();
          this.pages.pop();
        }
      })
      MenuButton({
        menu: () => {
          this.moreMenu();
        }
      })
    }
    .margin({ right: 8 })
  }

  @Builder
  private answerButton(glyph: Resource, words: Resource, act: () => void) {
    Button({ type: ButtonType.Capsule }) {
      Row({ space: 6 }) {
        Image(glyph).width(18).height(18).fillColor($r('app.color.text_primary'))
        Text(words)
          .fontSize(14)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .flexShrink(1)
      }
      .padding({ left: 8, right: 8 })
    }
    .height(44)
    .layoutWeight(1)
    .backgroundColor($r('app.color.surface'))
    .accessibilityText(words)
    .onClick(act)
  }

  private latest(): Message {
    return this.messages[this.messages.length - 1];
  }

  /** Answers the latest message; an earlier one has them in its own menu. Read as they
   * are now, not as they were when it was built: a newer one can come while this is open. */
  @Builder
  private answers() {
    Row({ space: 8 }) {
      this.answerButton($r('app.media.reply'), $r('app.string.reply'), () => {
        this.answer(this.latest(), 'reply');
      })
      if (reachesOthers(this.latest())) {
        this.answerButton($r('app.media.reply_all'), $r('app.string.reply_all'), () => {
          this.answer(this.latest(), 'replyAll');
        })
      }
      this.answerButton($r('app.media.forward'), $r('app.string.forward'), () => {
        this.answer(this.latest(), 'forward');
      })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 12 })
    .border({ width: { top: 1 }, color: $r('app.color.line') })
  }

  build() {
    NavDestination() {
      Column() {
        Scroll() {
          Column({ space: 12 }) {
            Row({ space: 8 }) {
              Text(this.params?.subject ? this.params.subject : $r('app.string.no_subject'))
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .copyOption(CopyOptions.LocalDevice)
                .layoutWeight(1)
              if (this.starred !== undefined) {
                GlyphButton({
                  icon: this.starred ? $r('app.media.star') : $r('app.media.star_outline'),
                  words: this.starred ? $r('app.string.unstar') : $r('app.string.star'),
                  tint: this.starred ? $r('app.color.star') : $r('app.color.text_secondary'),
                  act: () => {
                    this.star();
                  }
                })
              }
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
            if (this.notice !== '') {
              Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%')
            }
            if (this.note.length > 0) {
              Text(this.note)
                .fontSize(14)
                .lineHeight(20)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
                .padding(12)
                .borderRadius(10)
                .backgroundColor($r('app.color.note'))
                .onClick(() => {
                  this.openNote();
                })
            }
            if (this.code.length > 0) {
              Row({ space: 12 }) {
                Column({ space: 2 }) {
                  Text($r('app.string.sign_in_code')).fontSize(12).fontColor($r('app.color.text_secondary'))
                  Text(this.code).fontSize(22).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Button($r('app.string.copy_code'), { controlSize: ControlSize.SMALL }).onClick(() => {
                  this.copyCode();
                })
              }
              .width('100%')
              .padding(12)
              .borderRadius(10)
              .backgroundColor($r('app.color.surface'))
            }
            if (this.loading && this.messages.length === 0) {
              LoadingProgress().width(36).color($r('app.color.accent')).margin(32)
            }
            ForEach(this.messages, (message: Message, at: number) => {
              MessageView({
                accountId: this.params?.accountId,
                message: message,
                open: at === this.messages.length - 1 || message.unread,
                answer: (kind: string) => {
                  this.answer(message, kind);
                }
              })
            }, (message: Message, at: number) => `${message.key} ${at}`)
          }
          .padding({ left: 16, right: 16, top: 8, bottom: 24 })
        }
        .align(Alignment.Top)
        .width('100%')
        .layoutWeight(1)
        if (this.messages.length > 0) {
          this.answers()
        }
      }
      .width('100%')
      .height('100%')
    }
    .title('')
    .menus(this.tools)
    .bindSheet($$this.snoozing, this.snoozeSheet, {
      detents: [SheetSize.FIT_CONTENT],
      backgroundColor: $r('app.color.background')
    })
    .bindSheet($$this.writingNote, this.noteSheet, {
      detents: [SheetSize.FIT_CONTENT],
      backgroundColor: $r('app.color.background')
    })
    .bindSheet($$this.moving, this.folderSheet, {
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      backgroundColor: $r('app.color.background')
    })
    .backgroundColor($r('app.color.background'))
  }
}

@Component
struct MessageView {
  accountId: string = '';
  @Prop message: Message;
  @State open: boolean = false;
  answer: (kind: string) => void = () => {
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
      const bytes = await downloadAttachment(this.accountId, file.messageId, file.attachmentId);
      if (!await saveFile(this.getUIContext().getHostContext()!, file.name, bytes)) {
        return;
      }
      prompt.showToast({ message: $r('app.string.saved') });
    } catch (error) {
      prompt.showToast({ message: MailError.from((error as Error).message).text });
    } finally {
      this.saving = '';
    }
  }

  @Builder
  private answerMenu() {
    Menu() {
      MenuItem({ content: $r('app.string.reply') }).onClick(() => {
        this.answer('reply');
      })
      if (reachesOthers(this.message)) {
        MenuItem({ content: $r('app.string.reply_all') }).onClick(() => {
          this.answer('replyAll');
        })
      }
      MenuItem({ content: $r('app.string.forward') }).onClick(() => {
        this.answer('forward');
      })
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
      if (this.open) {
        MenuButton({
          tint: $r('app.color.text_secondary'),
          menu: () => {
            this.answerMenu();
          }
        })
          .margin({ left: -8, right: -12 })

      }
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
          HtmlView({
            html: this.message.html,
            address: this.message.from.address,
            authenticity: this.message.authenticity
          })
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
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .border({ width: { bottom: 1 }, color: $r('app.color.line') })
  }
}
