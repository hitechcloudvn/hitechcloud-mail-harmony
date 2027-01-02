import { common } from '@kit.AbilityKit';
import {
  Account,
  accountSecurity,
  AccountSecurity,
  BackupReview,
  blockedSenders,
  cancelScheduled,
  coreVersion,
  exportSettings,
  gatekeeperOn,
  importCertificate,
  importSettings,
  keepPicturesFrom,
  picturesFrom,
  Preferences,
  preferences,
  removeAccount,
  removeCertificate,
  reschedule,
  reviewSettings,
  Scheduled,
  scheduledSends,
  sendLaterTimes,
  sendScheduledNow,
  setDefaultProtection,
  setGatekeeper,
  setPreferences,
  settingsFileName,
  setSignatureText,
  signatureText,
  unblockSender,
  updatePassword
} from 'libhitechcloud_mail_harmony.so';
import { longDate } from '../mail/Dates';
import { pickFiles, saveFile } from '../mail/Files';
import { MailError } from '../mail/MailError';
import { GROUP_BY_SENDER } from '../mail/Senders';
import { AccountSettings } from '../views/AccountSettings';
import { accountName } from '../mail/Accounts';
import { heading, SwitchRow } from '../views/SettingRows';
import { TimeChoice, TimeSheet } from '../views/TimeSheet';
import { FilterParams } from './FiltersPage';

const UNDO_SECONDS: number[] = [0, 5, 10, 20, 30];

/** The largest settings file read. */
const MOST_SETTINGS_BYTES = 64 * 1024 * 1024;

@Component
export struct SettingsPage {
  @Prop accounts: Account[];
  /** The accounts are others now. */
  changed: () => void = () => {
  };
  @Consume('pages') pages: NavPathStack;
  @State private chosen: Preferences = preferences();
  /** The senders and domains whose pictures load although the others' do not. */
  @State private trusted: string[] = picturesFrom();
  @State private busy: boolean = false;

