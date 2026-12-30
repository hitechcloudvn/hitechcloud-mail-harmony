import { common } from '@kit.AbilityKit';
import {
  Account,
  addImapAccount,
  beginSignIn,
  cancelSignIn,
  discoverServers,
  finishSignIn,
  MailServer,
  MailServers,
  SignIn
} from 'libhitechcloud_mail_harmony.so';
import { MailError } from '../mail/MailError';

/** Where EntryAbility puts the address the browser came back to after a sign-in. */
export const SIGN_IN_CALLBACK = 'signInCallback';

/** An account signed in on its provider's page, or with its own servers: found from the address, or typed in. */
@Component
export struct AddAccountPage {
  welcome: boolean = false;
  /** Set to sign in again to this account, on its provider's page. */
  again: Account | undefined = undefined;
  added: () => void = () => {
  };
  @State private email: string = '';
  @State private password: string = '';
  @State private manual: boolean = false;
  @State private username: string = '';
  @State private imapHost: string = '';
  @State private imapPort: string = '993';
  @State private imapTls: boolean = true;
  @State private smtpHost: string = '';
  @State private smtpPort: string = '465';
  @State private smtpTls: boolean = true;
  @State private busy: boolean = false;
  @State private notice: ResourceStr = '';
  @StorageLink(SIGN_IN_CALLBACK) @Watch('cameBack') private callback: string = '';
  /** The sign-in the browser is open for. */
  private signingIn: SignIn | undefined = undefined;
  private provider: string = '';

  aboutToDisappear(): void {
    this.dropSignIn();
  }

  private dropSignIn(): void {
    if (this.signingIn !== undefined) {
      cancelSignIn(this.signingIn.id);
      this.signingIn = undefined;
    }
  }

  private async signIn(provider: string): Promise<void> {
    this.dropSignIn();
    this.notice = '';
    this.provider = provider;
    try {
      const request = await beginSignIn(provider, this.again?.id);
      this.signingIn = request;
      await (this.getUIContext().getHostContext() as common.UIAbilityContext).openLink(request.url);
    } catch (error) {
      this.dropSignIn();
      this.notice = MailError.from((error as Error).message).text;
    }
  }

  /** The browser came back from the provider's page. */
  private async cameBack(): Promise<void> {
    const callback = this.callback;
    const request = this.signingIn;
    if (callback.length === 0 || request === undefined) {
      return;
    }
    this.callback = '';
    this.signingIn = undefined;
    this.busy = true;
    try {
      await finishSignIn(this.provider, request.id, callback);
      this.added();
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.busy = false;
    }
  }

  private typed(): MailServers {
    const imap: MailServer = {
      host: this.imapHost,
      port: Number.parseInt(this.imapPort) || 0,
      security: this.imapTls ? 'tls' : 'startTls'
    };
    const smtp: MailServer = {
      host: this.smtpHost,
      port: Number.parseInt(this.smtpPort) || 0,
      security: this.smtpTls ? 'tls' : 'startTls'
    };
    return { username: this.username.trim().length > 0 ? this.username : this.email.trim(), imap: imap, smtp: smtp };
  }

  /** Puts what was found in the fields, to be checked or changed when it does not work. */
  private fill(servers: MailServers): void {
    this.username = servers.username;
    this.imapHost = servers.imap.host;
    this.imapPort = `${servers.imap.port}`;
    this.imapTls = servers.imap.security === 'tls';
    this.smtpHost = servers.smtp.host;
    this.smtpPort = `${servers.smtp.port}`;
    this.smtpTls = servers.smtp.security === 'tls';
  }

  private async add(): Promise<void> {
    this.busy = true;
    this.notice = '';
    const email = this.email.trim();
    try {
      let servers: MailServers | undefined = undefined;
      if (this.manual) {
        servers = this.typed();
      } else {
        const found = await discoverServers(email);
        if (found.kind === 'oauth') {
          this.notice = $r('app.string.needs_oauth', found.provider ?? '');
          return;
        }
        servers = found.servers;
        if (servers === undefined) {
          this.manual = true;
          this.notice = $r('app.string.servers_not_found');
          return;
        }
        this.fill(servers);
      }
      await addImapAccount(email, servers, this.password);
      this.password = '';
      this.added();
    } catch (error) {
      const failure = MailError.from((error as Error).message);
      this.notice = failure.kind === 'signedOut' ? $r('app.string.wrong_password') : failure.text;
    } finally {
      this.busy = false;
    }
  }

