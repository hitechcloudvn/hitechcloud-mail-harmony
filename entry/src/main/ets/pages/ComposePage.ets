import {
  Account,
  Attachment,
  deleteDraft,
  mentionsAttachment,
  openDraft,
  OutgoingFile,
  OutgoingMessage,
  Person,
  preferences,
  Protection,
  queueSend,
  saveDraft,
  scheduleSend,
  signatureOf,
  sendLaterTimes,
  Start,
  startAnswer,
  startMessage,
  suggestContacts,
  Template
} from 'libhitechcloud_mail_harmony.so';
import { FromChoice, fromChoices } from '../mail/Accounts';
import { addresses, chosen, Compose, recipients, typing, Undoable } from '../mail/Compose';
import { longDate } from '../mail/Dates';
import { pickFiles } from '../mail/Files';
import { language } from '../mail/Language';
import { MailError } from '../mail/MailError';
import { fileSize } from '../mail/Names';
import { GlyphButton, MenuButton } from '../views/GlyphButton';
import { TemplatesSheet } from '../views/TemplatesSheet';
import { TimeChoice, TimeSheet } from '../views/TimeSheet';

/** All the files of a message together. */
const MOST_BYTES = 25 * 1024 * 1024;

@Component
export struct ComposePage {
  compose: Compose | undefined = undefined;
  accounts: Account[] = [];
  sent: (sent: Undoable) => void = () => {
  };
  @Consume('pages') pages: NavPathStack;
  @State private start: Start | undefined = undefined;
  /** The account it is written in, and the address it is from; empty is the account's own. */
  @State private accountId: string = '';
  @State private from: string = '';
  @State private to: string = '';
  @State private cc: string = '';
  @State private bcc: string = '';
  @State private subject: string = '';
  @State private body: string = '';
  @State private files: OutgoingFile[] = [];
  @State private kept: Attachment[] = [];
  @State private quoted: boolean = true;
  @State private sign: boolean = false;
  @State private encrypt: boolean = false;
  /** Of high importance. */
  @State private urgent: boolean = false;
  @State private more: boolean = false;
  @State private busy: boolean = false;
  @State private notice: ResourceStr = '';
  @State private people: Person[] = [];
  /** The recipients field being typed in: 'to', 'cc' or 'bcc'. */
  @State private field: string = '';
  @State private later: boolean = false;
  @State private templating: boolean = false;
  private readonly bodyField: TextAreaController = new TextAreaController();
  /** What it said when last saved, or opened. */
  private saved: string = '';

  aboutToAppear(): void {
    this.load();
  }

  aboutToDisappear(): void {
    this.compose?.closed?.();
  }

  private async load(): Promise<void> {
    const compose = this.compose;
    if (compose === undefined) {
      return;
    }
    this.notice = '';
    try {
      let start: Start;
      if (compose.written !== undefined) {
        start = compose.written;
      } else if (compose.kind === 'draft') {
        start = await openDraft(compose.accountId, compose.threadId ?? '');
      } else if (compose.kind === 'new') {
        start = await startMessage(compose.accountId);
      } else {
        start = await startAnswer(compose.accountId, compose.threadId ?? '', compose.messageKey ?? '', compose.kind,
          compose.dateText ?? '');
      }
      if (compose.link !== undefined) {
        start.to = compose.link.to;
        start.cc = compose.link.cc;
        start.bcc = [start.bcc, compose.link.bcc].filter((one: string) => one.length > 0).join(', ');
        start.subject = compose.link.subject;
        start.body = compose.link.body;
      }
      this.accountId = compose.accountId;
      this.from = start.from ?? '';
      this.to = start.to;
      this.cc = start.cc;
      this.bcc = start.bcc;
      this.subject = start.subject;
      this.body = start.body;
      this.kept = start.kept;
      this.files = compose.files ?? [];
      this.sign = start.protection?.sign ?? false;
      this.encrypt = start.protection?.encrypt ?? false;
      this.urgent = start.urgent;
      this.more = start.cc.length > 0 || start.bcc.length > 0;
      this.start = start;
      this.notice = compose.notice ?? '';
      // One taken back from sending is saved nowhere as it is now.
      this.saved = compose.kind === 'again' ? '' : this.says();
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    }
  }

  /** The addresses it can be from: every account's while it is new, else its account's. */
  private choices(): FromChoice[] {
    const free = this.start !== undefined && this.start.draftId === undefined && this.start.reply === undefined &&
      this.kept.length === 0;
    return fromChoices(this.accounts.filter((one: Account) => free || one.id === this.accountId));
  }

