@Builder
export function heading(text: Resource) {
  Text(text)
    .fontSize(13)
    .fontColor($r('app.color.text_secondary'))
    .width('100%')
    .padding({ left: 4, top: 20, bottom: 6 })
}

/** A switch with what it does under it. */
@Component
export struct SwitchRow {
  title: ResourceStr = '';
  detail: ResourceStr = '';
  @Prop on: boolean;
  changed: (on: boolean) => void = () => {
  };

  build() {
    Row({ space: 12 }) {
      Column({ space: 2 }) {
        Text(this.title).fontSize(16).fontColor($r('app.color.text_primary'))
        if (this.detail !== '') {
          Text(this.detail).fontSize(12).fontColor($r('app.color.text_secondary'))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: this.on })
        .selectedColor($r('app.color.accent'))
        .onChange((on: boolean) => {
          if (on !== this.on) {
            this.changed(on);
          }
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
  }
}
