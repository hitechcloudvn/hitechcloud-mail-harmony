/** A glyph to tap in a bar, with what the screen reader says for it. */
@Component
export struct GlyphButton {
  @Prop icon: Resource;
  @Prop words: Resource;
  @Prop on: boolean = true;
  @Prop tint: Resource = $r('app.color.text_primary');
  act: () => void = () => {
  };

  build() {
    Button({ type: ButtonType.Circle }) {
      Image(this.icon).width(22).height(22).fillColor(this.tint)
    }
    .width(44)
    .height(44)
    .backgroundColor(Color.Transparent)
    .enabled(this.on)
    .accessibilityText(this.words)
    .onClick(this.act)
  }
}

/** The same, opening a menu. */
@Component
export struct MenuButton {
  @Prop icon: Resource = $r('app.media.more');
  @Prop words: Resource = $r('app.string.more');
  @Prop tint: Resource = $r('app.color.text_primary');
  @BuilderParam menu: () => void;

  build() {
    Button({ type: ButtonType.Circle }) {
      Image(this.icon).width(22).height(22).fillColor(this.tint)
    }
    .width(44)
    .height(44)
    .backgroundColor(Color.Transparent)
    .accessibilityText(this.words)
    .bindMenu(this.menu)
  }
}
