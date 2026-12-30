import { createFolder, deleteFolder, Folder, folders, renameFolder } from 'libhitechcloud_mail_harmony.so';
import { MailError } from '../mail/MailError';
import { heading } from '../views/SettingRows';

/** The user's folders of one account: made, renamed and deleted on its server. */
@Component
export struct FoldersPage {
  accountId: string = '';
  @State private folders: Folder[] = [];
  @State private loading: boolean = true;
  @State private busy: boolean = false;
  @State private notice: ResourceStr = '';
  @State private name: string = '';
  /** The folder being renamed, and what to. */
  @State private renaming: string = '';
  @State private newName: string = '';

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.notice = '';
    try {
      this.folders = await folders(this.accountId);
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.loading = false;
    }
  }

  /** Runs one change at a time, then lists the folders as the server has them. */
  private async run(work: () => Promise<void>): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = '';
    try {
      await work();
      this.folders = await folders(this.accountId);
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.busy = false;
    }
  }

  private create(): void {
    this.run(async () => {
      await createFolder(this.accountId, this.name.trim());
      this.name = '';
    });
  }

  private rename(folder: Folder): void {
    this.run(async () => {
      await renameFolder(this.accountId, folder.id, this.newName.trim());
      this.renaming = '';
    });
  }

  private askToDelete(folder: Folder): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.delete_folder', folder.name),
      message: folder.keepsMail ? $r('app.string.delete_folder_detail') : $r('app.string.delete_folder_mail_detail'),
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: folder.keepsMail ? $r('app.string.delete') : $r('app.string.delete_folder_and_mail'),
        fontColor: $r('app.color.bad'),
        action: () => {
          this.run(() => deleteFolder(this.accountId, folder.id));
        }
      }
    });
  }

  @Builder
  private folderMenu(folder: Folder) {
    Menu() {
      MenuItem({ content: $r('app.string.rename') }).onClick(() => {
        this.newName = folder.name;
        this.renaming = folder.id;
      })
      MenuItem({ content: $r('app.string.delete') }).onClick(() => {
        this.askToDelete(folder);
      })
    }
  }

  @Builder
  private row(folder: Folder) {
    Row({ space: 8 }) {
      if (this.renaming === folder.id) {
        TextInput({ text: $$this.newName }).layoutWeight(1).onSubmit(() => {
          this.rename(folder);
        })
        Button($r('app.string.save'), { controlSize: ControlSize.SMALL })
          .enabled(this.newName.trim().length > 0)
          .onClick(() => {
            this.rename(folder);
          })
        Button($r('app.string.cancel'), { buttonStyle: ButtonStyleMode.TEXTUAL, controlSize: ControlSize.SMALL })
          .onClick(() => {
            this.renaming = '';
          })
      } else {
        Text(folder.name)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Button({ type: ButtonType.Circle }) {
          Image($r('app.media.more')).width(20).height(20).fillColor($r('app.color.text_primary'))
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .accessibilityText($r('app.string.more'))
        .bindMenu(this.folderMenu(folder))
      }
    }
    .width('100%')
    .padding({ left: 16, right: 8, top: 6, bottom: 6 })
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          if (this.notice !== '') {
            Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding({ top: 12 })
          }
          heading($r('app.string.new_folder'))
          Row({ space: 8 }) {
            TextInput({ text: $$this.name, placeholder: $r('app.string.folder_name') })
              .backgroundColor($r('app.color.surface'))
              .layoutWeight(1)
            Button($r('app.string.create')).enabled(this.name.trim().length > 0).onClick(() => {
              this.create();
            })
          }
          Text($r('app.string.folder_hint')).fontSize(12).fontColor($r('app.color.text_secondary'))
            .width('100%').padding({ left: 4, top: 6 })
          heading($r('app.string.folders'))
          if (this.loading) {
            LoadingProgress().width(32).color($r('app.color.accent')).margin(24)
          } else if (this.folders.length === 0 && this.notice === '') {
            Text($r('app.string.no_own_folders')).fontSize(14).fontColor($r('app.color.text_secondary')).padding(24)
          }
          Column() {
            ForEach(this.folders, (folder: Folder) => {
              this.row(folder)
            }, (folder: Folder) => `${folder.id} ${folder.name}`)
          }
          .borderRadius(14)
          .backgroundColor($r('app.color.surface'))
        }
        .enabled(!this.busy)
        .constraintSize({ maxWidth: 640 })
        .padding({ left: 16, right: 16, bottom: 40 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title($r('app.string.folders'))
    .backgroundColor($r('app.color.background'))
  }
}