  @Builder
  private server(title: Resource, host: string, setHost: (text: string) => void, port: string,
    setPort: (text: string) => void, tls: boolean, setTls: (on: boolean) => void) {
    Column({ space: 8 }) {
      Text(title).fontSize(14).fontWeight(FontWeight.Medium).fontColor($r('app.color.text_primary'))
      Row({ space: 8 }) {
        TextInput({ text: host, placeholder: $r('app.string.server') })
          .type(InputType.URL)
          .onChange(setHost)
          .layoutWeight(1)
        TextInput({ text: port, placeholder: $r('app.string.port') })
          .type(InputType.Number)
          .maxLength(5)
          .onChange(setPort)
          .width(88)
      }
      Row({ space: 8 }) {
        Text(tls ? $r('app.string.tls') : $r('app.string.start_tls'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: tls }).selectedColor($r('app.color.accent')).onChange(setTls)
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  @Builder
  private withPassword() {
    Text($r('app.string.or_password')).fontSize(13).fontColor($r('app.color.text_secondary'))
    TextInput({ text: $$this.email, placeholder: $r('app.string.email') })
      .type(InputType.Email)
      .enabled(!this.busy)
    TextInput({ text: $$this.password, placeholder: $r('app.string.password') })
      .type(InputType.Password)
      .enabled(!this.busy)
    Text($r('app.string.app_password_hint')).fontSize(13).fontColor($r('app.color.text_secondary')).width('100%')
    if (this.manual) {
      TextInput({ text: $$this.username, placeholder: $r('app.string.username') })
      this.server($r('app.string.incoming'), this.imapHost, (text: string) => {
        this.imapHost = text;
      }, this.imapPort, (text: string) => {
        this.imapPort = text;
      }, this.imapTls, (on: boolean) => {
        this.imapTls = on;
      })
      this.server($r('app.string.outgoing'), this.smtpHost, (text: string) => {
        this.smtpHost = text;
      }, this.smtpPort, (text: string) => {
        this.smtpPort = text;
      }, this.smtpTls, (on: boolean) => {
        this.smtpTls = on;
      })
    }
    if (this.notice !== '') {
      Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%')
    }
    Button({ type: ButtonType.Capsule }) {
      if (this.busy) {
        LoadingProgress().width(24).height(24).color(Color.White)
      } else {
        Text($r('app.string.sign_in')).fontColor(Color.White).fontSize(16)
      }
    }
    .width('100%')
    .height(46)
    .backgroundColor($r('app.color.accent'))
    .enabled(!this.busy && this.email.includes('@') && this.password.length > 0)
    .onClick(() => {
      this.add();
    })
    Button(this.manual ? $r('app.string.find_servers') : $r('app.string.type_servers'),
      { buttonStyle: ButtonStyleMode.TEXTUAL })
      .enabled(!this.busy)
      .onClick(() => {
        this.manual = !this.manual;
      })
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        if (this.welcome) {
          Image($r('app.media.app_icon')).width(88).height(88).borderRadius(20).margin({ top: 48 })
          Text('HiTechCloud Mail').fontSize(26).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
          Text($r('app.string.welcome')).fontSize(15).fontColor($r('app.color.text_secondary'))
            .textAlign(TextAlign.Center)
        }
        if (this.again === undefined || this.again.provider === 'google') {
          Button($r('app.string.sign_in_google'), { buttonStyle: ButtonStyleMode.NORMAL })
            .width('100%')
            .enabled(!this.busy)
            .onClick(() => {
              this.signIn('google');
            })
        }
        if (this.again === undefined || this.again.provider === 'microsoft') {
          Button($r('app.string.sign_in_microsoft'), { buttonStyle: ButtonStyleMode.NORMAL })
            .width('100%')
            .enabled(!this.busy)
            .onClick(() => {
              this.signIn('microsoft');
            })
        }
        if (this.again === undefined) {
          this.withPassword()
        } else if (this.notice !== '') {
          Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%')
        } else if (this.busy) {
          LoadingProgress().width(36).color($r('app.color.accent'))
        }
      }
      .constraintSize({ maxWidth: 480 })
      .padding(24)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
  }
}
