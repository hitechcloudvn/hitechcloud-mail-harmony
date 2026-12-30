import {
  applyFilter,
  deleteFilter,
  Filter,
  filters,
  filterSearch,
  mailboxes,
  MailboxEntry,
  saveFilter
} from 'libhitechcloud_mail_harmony.so';
import { MailError } from '../mail/MailError';
import { heading, SwitchRow } from '../views/SettingRows';

export interface FilterParams {
  accountId: string;
  /** Starts a filter for mail from this address. */
  from?: string;
}

/** What an account does by itself with new mail. */
@Component
export struct FiltersPage {
  params: FilterParams | undefined = undefined;
  @State private filters: Filter[] = [];
  @State private folders: MailboxEntry[] = [];
  @State private loading: boolean = true;
  @State private busy: boolean = false;
  @State private notice: ResourceStr = '';
  /** The form is open: for a new filter, or the one with `filterId`. */
  @State private editing: boolean = false;
  @State private filterId: string = '';
  @State private query: string = '';
  @State private from: string = '';
  @State private to: string = '';
  @State private subject: string = '';
  @State private words: string = '';
  @State private attachment: boolean = false;
  @State private archive: boolean = false;
  @State private markRead: boolean = false;
  @State private star: boolean = false;
  @State private trash: boolean = false;
  @State private folder: string = '';
  @State private applyNow: boolean = false;

  aboutToAppear(): void {
    if (this.params?.from !== undefined) {
      this.edit(undefined);
      this.from = this.params.from;
    }
    this.load();
  }

  private async load(): Promise<void> {
    const accountId = this.params?.accountId ?? '';
    this.loading = true;
    try {
      this.filters = await filters(accountId);
      // Offline a filter can still be made, without a folder.
      this.folders = (await mailboxes(accountId)).filter((one: MailboxEntry) => one.mailbox.startsWith('label:'));
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.loading = false;
    }
  }

  private edit(filter: Filter | undefined): void {
    this.filterId = filter?.id ?? '';
    this.query = filter?.query ?? '';
    this.from = '';
    this.to = '';
    this.subject = '';
    this.words = '';
    this.attachment = false;
    this.archive = filter?.archive ?? false;
    this.markRead = filter?.markRead ?? false;
    this.star = filter?.star ?? false;
    this.trash = filter?.trash ?? false;
    this.folder = filter?.folder ?? '';
    this.applyNow = false;
    this.notice = '';
    this.editing = true;
  }

