import { Account, apply, NoteRow, searchNotes } from 'libhitechcloud_mail_harmony.so';
import { accountName } from '../mail/Accounts';
import { shortDate } from '../mail/Dates';
import { MailError } from '../mail/MailError';
import { ThreadParams } from './ThreadPage';

/** Every private note, to search and to go to its conversation from. */
@Component
export struct NotesPage {
  accounts: Account[] = [];
  @Consume('pages') pages: NavPathStack;
  @State private notes: NoteRow[] = [];
  @State private query: string = '';
  @State private loading: boolean = true;
  @State private notice: ResourceStr = '';

  private async find(query: string): Promise<void> {
    this.query = query;
    try {
      const notes = await searchNotes(undefined, query);
      // Only for what is typed now.
      if (this.query === query) {
        this.notes = notes;
        this.notice = '';
      }
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    } finally {
      this.loading = false;
    }
  }

  private openThread(note: NoteRow): void {
    const params: ThreadParams = {
      accountId: note.accountId,
      mailbox: 'allMail',
      threadId: note.threadId,
      subject: note.subject,
      unread: false,
      read: () => {
      },
      leave: (change: () => Promise<Object | void>) => {
        change().catch((error: Error) => {
          this.getUIContext().getPromptAction().showToast({ message: MailError.from(error.message).text });
        });
      },
      markUnread: () => {
        apply(note.accountId, note.threadId, 'markUnread').catch((error: Error) => {
          this.getUIContext().getPromptAction().showToast({ message: MailError.from(error.message).text });
        });
      }
    };
    this.pages.pushPathByName('thread', params);
  }

  build() {
    NavDestination() {
      Column() {
        Search({ value: this.query, placeholder: $r('app.string.search_notes') })
          .margin({ left: 16, right: 16, bottom: 8 })
          .onChange((text: string) => {
            this.find(text);
          })
        if (this.notice !== '') {
          Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding({ left: 16, right: 16 })
        }
        List() {
          ForEach(this.notes, (note: NoteRow) => {
            ListItem() {
              Column({ space: 4 }) {
                Row({ space: 8 }) {
                  Text(note.subject.length > 0 ? note.subject : $r('app.string.no_subject'))
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                  Text(shortDate(note.updatedMs)).fontSize(12).fontColor($r('app.color.text_secondary'))
                }
                Text(note.text)
                  .fontSize(14)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(4)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                if (this.accounts.length > 1) {
                  Text(accountName(this.accounts.find((one: Account) => one.id === note.accountId)))
                    .fontSize(11)
                    .fontColor($r('app.color.accent'))
                }
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding(14)
              .margin({ left: 16, right: 16, top: 5, bottom: 5 })
              .borderRadius(14)
              .backgroundColor($r('app.color.note'))
              .onClick(() => {
                this.openThread(note);
              })
            }
          }, (note: NoteRow) => `${note.accountId} ${note.threadId} ${note.updatedMs}`)
          if (this.notes.length === 0 && !this.loading && this.notice === '') {
            ListItem() {
              Text(this.query.trim().length > 0 ? $r('app.string.nothing_here') : $r('app.string.no_notes'))
                .fontSize(15)
                .fontColor($r('app.color.text_secondary'))
                .textAlign(TextAlign.Center)
                .width('100%')
                .padding(48)
            }
          }
        }
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .height('100%')
    }
    .title($r('app.string.notes'))
    .onShown(() => {
      // A note may have been changed in its conversation.
      this.find(this.query);
    })
    .backgroundColor($r('app.color.background'))
  }
}
