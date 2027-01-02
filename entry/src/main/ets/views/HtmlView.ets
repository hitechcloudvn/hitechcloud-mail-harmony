import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { keepPicturesFrom, PictureRule, picturesFor } from 'libhitechcloud_mail_harmony.so';
import { emailPage, hasRemotePictures, opensOutside } from '../mail/Html';
import { MailError } from '../mail/MailError';

/**
 * An email's HTML, shut in: no scripts, files, storage or location, and no network until the
 * reader asks for its pictures. A link opens in the browser, never here.
 */
@Component
export struct HtmlView {
  @Prop html: string;
  /** Who it is from, and how their mail's checks went ('pass', 'fail' or 'unknown'). */
  @Prop address: string = '';
  @Prop authenticity: string = 'unknown';
  /** Whether the reader asked for its pictures: here, for its sender, or for every email in Settings. */
  @State private pictures: boolean = false;
  @State private rule: PictureRule = { load: false };

  aboutToAppear(): void {
    try {
      this.rule = picturesFor(this.address, this.authenticity);
      this.pictures = this.rule.load;
    } catch (_) {
      // None load until they are asked for.
    }
  }

  /** Loads them, and those of every later email from `entry`. */
  private async always(entry: string): Promise<void> {
    this.pictures = true;
    try {
      await keepPicturesFrom(entry, true);
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: MailError.from((error as Error).message).text });
    }
  }

  @Builder
  private alwaysMenu() {
    Menu() {
      if (this.rule.sender !== undefined) {
        MenuItem({ content: this.rule.sender }).onClick(() => {
          this.always(this.rule.sender ?? '');
        })
      }
      if (this.rule.domain !== undefined) {
        MenuItem({ content: $r('app.string.pictures_everyone', this.rule.domain) }).onClick(() => {
          this.always(this.rule.domain ?? '');
        })
      }
    }
  }

  build() {
    Column({ space: 8 }) {
      if (this.pictures) {
        // Another view, not the same one let onto the network.
        EmailWeb({ html: this.html, pictures: true })
      } else {
        if (hasRemotePictures(this.html)) {
          Row({ space: 8 }) {
            Button($r('app.string.load_pictures'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
              .onClick(() => {
                this.pictures = true;
              })
            if (this.rule.sender !== undefined) {
              Button($r('app.string.pictures_always'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
                .bindMenu(this.alwaysMenu)
            }
          }
        }
        EmailWeb({ html: this.html, pictures: false })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}

@Component
struct EmailWeb {
  @Prop html: string;
  @Prop pictures: boolean;
  private readonly controller: webview.WebviewController = new webview.WebviewController();

  private load(): void {
    try {
      this.controller.loadData(emailPage(this.html, this.pictures), 'text/html', 'UTF-8');
    } catch (_) {
      // The view went away meanwhile.
    }
  }

  private openLink(url: string): void {
    if (opensOutside(url)) {
      (this.getUIContext().getHostContext() as common.UIAbilityContext).openLink(url).catch(() => {
        this.getUIContext().getPromptAction().showToast({ message: $r('app.string.link_failed') });
      });
    }
  }

  build() {
    Web({ src: 'about:blank', controller: this.controller, incognitoMode: true })
      .javaScriptAccess(false)
      .fileAccess(false)
      .domStorageAccess(false)
      .databaseAccess(false)
      .geolocationAccess(false)
      .mixedMode(MixedMode.None)
      .multiWindowAccess(false)
      .blockNetwork(!this.pictures)
      .onlineImageAccess(this.pictures)
      .zoomAccess(true)
      .layoutMode(WebLayoutMode.FIT_CONTENT)
      .nestedScroll({ scrollForward: NestedScrollMode.PARENT_FIRST, scrollBackward: NestedScrollMode.PARENT_FIRST })
      .onControllerAttached(() => {
        this.load();
      })
      .onLoadIntercept((event) => {
        const request = event.data;
        if (!request.isMainFrame()) {
          // A frame inside an email: the page's policy has none, so refuse it here too.
          return true;
        }
        const url = request.getRequestUrl();
        if (url.startsWith('about:blank') || url.startsWith('data:')) {
          return false;
        }
        if (request.isRequestGesture()) {
          this.openLink(url);
        }
        return true;
      })
      .width('100%')
  }
}