  private fromAddress(): string {
    return this.from.length > 0 ? this.from :
      this.accounts.find((one: Account) => one.id === this.accountId)?.email ?? '';
  }

  /** From another address: with its signature, and as its account protects mail. */
  private sendFrom(choice: FromChoice): void {
    const start = this.start;
    if (start === undefined || choice.address === this.fromAddress()) {
      return;
    }
    this.run(async () => {
      const signed = start.signature !== undefined && start.signature.length > 0;
      if (choice.accountId !== this.accountId) {
        const other = await startMessage(choice.accountId);
        start.protection = other.protection;
        this.sign = other.protection?.sign ?? false;
        this.encrypt = other.protection?.encrypt ?? false;
        this.accountId = choice.accountId;
      }
      this.from = choice.address;
      // A draft has its signature in its text: another is not added.
      if (signed || start.draftId === undefined) {
        start.signature = signatureOf(choice.accountId, choice.address) ?? undefined;
      }
      this.start = start;
    });
  }

  @Builder
  private fromMenu() {
    Menu() {
      ForEach(this.choices(), (choice: FromChoice) => {
        MenuItem({ content: choice.address }).onClick(() => {
          this.sendFrom(choice);
        })
      }, (choice: FromChoice) => `${choice.accountId} ${choice.address}`)
    }
  }

  /** All it says, to tell whether anything changed. */
  private says(): string {
    return JSON.stringify([this.accountId, this.from, this.to, this.cc, this.bcc, this.subject, this.body, this.quoted, this.sign, this.encrypt, this.urgent,
      this.files.map((file: OutgoingFile) => `${file.name} ${file.bytes.byteLength}`),
      this.kept.map((file: Attachment) => file.attachmentId)]);
  }

  private protection(): Protection | undefined {
    const scheme = this.start?.protection?.scheme;
    return scheme === undefined ? undefined : { sign: this.sign, encrypt: this.encrypt, scheme: scheme };
  }

  private message(): OutgoingMessage {
    return {
      to: recipients(this.to),
      cc: recipients(this.cc),
      bcc: recipients(this.bcc),
      subject: this.subject,
      body: this.body,
      signature: this.start?.signature,
      quoted: this.quoted ? this.start?.quoted : undefined,
      files: this.files,
      kept: this.kept,
      reply: this.start?.reply,
      protection: this.protection(),
      from: this.from.length > 0 ? this.from : undefined,
      urgent: this.urgent
    };
  }

  /** The composer as it is now, to open again. */
  private again(accountId: string, message: OutgoingMessage): Compose {
    const written: Start = {
      to: message.to,
      cc: message.cc,
      bcc: message.bcc,
      subject: message.subject,
      body: message.body,
      signature: message.signature,
      quoted: message.quoted,
      kept: message.kept,
      reply: message.reply,
      draftId: this.start?.draftId,
      protection: message.protection,
      from: message.from,
      urgent: message.urgent
    };
    return { accountId: accountId, kind: 'again', written: written, files: message.files };
  }

