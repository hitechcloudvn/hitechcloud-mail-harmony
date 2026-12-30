import { deleteTemplate, renameTemplate, saveTemplate, Template, templateExists, templates } from 'libhitechcloud_mail_harmony.so';
import { MailError } from '../mail/MailError';

/** Messages saved to start others from: one put into what is being written, or that saved as one. */
@Component
export struct TemplatesSheet {
  subject: string = '';
  body: string = '';
  chose: (template: Template) => void = () => {
  };
  @State private templates: Template[] = [];
  @State private name: string = '';
  /** The template being renamed, and what to. */
  @State private renaming: string = '';
  @State private newName: string = '';
  @State private notice: ResourceStr = '';

  aboutToAppear(): void {
    this.name = this.subject;
    this.list();
  }

  private list(): void {
    try {
      this.templates = templates();
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    }
  }

  private async run(work: () => Promise<void>): Promise<void> {
    this.notice = '';
    try {
      await work();
      this.list();
    } catch (error) {
      this.notice = MailError.from((error as Error).message).text;
    }
  }

  private save(): void {
    const name = this.name.trim();
    const keep = () => {
      this.run(async () => {
        const untitled = await this.getUIContext().getHostContext()!.resourceManager
          .getStringValue($r('app.string.untitled').id);
        await saveTemplate(name, untitled, this.subject, this.body);
        this.name = '';
      });
    };
    if (name.length > 0 && templateExists(name)) {
      this.ask($r('app.string.template_replace', name), $r('app.string.replace'), keep);
    } else {
      keep();
    }
  }

  private ask(message: Resource, yes: Resource, work: () => void): void {
    this.getUIContext().showAlertDialog({
      message: message,
      primaryButton: {
        value: $r('app.string.cancel'), action: () => {
        }
      },
      secondaryButton: { value: yes, fontColor: $r('app.color.bad'), action: work }
    });
  }

  @Builder
  private templateMenu(template: Template) {
    Menu() {
      MenuItem({ content: $r('app.string.rename') }).onClick(() => {
        this.newName = template.name;
        this.renaming = template.id;
      })
      MenuItem({ content: $r('app.string.delete') }).onClick(() => {
        this.ask($r('app.string.template_delete', template.name), $r('app.string.delete'), () => {
          this.run(() => deleteTemplate(template.id));
        });
      })
    }
  }

  build() {
    Scroll() {
      Column({ space: 4 }) {
        Text($r('app.string.templates'))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .padding({ left: 20, top: 20, bottom: 8 })
        if (this.notice !== '') {
          Text(this.notice).fontSize(14).fontColor($r('app.color.bad')).width('100%').padding({ left: 20, right: 20 })
        }
        if (this.templates.length === 0) {
          Text($r('app.string.no_templates')).fontSize(14).fontColor($r('app.color.text_secondary'))
            .width('100%').padding({ left: 20, right: 20, bottom: 8 })
        }
        ForEach(this.templates, (template: Template) => {
          Row({ space: 8 }) {
            Column({ space: 2 }) {
              Text(template.name).fontSize(16).fontColor($r('app.color.text_primary'))
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(template.text).fontSize(13).fontColor($r('app.color.text_secondary'))
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .onClick(() => {
              this.chose(template);
            })
            Button({ type: ButtonType.Circle }) {
              Image($r('app.media.more')).width(20).height(20).fillColor($r('app.color.text_secondary'))
            }
            .width(40)
            .height(40)
            .backgroundColor(Color.Transparent)
            .accessibilityText($r('app.string.more'))
            .bindMenu(this.templateMenu(template))
          }
          .width('100%')
          .padding({ left: 20, right: 12, top: 8, bottom: 8 })
          if (this.renaming === template.id) {
            Row({ space: 8 }) {
              TextInput({ text: $$this.newName }).layoutWeight(1)
              Button($r('app.string.save')).enabled(this.newName.trim().length > 0).onClick(() => {
                this.run(async () => {
                  await renameTemplate(template.id, this.newName);
                  this.renaming = '';
                });
              })
            }
            .width('100%')
            .padding({ left: 20, right: 20, bottom: 8 })
          }
        }, (template: Template) => JSON.stringify(template))
        if (this.body.trim().length > 0) {
          Text($r('app.string.save_as_template')).fontSize(13).fontColor($r('app.color.text_secondary'))
            .width('100%').padding({ left: 20, right: 20, top: 16, bottom: 4 })
          Row({ space: 8 }) {
            TextInput({ text: $$this.name, placeholder: $r('app.string.template_name') }).layoutWeight(1)
            Button($r('app.string.save')).onClick(() => {
              this.save();
            })
          }
          .width('100%')
          .padding({ left: 20, right: 20 })
        }
      }
      .padding({ bottom: 32 })
    }
    .align(Alignment.Top)
    .width('100%')
  }
}
