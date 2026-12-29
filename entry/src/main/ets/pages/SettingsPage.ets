import {
  Account,
  accountSecurity,
  AccountSecurity,
  blockedSenders,
  cancelScheduled,
  coreVersion,
  importCertificate,
  Preferences,
  preferences,
  removeAccount,
  removeCertificate,
  Scheduled,
  scheduledSends,
  setDefaultProtection,
  setPreferences,
  setSignatureText,
  signatureText,
  unblockSender
} from 'libhitechcloud_mail_harmony.so';
import { longDate } from '../mail/Dates';
import { pickFiles } from '../mail/Files';
import { MailError } from '../mail/MailError';

const UNDO_SECONDS: number[] = [0, 5, 10, 20, 30];

@Builder
function heading(text: Resource) {
  Text(text)
    .fontSize(13)
    .fontColor($r('app.color.text_secondary'))
    .width('100%')
    .padding({ left: 4, top: 20, bottom: 6 })
}

/** A switch with what it does under it. */
@Component
struct SwitchRow {
  title: ResourceStr = '';
  detail: ResourceStr = '';
  @Prop on: boolean;
  changed: (on: boolean) => void = () => {
  };

  build() {
    Row({ space: 12 }) {
      Column({ space: 2 }) {
        Text(this.title).fontSize(16).fontColor($r('app.color.text_primary'))
        if (this.detail !== '') {
          Text(this.detail).fontSize(12).fontColor($r('app.color.text_secondary'))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: this.on })
        .selectedColor($r('app.color.accent'))
        .onChange((on: boolean) => {
          if (on !== this.on) {
            this.changed(on);
          }
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
  }
}

@Component
export struct SettingsPage {
  accounts: Account[] = [];
  @Consume('pages') pages: NavPathStack;
  @State private chosen: Preferences = preferences();

  private async change(edit: (chosen: Preferences) => void): Promise<void> {
    const changed: Preferences = {
      loadImages: this.chosen.loadImages,
      quoteReplies: this.chosen.quoteReplies,
      undoSendSeconds: this.chosen.undoSendSeconds,
      gravatar: this.chosen.gravatar,
      websiteIcons: this.chosen.websiteIcons
    };
    edit(changed);
    this.chosen = changed;
    try {
      await setPreferences(changed);
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: MailError.from((error as Error).message).text });
      this.chosen = preferences();
    }
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          heading($r('app.string.accounts'))
          Column() {
            ForEach(this.accounts, (account: Account) => {
              Text(account.email)
                .fontSize(16)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
                .padding({ left: 16, right: 16, top: 14, bottom: 14 })
                .onClick(() => {
                  this.pages.pushPathByName('account', account);
                })
            }, (account: Account) => account.id)
          }
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))

          heading($r('app.string.writing'))
          Column() {
            Row({ space: 12 }) {
              Text($r('app.string.undo_send')).fontSize(16).fontColor($r('app.color.text_primary')).layoutWeight(1)
              Select(UNDO_SECONDS.map((seconds: number): SelectOption => {
                return { value: seconds === 0 ? $r('app.string.off') : $r('app.string.seconds', seconds) };
              }))
                .selected(UNDO_SECONDS.indexOf(this.chosen.undoSendSeconds))
                .value(this.chosen.undoSendSeconds === 0 ? $r('app.string.off') :
                  $r('app.string.seconds', this.chosen.undoSendSeconds))
                .onSelect((at: number) => {
                  this.change((chosen: Preferences) => {
                    chosen.undoSendSeconds = UNDO_SECONDS[at];
                  });
                })
            }
            .width('100%')
            .padding({ left: 16, right: 8, top: 6, bottom: 6 })
            SwitchRow({
              title: $r('app.string.quote_replies'),
              on: this.chosen.quoteReplies,
              changed: (on: boolean) => {
                this.change((chosen: Preferences) => {
                  chosen.quoteReplies = on;
                });
              }
            })
          }
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))

          heading($r('app.string.reading'))
          Column() {
            SwitchRow({
              title: $r('app.string.always_pictures'),
              detail: $r('app.string.always_pictures_detail'),
              on: this.chosen.loadImages,
              changed: (on: boolean) => {
                this.change((chosen: Preferences) => {
                  chosen.loadImages = on;
                });
              }
            })
            SwitchRow({
              title: $r('app.string.gravatar'),
              detail: $r('app.string.gravatar_detail'),
              on: this.chosen.gravatar,
              changed: (on: boolean) => {
                this.change((chosen: Preferences) => {
                  chosen.gravatar = on;
                });
              }
            })
            SwitchRow({
              title: $r('app.string.website_icons'),
              detail: $r('app.string.website_icons_detail'),
              on: this.chosen.websiteIcons,
              changed: (on: boolean) => {
                this.change((chosen: Preferences) => {
                  chosen.websiteIcons = on;
                });
              }
            })
          }
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))

          Text(`HiTechCloud Mail · ${coreVersion()}`)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .margin({ top: 28, bottom: 32 })
        }
        .constraintSize({ maxWidth: 640 })
        .padding({ left: 16, right: 16 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title($r('app.string.settings'))
    .backgroundColor($r('app.color.background'))
  }
}