  /** Runs one thing at a time; its failure is said over the message. */
  private async run(work: () => Promise<void>): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = '';
    try {
      await work();
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.busy = false;
    }
  }

  /** Sends once the writer said that a file it speaks of is not missing. */
  private send(): void {
    this.withFiles(() => {
      this.sendNow();
    });
  }

  private withFiles(go: () => void): void {
    let missing = false;
    try {
      missing = this.files.length === 0 && this.kept.length === 0 && preferences().attachmentReminder &&
        mentionsAttachment(`${this.compose?.kind === 'new' ? this.subject : ''}\n${this.body}`, language());
    } catch (_) {
      // Only a reminder.
    }
    if (!missing) {
      go();
      return;
    }
    this.getUIContext().showAlertDialog({
      title: $r('app.string.no_file_title'),
      message: $r('app.string.no_file_detail'),
      primaryButton: {
        value: $r('app.string.attach'), action: () => {
          this.attach();
        }
      },
      secondaryButton: { value: $r('app.string.send_anyway'), action: go }
    });
  }

  /** Puts a template where the writer was, and its subject where there is none. */
  private insert(template: Template): void {
    this.templating = false;
    if (this.subject.trim().length === 0) {
      this.subject = template.subject;
    }
    const at = Math.min(this.body.length, Math.max(0, this.bodyField.getCaretOffset().index));
    this.body = this.body.substring(0, at) + template.text + this.body.substring(at);
  }

  private sendNow(): void {
    const compose = this.compose;
    if (compose === undefined || this.start === undefined) {
      return;
    }
    this.run(async () => {
      const message = this.message();
      const held = await queueSend(this.accountId, message, this.start?.draftId);
      this.pages.pop();
      this.sent({ id: held.id, deliverAtMs: held.deliverAtMs, again: this.again(this.accountId, message) });
    });
  }

  private sendAt(atMs: number): void {
    const compose = this.compose;
    if (compose === undefined || this.start === undefined) {
      return;
    }
    this.run(async () => {
      await scheduleSend(this.accountId, this.message(), this.start?.draftId, atMs);
      this.pages.pop();
      this.getUIContext().getPromptAction()
        .showToast({ message: $r('app.string.scheduled_for', longDate(atMs)), duration: 5000 });
    });
  }

  private save(): void {
    const compose = this.compose;
    if (compose === undefined) {
      return;
    }
    this.run(async () => {
      await saveDraft(this.accountId, this.start?.draftId, this.message());
      this.pages.pop();
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.draft_saved') });
    });
  }

  private attach(): void {
    this.run(async () => {
      let size = 0;
      this.files.forEach((file: OutgoingFile) => {
        size += file.bytes.byteLength;
      });
      this.kept.forEach((file: Attachment) => {
        size += file.size;
      });
      const picked = await pickFiles(this.getUIContext().getHostContext()!, 20, Math.max(0, MOST_BYTES - size));
      this.files = this.files.concat(picked.files);
      if (picked.tooLarge) {
        this.notice = $r('app.string.files_too_large');
      }
    });
  }

  private deleteDraft(): void {
    const compose = this.compose;
    const id = this.start?.draftId;
    if (compose === undefined || id === undefined) {
      return;
    }
    this.run(async () => {
      await deleteDraft(this.accountId, id);
      this.pages.pop();
    });
  }

  private async suggest(field: string, text: string): Promise<void> {
    this.field = field;
    const query = typing(text);
    if (query.length === 0) {
      this.people = [];
      return;
    }
    try {
      const people = await suggestContacts(this.accountId, query,
        addresses(`${this.to}, ${this.cc}, ${this.bcc}`));
      // Only for what is typed now.
      if (this.field === field && typing(this.typed(field)) === query) {
        this.people = people.slice(0, 4);
      }
    } catch (_) {
      this.people = [];
    }
  }

  private typed(field: string): string {
    return field === 'to' ? this.to : field === 'cc' ? this.cc : this.bcc;
  }

  private choose(person: Person): void {
    const text = chosen(this.typed(this.field), person.name, person.address);
    if (this.field === 'to') {
      this.to = text;
    } else if (this.field === 'cc') {
      this.cc = text;
    } else {
      this.bcc = text;
    }
    this.people = [];
  }

  /** Whether leaving waits for an answer: what is written is not kept anywhere yet. */
  private asksFirst(): boolean {
    if (this.busy) {
      return true;
    }
    if (this.start === undefined || this.says() === this.saved) {
      return false;
    }
    this.getUIContext().getPromptAction().showDialog({
      message: $r('app.string.keep_message'),
      buttons: [
        { text: $r('app.string.keep_writing'), color: $r('app.color.text_primary') },
        { text: $r('app.string.discard'), color: $r('app.color.bad') },
        { text: $r('app.string.save_draft'), color: $r('app.color.accent') }
      ]
    }).then((answer) => {
      if (answer.index === 1) {
        this.pages.pop();
      } else if (answer.index === 2) {
        this.save();
      }
    }).catch(() => {
      // Closed without an answer: it stays open.
    });
    return true;
  }

  private heading(): Resource {
    switch (this.compose?.kind) {
      case 'reply':
        return $r('app.string.reply');
      case 'replyAll':
        return $r('app.string.reply_all');
      case 'forward':
        return $r('app.string.forward');
      case 'draft':
        return $r('app.string.draft');
      default:
        return $r('app.string.new_message');
    }
  }

  private ready(): boolean {
    return !this.busy && this.start !== undefined &&
      addresses(`${this.to}, ${this.cc}, ${this.bcc}`).length > 0;
  }

  @Builder
  private laterSheet() {
    TimeSheet({
      heading: $r('app.string.send_later'),
      choices: sendLaterTimes().map((atMs: number): TimeChoice => {
        return { atMs: atMs, onlyIfNoReply: false };
      }),
      chose: (choice: TimeChoice) => {
        this.later = false;
        this.withFiles(() => {
          this.sendAt(choice.atMs);
        });
      }
    })
  }

  @Builder
  private templateSheet() {
    TemplatesSheet({
      subject: this.subject,
      body: this.body,
      chose: (template: Template) => {
        this.insert(template);
      }
    })
  }

  @Builder
  private moreMenu() {
    Menu() {
      MenuItem({ content: $r('app.string.templates') }).enabled(!this.busy && this.start !== undefined).onClick(() => {
        this.templating = true;
      })
      MenuItem({ content: $r('app.string.send_later') }).enabled(this.ready()).onClick(() => {
        this.later = true;
      })
      MenuItem({ content: $r('app.string.high_importance') })
        .selected(this.urgent)
        .enabled(!this.busy && this.start !== undefined)
        .onClick(() => {
          this.urgent = !this.urgent;
        })
      MenuItem({ content: $r('app.string.save_draft') }).enabled(!this.busy && this.start !== undefined).onClick(() => {
        this.save();
      })
      if (this.start?.draftId !== undefined) {
        MenuItem({ content: $r('app.string.delete_draft') }).enabled(!this.busy).onClick(() => {
          this.deleteDraft();
        })
      }
    }
  }

  @Builder
  private tools() {
    Row() {
      GlyphButton({
        icon: $r('app.media.attachment'),
        words: $r('app.string.attach'),
        on: !this.busy && this.start !== undefined,
        act: () => {
          this.attach();
        }
      })
      if (this.busy) {
        LoadingProgress().width(44).height(44).padding(11).color($r('app.color.accent'))
      } else {
        GlyphButton({
          icon: $r('app.media.send'),
          words: $r('app.string.send'),
          on: this.ready(),
          tint: $r('app.color.accent'),
          act: () => {
            this.send();
          }
        })
      }
      MenuButton({
        menu: () => {
          this.moreMenu();
        }
      })
    }
    .margin({ right: 8 })
  }

  @Builder
  private suggestions(field: string) {
    if (this.field === field) {
      ForEach(this.people, (person: Person) => {
        Column() {
          if (person.name.length > 0) {
            Text(person.name).fontSize(15).fontColor($r('app.color.text_primary')).maxLines(1)
          }
          Text(person.address).fontSize(13).fontColor($r('app.color.text_secondary')).maxLines(1)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .backgroundColor($r('app.color.surface'))
        .onClick(() => {
          this.choose(person);
        })
      }, (person: Person) => person.address)
    }
  }

  @Builder
  private file(name: string, size: number, remove: () => void) {
    Row({ space: 8 }) {
      Image($r('app.media.attachment')).width(16).height(16).fillColor($r('app.color.text_secondary'))
      Text(name)
        .fontSize(14)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      Text(fileSize(size)).fontSize(12).fontColor($r('app.color.text_secondary'))
      Button($r('app.string.remove'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
        .onClick(remove)
    }
    .width('100%')
    .padding({ left: 12, right: 4 })
    .margin({ top: 6 })
    .borderRadius(10)
    .backgroundColor($r('app.color.surface'))
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          if (this.notice !== '') {
            Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding(12)
          }
          if (this.start === undefined) {
            if (this.notice === '') {
              LoadingProgress().width(36).color($r('app.color.accent')).margin(32)
            } else {
              Button($r('app.string.try_again')).onClick(() => {
                this.load();
              })
            }
          } else {
            if (this.choices().length > 1) {
              Row({ space: 8 }) {
                Text($r('app.string.from')).fontSize(14).fontColor($r('app.color.text_secondary'))
                Text(this.fromAddress())
                  .fontSize(15)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
                Image($r('app.media.more')).width(16).height(16).fillColor($r('app.color.text_secondary'))
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .accessibilityGroup(true)
              .bindMenu(this.fromMenu)
              Divider().color($r('app.color.line'))
            }
            TextInput({ text: $$this.to, placeholder: $r('app.string.to') })
              .type(InputType.Email)
              .backgroundColor(Color.Transparent)
              .onChange((text: string) => {
                this.suggest('to', text);
              })
              .onEditChange((editing: boolean) => {
                if (editing) {
                  this.more = true;
                }
              })
            this.suggestions('to')
            Divider().color($r('app.color.line'))
            if (this.more) {
              TextInput({ text: $$this.cc, placeholder: $r('app.string.cc') })
                .type(InputType.Email)
                .backgroundColor(Color.Transparent)
                .onChange((text: string) => {
                  this.suggest('cc', text);
                })
              this.suggestions('cc')
              Divider().color($r('app.color.line'))
              TextInput({ text: $$this.bcc, placeholder: $r('app.string.bcc') })
                .type(InputType.Email)
                .backgroundColor(Color.Transparent)
                .onChange((text: string) => {
                  this.suggest('bcc', text);
                })
              this.suggestions('bcc')
              Divider().color($r('app.color.line'))
            }
            TextInput({ text: $$this.subject, placeholder: $r('app.string.subject') })
              .backgroundColor(Color.Transparent)
            Divider().color($r('app.color.line'))
            if (this.urgent) {
              Row({ space: 8 }) {
                Image($r('app.media.priority')).width(18).height(18).fillColor($r('app.color.bad'))
                Text($r('app.string.high_importance'))
                  .fontSize(14)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1)
                Button($r('app.string.remove'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
                  .onClick(() => {
                    this.urgent = false;
                  })
              }
              .width('100%')
              .padding({ left: 16, right: 4, top: 2, bottom: 2 })
              Divider().color($r('app.color.line'))
            }
            if (this.start.protection !== undefined) {
              Row({ space: 8 }) {
                Image($r('app.media.seal')).width(18).height(18).fillColor($r('app.color.accent'))
                Text($r('app.string.sign')).fontSize(14).fontColor($r('app.color.text_primary'))
                Toggle({ type: ToggleType.Switch, isOn: $$this.sign }).selectedColor($r('app.color.accent'))
                Text($r('app.string.encrypt')).fontSize(14).fontColor($r('app.color.text_primary')).margin({ left: 12 })
                Toggle({ type: ToggleType.Switch, isOn: $$this.encrypt }).selectedColor($r('app.color.accent'))
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 6, bottom: 6 })
              Divider().color($r('app.color.line'))
            }
            Column() {
              ForEach(this.kept, (file: Attachment) => {
                this.file(file.name, file.size, () => {
                  this.kept = this.kept.filter((one: Attachment) => one.attachmentId !== file.attachmentId);
                })
              }, (file: Attachment) => `${file.messageId} ${file.attachmentId}`)
              ForEach(this.files, (file: OutgoingFile, at: number) => {
                this.file(file.name, file.bytes.byteLength, () => {
                  this.files = this.files.filter((_: OutgoingFile, one: number) => one !== at);
                })
              }, (file: OutgoingFile, at: number) => `${at} ${file.name}`)
            }
            .padding({ left: 12, right: 12 })
            TextArea({ text: $$this.body, placeholder: $r('app.string.write_here'), controller: this.bodyField })
              .backgroundColor(Color.Transparent)
              .borderRadius(0)
              .constraintSize({ minHeight: 220 })
            if (this.start.signature !== undefined && this.start.signature.length > 0) {
              Text($r('app.string.signature_added')).fontSize(12).fontColor($r('app.color.text_secondary'))
                .width('100%').padding({ left: 16, right: 16, bottom: 8 })
            }
            if (this.start.quoted !== undefined && this.start.quoted.length > 0) {
              Row({ space: 8 }) {
                Text($r('app.string.include_quote')).fontSize(14).fontColor($r('app.color.text_primary')).layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: $$this.quoted }).selectedColor($r('app.color.accent'))
              }
              .width('100%')
              .padding({ left: 16, right: 16 })
              if (this.quoted) {
                Text(this.start.quoted).fontSize(13).fontColor($r('app.color.text_secondary'))
                  .maxLines(12).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%').padding({ left: 16, right: 16, top: 4, bottom: 32 })
              }
            }
          }
        }
        .enabled(!this.busy)
        .padding({ left: 4, right: 4 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title(this.heading())
    .backButtonIcon($r('app.media.close'))
    .menus(this.tools)
    .bindSheet($$this.later, this.laterSheet, {
      detents: [SheetSize.FIT_CONTENT],
      backgroundColor: $r('app.color.background')
    })
    .bindSheet($$this.templating, this.templateSheet, {
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      backgroundColor: $r('app.color.background')
    })
    .onBackPressed(() => this.asksFirst())
    .backgroundColor($r('app.color.background'))
  }
}
