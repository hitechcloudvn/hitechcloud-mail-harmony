import {
  Account,
  accounts,
  accountStorage,
  addAlias,
  Alias,
  clearAccountMail,
  refreshAliases,
  removeAlias,
  setAlwaysBcc,
  setDefaultAccount,
  setNickname,
  setSenderName,
  turnAccount
} from 'libhitechcloud_mail_harmony.so';
import { fileSize } from '../mail/Names';
import { heading, SwitchRow } from './SettingRows';

/** What an account is called and sends from, and what it keeps on the device. */
@Component
export struct AccountSettings {
  accountId: string = '';
  @State private account: Account | undefined = undefined;
  @State private nickname: string = '';
  @State private senderName: string = '';
  @State private bcc: string = '';
  @State private alias: string = '';
  @State private aliasName: string = '';
  @State private stored: number = -1;
  /** Runs one thing at a time, and says its failure. */
  run: (work: (id: string) => Promise<void>) => void = () => {
  };
  /** The accounts are named or listed otherwise now. */
  changed: () => void = () => {
  };

  aboutToAppear(): void {
    this.read();
    this.measure();
  }

  private read(): void {
    const account = accounts().find((one: Account) => one.id === this.accountId);
    this.account = account;
    this.nickname = account?.nickname ?? '';
    this.senderName = account?.senderName ?? '';
    this.bcc = account?.alwaysBcc.join(', ') ?? '';
  }

  private async measure(): Promise<void> {
    try {
      this.stored = await accountStorage(this.accountId);
    } catch (_) {
      // Then it is not shown.
    }
  }

  private change(work: (id: string) => Promise<Object | void>): void {
    this.run(async (id: string) => {
      try {
        await work(id);
      } finally {
        this.read();
        this.changed();
      }
    });
  }

  private askToClear(): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.clear_mail'),
      message: $r('app.string.clear_mail_detail'),
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.clear'),
        action: () => {
          this.run(async (id: string) => {
            await clearAccountMail(id);
            await this.measure();
          });
        }
      }
    });
  }

  @Builder
  private field(text: string, kept: string, hint: Resource, typed: (text: string) => void, save: () => void) {
    Row({ space: 8 }) {
      TextInput({ text: text, placeholder: hint })
        .backgroundColor($r('app.color.surface'))
        .layoutWeight(1)
        .onChange(typed)
      if (text.trim() !== kept) {
        Button($r('app.string.save'), { controlSize: ControlSize.SMALL }).onClick(save)
      }
    }
    .margin({ top: 8 })
  }

  @Builder
  private aliasRow(alias: Alias) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(alias.address).fontSize(15).fontColor($r('app.color.text_primary'))
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (alias.name.length > 0) {
          Text(alias.name).fontSize(12).fontColor($r('app.color.text_secondary'))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (!alias.fromProvider) {
        Button($r('app.string.remove'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
          .onClick(() => {
            this.change((id: string) => removeAlias(id, alias.address));
          })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 8, top: 8, bottom: 8 })
  }

  build() {
    Column() {
      if (this.account !== undefined) {
        heading($r('app.string.account'))
        Column() {
          SwitchRow({
            title: $r('app.string.account_on'),
            detail: $r('app.string.account_on_detail'),
            on: !this.account.off,
            changed: (on: boolean) => {
              this.change(async (id: string) => {
                if (await turnAccount(id, on) !== on) {
                  this.getUIContext().getPromptAction()
                    .showToast({ message: $r('app.string.last_account'), duration: 4000 });
                }
              });
            }
          })
          if (!this.account.off && !this.account.isDefault) {
            Button($r('app.string.make_default'), { buttonStyle: ButtonStyleMode.TEXTUAL }).onClick(() => {
              this.change((id: string) => setDefaultAccount(id));
            })
          } else if (this.account.isDefault) {
            Text($r('app.string.is_default')).fontSize(13).fontColor($r('app.color.text_secondary'))
              .width('100%').padding({ left: 16, right: 16, bottom: 12 })
          }
        }
        .borderRadius(14)
        .backgroundColor($r('app.color.surface'))
        this.field(this.nickname, this.account.nickname, $r('app.string.nickname'), (text: string) => {
          this.nickname = text;
        }, () => {
          this.change((id: string) => setNickname(id, this.nickname));
        })
        if (this.account.provider !== 'google') {
          this.field(this.senderName, this.account.senderName, $r('app.string.your_name'), (text: string) => {
            this.senderName = text;
          }, () => {
            this.change((id: string) => setSenderName(id, this.senderName));
          })
        }

        heading($r('app.string.other_addresses'))
        Column() {
          ForEach(this.account.aliases, (alias: Alias) => {
            this.aliasRow(alias)
          }, (alias: Alias) => `${alias.address} ${alias.name}`)
          if (this.account.provider === 'google') {
            Button($r('app.string.read_from_gmail'), { buttonStyle: ButtonStyleMode.TEXTUAL }).onClick(() => {
              this.change((id: string) => refreshAliases(id));
            })
          } else {
            Column({ space: 8 }) {
              TextInput({ text: $$this.alias, placeholder: $r('app.string.alias_address') }).type(InputType.Email)
              TextInput({ text: $$this.aliasName, placeholder: $r('app.string.your_name') })
              Button($r('app.string.add'), { controlSize: ControlSize.SMALL })
                .enabled(this.alias.trim().length > 0)
                .onClick(() => {
                  this.change(async (id: string) => {
                    await addAlias(id, this.alias, this.aliasName);
                    this.alias = '';
                    this.aliasName = '';
                  });
                })
              Text($r('app.string.alias_detail')).fontSize(12).fontColor($r('app.color.text_secondary')).width('100%')
            }
            .padding(12)
          }
        }
        .borderRadius(14)
        .backgroundColor($r('app.color.surface'))

        heading($r('app.string.always_bcc'))
        this.field(this.bcc, this.account.alwaysBcc.join(', '), $r('app.string.always_bcc_hint'), (text: string) => {
          this.bcc = text;
        }, () => {
          this.change((id: string) => setAlwaysBcc(id, this.bcc));
        })

        if (this.stored >= 0) {
          heading($r('app.string.on_this_device'))
          Row({ space: 8 }) {
            Text(fileSize(this.stored)).fontSize(16).fontColor($r('app.color.text_primary')).layoutWeight(1)
            Button($r('app.string.clear'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
              .onClick(() => {
                this.askToClear();
              })
          }
          .width('100%')
          .padding({ left: 16, right: 8, top: 8, bottom: 8 })
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))
        }
      }
    }
  }
}