  private async change(edit: (chosen: Preferences) => void): Promise<void> {
    const changed: Preferences = {
      loadImages: this.chosen.loadImages,
      quoteReplies: this.chosen.quoteReplies,
      undoSendSeconds: this.chosen.undoSendSeconds,
      attachmentReminder: this.chosen.attachmentReminder,
      groupBySender: this.chosen.groupBySender,
      gravatar: this.chosen.gravatar,
      websiteIcons: this.chosen.websiteIcons
    };
    edit(changed);
    this.chosen = changed;
    try {
      await setPreferences(changed);
      AppStorage.setOrCreate(GROUP_BY_SENDER, changed.groupBySender);
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: MailError.from((error as Error).message).text });
      this.chosen = preferences();
    }
  }

  private toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 4000 });
  }

  /** Runs one thing at a time; its failure is said over the page. */
  private async run(work: (context: common.Context) => Promise<void>): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    try {
      await work(this.getUIContext().getHostContext()!);
    } catch (error) {
      this.toast(MailError.from((error as Error).message).text);
    } finally {
      this.busy = false;
    }
  }

  private exportAll(): void {
    this.run(async (context: common.Context) => {
      if (await saveFile(context, settingsFileName(), await exportSettings())) {
        this.toast($r('app.string.saved'));
      }
    });
  }

  private chooseBackup(): void {
    this.run(async (context: common.Context) => {
      const picked = await pickFiles(context, 1, MOST_SETTINGS_BYTES);
      if (picked.tooLarge) {
        this.toast($r('app.string.not_settings'));
      } else if (picked.files.length > 0) {
        const file = picked.files[0].bytes;
        this.askToImport(await reviewSettings(file), file);
      }
    });
  }

  private askToImport(review: BackupReview, file: Uint8Array): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.import_settings'),
      message: $r('app.string.import_review', review.accounts.length, review.added.length, review.filters,
        review.trashFilters, review.templates),
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.import_certificate'),
        action: () => {
          this.run(async () => {
            const done = await importSettings(file);
            this.chosen = preferences();
            this.trusted = picturesFrom();
            AppStorage.setOrCreate(GROUP_BY_SENDER, this.chosen.groupBySender);
            this.changed();
            this.toast(done.added.length > 0 ? $r('app.string.import_sign_in', done.added.join(', ')) :
              $r('app.string.imported'));
          });
        }
      }
    });
  }

  @Builder
  private action(title: Resource, detail: Resource, act: () => void) {
    Column({ space: 2 }) {
      Text(title).fontSize(16).fontColor($r('app.color.text_primary'))
      Text(detail).fontSize(12).fontColor($r('app.color.text_secondary'))
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .enabled(!this.busy)
    .onClick(act)
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          heading($r('app.string.accounts'))
          Column() {
            ForEach(this.accounts, (account: Account) => {
              Row({ space: 8 }) {
                Column({ space: 2 }) {
                  Text(accountName(account)).fontSize(16).fontColor($r('app.color.text_primary'))
                  if (account.nickname.length > 0) {
                    Text(account.email).fontSize(12).fontColor($r('app.color.text_secondary'))
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                if (account.off) {
                  Text($r('app.string.off')).fontSize(13).fontColor($r('app.color.text_secondary'))
                } else if (account.isDefault && this.accounts.length > 1) {
                  Text($r('app.string.default_account')).fontSize(13).fontColor($r('app.color.text_secondary'))
                }
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .onClick(() => {
                this.pages.pushPathByName('account', account);
              })
            }, (account: Account) => JSON.stringify(account))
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
            SwitchRow({
              title: $r('app.string.attachment_reminder'),
              detail: $r('app.string.attachment_reminder_detail'),
              on: this.chosen.attachmentReminder,
              changed: (on: boolean) => {
                this.change((chosen: Preferences) => {
                  chosen.attachmentReminder = on;
                });
              }
            })
          }
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))

          heading($r('app.string.reading'))
          Column() {
            SwitchRow({
              title: $r('app.string.group_by_sender'),
              detail: $r('app.string.group_by_sender_detail'),
              on: this.chosen.groupBySender,
              changed: (on: boolean) => {
                this.change((chosen: Preferences) => {
                  chosen.groupBySender = on;
                });
              }
            })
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

          if (this.trusted.length > 0) {
            heading($r('app.string.pictures_from'))
            Column() {
              ForEach(this.trusted, (entry: string) => {
                Row({ space: 8 }) {
                  Text(entry)
                    .fontSize(15)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                  Button($r('app.string.remove'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
                    .enabled(!this.busy)
                    .onClick(() => {
                      this.run(async () => {
                        await keepPicturesFrom(entry, false);
                        this.trusted = picturesFrom();
                      });
                    })
                }
                .width('100%')
                .padding({ left: 16, right: 8, top: 8, bottom: 8 })
              }, (entry: string) => entry)
            }
            .borderRadius(14)
            .backgroundColor($r('app.color.surface'))
          }

          heading($r('app.string.settings_file'))
          Column() {
            this.action($r('app.string.export_settings'), $r('app.string.export_settings_detail'), () => {
              this.exportAll();
            })
            this.action($r('app.string.import_settings'), $r('app.string.import_settings_detail'), () => {
              this.chooseBackup();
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

/** One account: its signature, filters, Gatekeeper, certificate, sign-in, blocked senders and what goes later. */
@Component
export struct AccountPage {
  account: Account | undefined = undefined;
  removed: () => void = () => {
  };
  /** It is named, or turned on or off, otherwise now. */
  changed: () => void = () => {
  };
  @Consume('pages') pages: NavPathStack;
  @State private gatekeeper: boolean = false;
  /** Read from the engine: until then the switch would say what is not so. */
  @State private known: boolean = false;
  @State private accountPassword: string = '';
  @State private rescheduling: boolean = false;
  private toReschedule: Scheduled | undefined = undefined;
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
      this.gatekeeper = await gatekeeperOn(id);
      this.known = true;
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

  private hold(on: boolean): void {
    // As switched, so that a refusal switches it back.
    this.gatekeeper = on;
    this.run(async (id: string) => {
      try {
        await setGatekeeper(id, on);
      } finally {
        this.gatekeeper = await gatekeeperOn(id);
      }
    });
  }

  private signInAgain(): void {
    this.run(async (id: string) => {
      await updatePassword(id, this.accountPassword);
      this.accountPassword = '';
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.signed_in') });
    });
  }

  private sendNow(send: Scheduled): void {
    this.run(async (id: string) => {
      try {
        const outcome = await sendScheduledNow(id, send.draftId);
        this.getUIContext().getPromptAction().showToast({
          message: outcome === 'sent' ? $r('app.string.message_sent') :
            outcome === 'unsure' ? $r('app.string.message_unsure') : $r('app.string.error_not_found'),
          duration: 5000
        });
      } finally {
        this.scheduled = await scheduledSends(id);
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
  private rescheduleSheet() {
    TimeSheet({
      heading: $r('app.string.change_time'),
      choices: sendLaterTimes().map((atMs: number): TimeChoice => {
        return { atMs: atMs, onlyIfNoReply: false };
      }),
      chose: (choice: TimeChoice) => {
        const send = this.toReschedule;
        this.rescheduling = false;
        if (send !== undefined) {
          this.run(async (id: string) => {
            await reschedule(id, send.draftId, choice.atMs);
            this.scheduled = await scheduledSends(id);
          });
        }
      }
    })
  }

  @Builder
  private scheduledMenu(send: Scheduled) {
    Menu() {
      MenuItem({ content: $r('app.string.send_now') }).onClick(() => {
        this.sendNow(send);
      })
      MenuItem({ content: $r('app.string.change_time') }).onClick(() => {
        this.toReschedule = send;
        this.rescheduling = true;
      })
      MenuItem({ content: $r('app.string.dont_send') }).onClick(() => {
        this.run(async (id: string) => {
          await cancelScheduled(id, send.draftId);
          this.scheduled = await scheduledSends(id);
        });
      })
    }
  }

  @Builder
  private later(send: Scheduled) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(send.subject.length > 0 ? send.subject : $r('app.string.no_subject'))
          .fontSize(15)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(longDate(send.atMs)).fontSize(12).fontColor($r('app.color.text_secondary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Button({ type: ButtonType.Circle }) {
        Image($r('app.media.more')).width(20).height(20).fillColor($r('app.color.text_primary'))
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .accessibilityText($r('app.string.more'))
      .bindMenu(this.scheduledMenu(send))
    }
    .width('100%')
    .padding({ left: 16, right: 4, top: 8, bottom: 8 })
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
          AccountSettings({
            accountId: this.account?.id ?? '',
            run: (work: (id: string) => Promise<void>) => {
              this.run(work);
            },
            changed: () => {
              this.changed();
            }
          })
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

          heading($r('app.string.new_mail'))
          Column() {
            Text($r('app.string.filters'))
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .onClick(() => {
                const params: FilterParams = { accountId: this.account?.id ?? '' };
                this.pages.pushPathByName('filters', params);
              })
            Text($r('app.string.folders'))
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .onClick(() => {
                this.pages.pushPathByName('folders', this.account?.id ?? '');
              })
            if (this.known) {
              SwitchRow({
                title: $r('app.string.gatekeeper'),
                detail: $r('app.string.gatekeeper_switch_detail'),
                on: this.gatekeeper,
                changed: (on: boolean) => {
                  this.hold(on);
                }
              })
            }
          }
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))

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
                this.later(send)
              }, (send: Scheduled) => `${send.draftId} ${send.atMs}`)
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

          heading($r('app.string.sign_in_again'))
          Column({ space: 10 }) {
            Text($r('app.string.sign_in_again_detail')).fontSize(13).fontColor($r('app.color.text_secondary'))
              .width('100%')
            if (this.account?.provider !== undefined) {
              Button($r('app.string.sign_in')).onClick(() => {
                this.pages.pushPathByName('addAccount', this.account);
              })
            } else {
              TextInput({ text: $$this.accountPassword, placeholder: $r('app.string.password') })
                .type(InputType.Password)
              Button($r('app.string.sign_in'))
                .enabled(this.accountPassword.length > 0)
                .onClick(() => {
                  this.signInAgain();
                })
            }
          }
          .padding(16)
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))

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
    .title(accountName(this.account))
    .bindSheet($$this.rescheduling, this.rescheduleSheet, {
      detents: [SheetSize.FIT_CONTENT],
      backgroundColor: $r('app.color.background')
    })
    .backgroundColor($r('app.color.background'))
  }
}