/** One account: its signature, certificate, blocked senders and what goes later. */
@Component
export struct AccountPage {
  account: Account | undefined = undefined;
  removed: () => void = () => {
  };
  @State private signature: string = '';
  @State private keptSignature: string = '';
  @State private security: AccountSecurity | undefined = undefined;
  @State private blocked: string[] = [];
  @State private scheduled: Scheduled[] = [];
  @State private file: Uint8Array | undefined = undefined;
  @State private password: string = '';
  @State private busy: boolean = false;
  @State private notice: ResourceStr = '';

  aboutToAppear(): void {
    this.run(async (id: string) => {
      this.signature = await signatureText(id);
      this.keptSignature = this.signature;
      this.security = await accountSecurity(id);
      this.scheduled = await scheduledSends(id);
      this.blocked = await blockedSenders(id);
    });
  }

  /** Runs one thing at a time; its failure is said on the page. */
  private async run(work: (id: string) => Promise<void>): Promise<void> {
    const account = this.account;
    if (this.busy || account === undefined) {
      return;
    }
    this.busy = true;
    this.notice = '';
    try {
      await work(account.id);
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.busy = false;
    }
  }

  private chooseCertificate(): void {
    this.run(async () => {
      const picked = await pickFiles(this.getUIContext().getHostContext()!, 1, 1024 * 1024, ['.p12', '.pfx']);
      if (picked.tooLarge) {
        this.notice = $r('app.string.not_certificate');
      } else if (picked.files.length > 0) {
        this.file = picked.files[0].bytes;
      }
    });
  }

  private importCertificate(): void {
    const file = this.file;
    if (file === undefined) {
      return;
    }
    this.run(async (id: string) => {
      await importCertificate(id, file, this.password);
      this.file = undefined;
      this.password = '';
      this.security = await accountSecurity(id);
    });
  }

  private protect(sign: boolean, encrypt: boolean): void {
    // As switched, so that a refusal switches it back.
    this.security = { certificate: this.security?.certificate, sign: sign, encrypt: encrypt };
    this.run(async (id: string) => {
      try {
        await setDefaultProtection(id, sign, encrypt);
      } finally {
        this.security = await accountSecurity(id);
      }
    });
  }

