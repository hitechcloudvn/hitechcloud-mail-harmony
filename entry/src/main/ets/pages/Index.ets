import { common } from '@kit.AbilityKit';
import { Account, accounts, open, resumeUnsent } from 'libhitechcloud_mail_harmony.so';
import { MailError } from '../mail/MailError';
import { Draft } from '../mail/Reply';
import { AddAccountPage } from './AddAccountPage';
import { ComposePage } from './ComposePage';
import { MailboxPage } from './MailboxPage';
import { ThreadPage, ThreadParams } from './ThreadPage';

@Entry
@Component
struct Index {
  @State private ready: boolean = false;
  @State private failure: ResourceStr = '';
  @State private accounts: Account[] = [];
  @Provide('pages') private readonly pages: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    this.start();
  }

  private async start(): Promise<void> {
    this.failure = '';
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      await open(context.filesDir, context.cacheDir);
      this.accounts = accounts();
      this.ready = true;
      for (const account of this.accounts) {
        // Offline: refreshing sends it later.
        resumeUnsent(account.id).catch(() => {
        });
      }
    } catch (error) {
      this.failure = MailError.from((error as Error).message).text;
    }
  }

  @Builder
  private page(name: string, param: Object) {
    if (name === 'thread') {
      ThreadPage({ params: param as ThreadParams })
    } else if (name === 'compose') {
      ComposePage({ draft: param as Draft })
    } else if (name === 'addAccount') {
      NavDestination() {
        AddAccountPage({
          added: () => {
            this.accounts = accounts();
            this.pages.pop();
          }
        })
      }
      .title($r('app.string.add_account'))
    }
  }

  build() {
    Navigation(this.pages) {
      if (this.failure !== '') {
        Column({ space: 16 }) {
          Text(this.failure).fontColor($r('app.color.text_primary')).textAlign(TextAlign.Center)
          Button($r('app.string.try_again')).onClick(() => {
            this.start();
          })
        }
        .width('100%')
        .height('100%')
        .padding(32)
        .justifyContent(FlexAlign.Center)
      } else if (!this.ready) {
        Column() {
          LoadingProgress().width(40).color($r('app.color.accent'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.accounts.length === 0) {
        AddAccountPage({
          welcome: true,
          added: () => {
            this.accounts = accounts();
          }
        })
      } else {
        MailboxPage({
          accounts: this.accounts,
          changed: () => {
            this.accounts = accounts();
          }
        })
      }
    }
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
    .navDestination(this.page)
    .backgroundColor($r('app.color.background'))
  }
}