  /** Runs one thing at a time; its failure is said on the page. */
  private async run(work: (accountId: string) => Promise<void>): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = '';
    try {
      await work(this.params?.accountId ?? '');
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.busy = false;
    }
  }

  private save(): void {
    this.run(async (accountId: string) => {
      const filter: Filter = {
        id: this.filterId,
        query: this.filterId.length > 0 ? this.query :
          filterSearch(this.from, this.to, this.subject, this.words, this.attachment),
        archive: this.archive,
        markRead: this.markRead,
        star: this.star,
        trash: this.trash,
        folder: this.folder.length > 0 ? this.folder : undefined
      };
      try {
        const saved = await saveFilter(accountId, filter);
        this.editing = false;
        if (this.applyNow) {
          const changed = await applyFilter(accountId, saved.id);
          this.getUIContext().getPromptAction()
            .showToast({ message: $r('app.string.filter_applied', changed), duration: 4000 });
        }
      } finally {
        // Kept even when applying it failed.
        this.filters = await filters(accountId);
      }
    });
  }

  private remove(filter: Filter): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.delete_filter'),
      message: filter.query,
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.delete'),
        fontColor: $r('app.color.bad'),
        action: () => {
          this.run(async (accountId: string) => {
            await deleteFilter(accountId, filter.id);
            this.filters = await filters(accountId);
          });
        }
      }
    });
  }

  private folderName(folder: string): ResourceStr {
    if (folder.length === 0) {
      return $r('app.string.no_folder');
    }
    return this.folders.find((one: MailboxEntry) => one.mailbox === folder)?.name ?? folder.substring('label:'.length);
  }

  private does(filter: Filter): ResourceStr[] {
    const does: ResourceStr[] = [];
    if (filter.archive) {
      does.push($r('app.string.filter_archive'));
    }
    if (filter.markRead) {
      does.push($r('app.string.mark_read'));
    }
    if (filter.star) {
      does.push($r('app.string.star'));
    }
    if (filter.trash) {
      does.push($r('app.string.move_to_trash'));
    }
    if (filter.folder !== undefined) {
      does.push(this.folderName(filter.folder));
    }
    return does;
  }

  @Builder
  private field(text: string, hint: Resource, typed: (text: string) => void) {
    TextInput({ text: text, placeholder: hint })
      .backgroundColor($r('app.color.surface'))
      .onChange(typed)
  }

  @Builder
  private form() {
    Column({ space: 8 }) {
      heading($r('app.string.filter_when'))
      if (this.filterId.length > 0) {
        this.field(this.query, $r('app.string.search'), (text: string) => {
          this.query = text;
        })
      } else {
        this.field(this.from, $r('app.string.filter_from'), (text: string) => {
          this.from = text;
        })
        this.field(this.to, $r('app.string.filter_to'), (text: string) => {
          this.to = text;
        })
        this.field(this.subject, $r('app.string.filter_subject'), (text: string) => {
          this.subject = text;
        })
        this.field(this.words, $r('app.string.filter_words'), (text: string) => {
          this.words = text;
        })
        Column() {
          SwitchRow({
            title: $r('app.string.filter_attachment'),
            on: this.attachment,
            changed: (on: boolean) => {
              this.attachment = on;
            }
          })
        }
        .borderRadius(14)
        .backgroundColor($r('app.color.surface'))
        Text($r('app.string.filter_commas')).fontSize(12).fontColor($r('app.color.text_secondary')).width('100%')
      }
      heading($r('app.string.filter_then'))
      Column() {
        SwitchRow({
          title: $r('app.string.filter_archive'),
          on: this.archive,
          changed: (on: boolean) => {
            this.archive = on;
          }
        })
        SwitchRow({
          title: $r('app.string.mark_read'),
          on: this.markRead,
          changed: (on: boolean) => {
            this.markRead = on;
          }
        })
        SwitchRow({
          title: $r('app.string.star'),
          on: this.star,
          changed: (on: boolean) => {
            this.star = on;
          }
        })
        SwitchRow({
          title: $r('app.string.move_to_trash'),
          on: this.trash,
          changed: (on: boolean) => {
            this.trash = on;
          }
        })
        if (this.folders.length > 0) {
          Row({ space: 12 }) {
            Text($r('app.string.folder')).fontSize(16).fontColor($r('app.color.text_primary')).layoutWeight(1)
            Select([{ value: $r('app.string.no_folder') } as SelectOption].concat(
              this.folders.map((one: MailboxEntry): SelectOption => {
                return { value: one.name ?? one.mailbox };
              })))
              .selected(this.folders.findIndex((one: MailboxEntry) => one.mailbox === this.folder) + 1)
              .value(this.folderName(this.folder))
              .onSelect((at: number) => {
                this.folder = at === 0 ? '' : this.folders[at - 1].mailbox;
              })
          }
          .width('100%')
          .padding({ left: 16, right: 8, top: 6, bottom: 6 })
        }
      }
      .borderRadius(14)
      .backgroundColor($r('app.color.surface'))
      Column() {
        SwitchRow({
          title: $r('app.string.filter_apply'),
          detail: $r('app.string.filter_apply_detail'),
          on: this.applyNow,
          changed: (on: boolean) => {
            this.applyNow = on;
          }
        })
      }
      .borderRadius(14)
      .backgroundColor($r('app.color.surface'))
      Row({ space: 8 }) {
        Button($r('app.string.save')).onClick(() => {
          this.save();
        })
        Button($r('app.string.cancel'), { buttonStyle: ButtonStyleMode.TEXTUAL }).onClick(() => {
          this.editing = false;
          this.notice = '';
        })
        if (this.busy) {
          LoadingProgress().width(28).height(28).color($r('app.color.accent'))
        }
      }
      .width('100%')
      .margin({ top: 8, bottom: 32 })
    }
  }

  @Builder
  private listed(filter: Filter) {
    Row({ space: 8 }) {
      Column({ space: 4 }) {
        Text(filter.query)
          .fontSize(15)
          .fontColor($r('app.color.text_primary'))
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.does(filter), (one: ResourceStr) => {
            Text(one)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .padding({ left: 8, right: 8, top: 2, bottom: 2 })
              .margin({ right: 6, bottom: 4 })
              .borderRadius(8)
              .backgroundColor($r('app.color.line'))
          }, (one: ResourceStr) => JSON.stringify(one))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => {
        this.edit(filter);
      })
      Button({ type: ButtonType.Circle }) {
        Image($r('app.media.trash_can')).width(20).height(20).fillColor($r('app.color.text_secondary'))
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .accessibilityText($r('app.string.delete_filter'))
      .onClick(() => {
        this.remove(filter);
      })
    }
    .width('100%')
    .padding({ left: 16, right: 4, top: 10, bottom: 10 })
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          if (this.notice !== '') {
            Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding({ top: 12 })
          }
          if (this.editing) {
            this.form()
          } else {
            Text($r('app.string.filters_detail')).fontSize(13).fontColor($r('app.color.text_secondary'))
              .width('100%').padding({ left: 4, right: 4, bottom: 12 })
            if (this.loading && this.filters.length === 0) {
              LoadingProgress().width(36).color($r('app.color.accent')).margin(32)
            }
            Column() {
              ForEach(this.filters, (filter: Filter) => {
                this.listed(filter)
              }, (filter: Filter) => `${JSON.stringify(filter)} ${this.folders.length}`)
            }
            .borderRadius(14)
            .backgroundColor($r('app.color.surface'))
            Button($r('app.string.new_filter')).margin({ top: 20, bottom: 32 }).onClick(() => {
              this.edit(undefined);
            })
          }
        }
        .enabled(!this.busy)
        .constraintSize({ maxWidth: 640 })
        .padding({ left: 16, right: 16 })
      }
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .title($r('app.string.filters'))
    .backgroundColor($r('app.color.background'))
  }
}