  private ask(message: Resource, yes: Resource, work: (id: string) => Promise<void>): void {
    this.getUIContext().showAlertDialog({
      title: this.account?.email ?? '',
      message: message,
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: yes,
        fontColor: $r('app.color.bad'),
        action: () => {
          this.run(work);
        }
      }
    });
  }

  @Builder
  private certificate(security: AccountSecurity) {
    if (security.certificate !== undefined) {
      Column({ space: 4 }) {
        Text(security.certificate.addresses.join(', ')).fontSize(16).fontColor($r('app.color.text_primary'))
        Text($r('app.string.certificate_detail', security.certificate.issuer, longDate(security.certificate.expiresMs)))
          .fontSize(12).fontColor($r('app.color.text_secondary'))
        Text(security.certificate.fingerprint).fontSize(11).fontColor($r('app.color.text_secondary'))
          .copyOption(CopyOptions.LocalDevice)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding(16)
      SwitchRow({
        title: $r('app.string.always_sign'),
        on: security.sign,
        changed: (on: boolean) => {
          this.protect(on, security.encrypt);
        }
      })
      SwitchRow({
        title: $r('app.string.always_encrypt'),
        detail: $r('app.string.always_encrypt_detail'),
        on: security.encrypt,
        changed: (on: boolean) => {
          this.protect(security.sign, on);
        }
      })
      Button($r('app.string.remove_certificate'), { buttonStyle: ButtonStyleMode.TEXTUAL })
        .fontColor($r('app.color.bad'))
        .onClick(() => {
          this.ask($r('app.string.remove_certificate_detail'), $r('app.string.remove'), async (id: string) => {
            await removeCertificate(id);
            this.security = await accountSecurity(id);
          });
        })
    } else if (this.file !== undefined) {
      Column({ space: 10 }) {
        TextInput({ text: $$this.password, placeholder: $r('app.string.certificate_password') })
          .type(InputType.Password)
        Row({ space: 8 }) {
          Button($r('app.string.import_certificate')).onClick(() => {
            this.importCertificate();
          })
          Button($r('app.string.cancel'), { buttonStyle: ButtonStyleMode.TEXTUAL }).onClick(() => {
            this.file = undefined;
            this.password = '';
          })
        }
      }
      .padding(16)
    } else {
      Text($r('app.string.no_certificate')).fontSize(14).fontColor($r('app.color.text_secondary'))
        .width('100%').padding({ left: 16, right: 16, top: 14 })
      Button($r('app.string.choose_certificate'), { buttonStyle: ButtonStyleMode.TEXTUAL }).onClick(() => {
        this.chooseCertificate();
      })
    }
  }

  @Builder
  private listed(text: string, detail: string, take: Resource, taken: () => void) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(text).fontSize(15).fontColor($r('app.color.text_primary'))
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (detail.length > 0) {
          Text(detail).fontSize(12).fontColor($r('app.color.text_secondary'))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Button(take, { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL }).onClick(taken)
    }
    .width('100%')
    .padding({ left: 16, right: 8, top: 8, bottom: 8 })
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          if (this.notice !== '') {
            Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding({ top: 12 })
          }
          heading($r('app.string.signature'))
          TextArea({ text: $$this.signature, placeholder: $r('app.string.signature_hint') })
            .backgroundColor($r('app.color.surface'))
            .borderRadius(14)
            .constraintSize({ minHeight: 88 })
          if (this.signature !== this.keptSignature) {
            Button($r('app.string.save')).margin({ top: 10 }).onClick(() => {
              this.run(async (id: string) => {
                await setSignatureText(id, this.signature);
                this.keptSignature = this.signature;
              });
            })
          }

          heading($r('app.string.certificate'))
          Column() {
            if (this.security !== undefined) {
              this.certificate(this.security)
            }
          }
          .width('100%')
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))

          if (this.scheduled.length > 0) {
            heading($r('app.string.scheduled'))
            Column() {
              ForEach(this.scheduled, (send: Scheduled) => {
                this.listed(send.subject, longDate(send.atMs), $r('app.string.dont_send'), () => {
                  this.run(async (id: string) => {
                    await cancelScheduled(id, send.draftId);
                    this.scheduled = await scheduledSends(id);
                  });
                })
              }, (send: Scheduled) => send.draftId)
            }
            .borderRadius(14)
            .backgroundColor($r('app.color.surface'))
          }

          if (this.blocked.length > 0) {
            heading($r('app.string.blocked_senders'))
            Column() {
              ForEach(this.blocked, (address: string) => {
                this.listed(address, '', $r('app.string.unblock'), () => {
                  this.run(async (id: string) => {
                    await unblockSender(id, address);
                    this.blocked = await blockedSenders(id);
                  });
                })
              }, (address: string) => address)
            }
            .borderRadius(14)
            .backgroundColor($r('app.color.surface'))
          }

          Button($r('app.string.remove_account'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor($r('app.color.bad'))
            .margin({ top: 28, bottom: 40 })
            .onClick(() => {
              this.ask($r('app.string.remove_account_detail'), $r('app.string.remove'), async (id: string) => {
                await removeAccount(id);
                this.removed();
              });
            })
        }
        .enabled(!this.busy)
        .constraintSize({ maxWidth: 640 })
        .padding({ left: 16, right: 16 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title(this.account?.email ?? '')
    .backgroundColor($r('app.color.background'))
  }
}
