import { common } from '@kit.AbilityKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { Account, accounts, deliver, open, parseMailto, resumeUnsent, undoSend } from 'libhitechcloud_mail_harmony.so';
import { firstChoice, inUse } from '../mail/Accounts';
import { Compose, MAILTO, Undoable } from '../mail/Compose';
import { MailError } from '../mail/MailError';
import { AddAccountPage } from './AddAccountPage';
import { ComposePage } from './ComposePage';
import { FilterParams, FiltersPage } from './FiltersPage';
import { FoldersPage } from './FoldersPage';
import { GatekeeperPage, GatekeeperParams } from './GatekeeperPage';
import { MailboxPage } from './MailboxPage';
import { NotesPage } from './NotesPage';
import { AccountPage, SettingsPage } from './SettingsPage';
import { ThreadPage, ThreadParams } from './ThreadPage';

@Entry
@Component
struct Index {
  @State private ready: boolean = false;
  @State private failure: ResourceStr = '';
  @State private accounts: Account[] = [];
  /** The message sent last, while it can be taken back. */
  @State private undoable: Undoable | undefined = undefined;
  @Provide('pages') private readonly pages: NavPathStack = new NavPathStack();
  /** Several conversations are being chosen: Back ends that first. */
  @Provide('choosing') private choosing: boolean = false;
  /** The drawer is out, and the search is open: Back closes them. */
  @Provide('drawer') private drawer: boolean = false;
  @Provide('searching') private searching: boolean = false;
  @StorageLink(MAILTO) @Watch('writeTo') private mailto: string = '';
  /** Messages being taken back, that their timer must leave alone. */
  private readonly takenBack: Set<number> = new Set();

  aboutToAppear(): void {
    this.start();
  }

  onBackPress(): boolean {
    if (this.pages.size() > 0) {
      return false;
    }
    if (this.drawer) {
      this.drawer = false;
    } else if (this.choosing) {
      this.choosing = false;
    } else if (this.searching) {
      this.searching = false;
    } else {
      return false;
    }
    return true;
  }

  /** Opens the composer for a mailto: link, once there is an account to write from. */
  private writeTo(): void {
    const from = firstChoice(this.accounts);
    if (this.mailto.length === 0 || !this.ready || from === undefined) {
      return;
    }
    const link = parseMailto(this.mailto);
    this.mailto = '';
    if (link !== null && link !== undefined) {
      const draft: Compose = { accountId: from.id, kind: 'new', link: link };
      this.pages.pushPathByName('compose', draft);
    }
  }

  private async start(): Promise<void> {
    this.failure = '';
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      await open(context.filesDir, context.cacheDir);
      this.accounts = accounts();
      this.ready = true;
      this.writeTo();
      for (const account of inUse(this.accounts)) {
        // Offline: refreshing sends it later.
        resumeUnsent(account.id).catch(() => {
        });
      }
    } catch (error) {
      this.failure = MailError.from((error as Error).message).text;
    }
  }

  private toast(message: ResourceStr, duration: number): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: duration });
  }

  /** Waits out a message's undo time, then sends it: also when the app is left meanwhile. */
  private hold(sent: Undoable): void {
    this.undoable = sent;
    let more: number | undefined = undefined;
    try {
      more = backgroundTaskManager.requestSuspendDelay('Sending a message', () => {
      }).requestId;
    } catch (_) {
      // Not allowed now: it is kept on the device and goes when the app is back.
    }
    setTimeout(async () => {
      if (this.undoable?.id === sent.id) {
        this.undoable = undefined;
      }
      if (!this.takenBack.delete(sent.id)) {
        await this.deliver(sent);
      }
      if (more !== undefined) {
        try {
          backgroundTaskManager.cancelSuspendDelay(more);
        } catch (_) {
          // It ran out by itself.
        }
      }
    }, Math.max(0, sent.deliverAtMs - Date.now()));
  }

  private async deliver(sent: Undoable): Promise<void> {
    try {
      switch (await deliver(sent.id)) {
        case 'sent':
          this.toast($r('app.string.message_sent'), 2000);
          break;
        case 'waiting':
          this.toast($r('app.string.message_waiting'), 5000);
          break;
        case 'unsure':
          this.toast($r('app.string.message_unsure'), 8000);
          break;
        default:
          break;
      }
    } catch (error) {
      // Refused, and only here now: back in the composer with the reason.
      sent.again.notice = MailError.from((error as Error).message).text;
      this.pages.pushPathByName('compose', sent.again);
    }
  }

  private async undo(sent: Undoable): Promise<void> {
    this.undoable = undefined;
    this.takenBack.add(sent.id);
    let back = false;
    try {
      back = await undoSend(sent.id);
    } catch (_) {
      // Said below.
    }
    if (back) {
      this.pages.pushPathByName('compose', sent.again);
    } else {
      this.toast($r('app.string.undo_too_late'), 3000);
    }
  }

  @Builder
  private page(name: string, param: Object) {
    if (name === 'thread') {
      ThreadPage({ params: param as ThreadParams })
    } else if (name === 'compose') {
      ComposePage({
        compose: param as Compose,
        accounts: inUse(this.accounts),
        sent: (sent: Undoable) => {
          this.hold(sent);
        }
      })
    } else if (name === 'settings') {
      SettingsPage({
        accounts: this.accounts,
        changed: () => {
          this.accounts = accounts();
        }
      })
    } else if (name === 'account') {
      AccountPage({
        account: param as Account,
        removed: () => {
          this.pages.clear();
          this.accounts = accounts();
        },
        changed: () => {
          this.accounts = accounts();
        }
      })
    } else if (name === 'folders') {
      FoldersPage({ accountId: param as string })
    } else if (name === 'notes') {
      NotesPage({ accounts: inUse(this.accounts) })
    } else if (name === 'gatekeeper') {
      GatekeeperPage({ params: param as GatekeeperParams })
    } else if (name === 'filters') {
      FiltersPage({ params: param as FilterParams })
    } else if (name === 'addAccount') {
      NavDestination() {
        AddAccountPage({
          again: param as Account | undefined,
          added: () => {
            this.accounts = accounts();
            this.pages.pop();
          }
        })
      }
      .title(param ? $r('app.string.sign_in_again') : $r('app.string.add_account'))
    }
  }

  @Builder
  private undoBar(sent: Undoable) {
    Row({ space: 12 }) {
      LoadingProgress().width(20).height(20).color(Color.White)
      Text($r('app.string.sending')).fontSize(15).fontColor(Color.White).layoutWeight(1)
      Button($r('app.string.undo'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
        .fontColor('#B9AEFF')
        .fontSize(15)
        .onClick(() => {
          this.undo(sent);
        })
    }
    .padding({ left: 16, right: 8, top: 8, bottom: 8 })
    // Over the Compose button, and a conversation's answers.
    .margin({ left: 16, right: 16, bottom: 92 })
    .constraintSize({ maxWidth: 480 })
    .borderRadius(14)
    .backgroundColor('#F0231F33')
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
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
              this.writeTo();
            }
          })
        } else {
          MailboxPage({ accounts: inUse(this.accounts) })
        }
      }
      .hideTitleBar(true)
      .mode(NavigationMode.Stack)
      .navDestination(this.page)
      .backgroundColor($r('app.color.background'))

      if (this.undoable !== undefined) {
        this.undoBar(this.undoable)
      }
    }
    .width('100%')
    .height('100%')
  }
}
