import { Avatar, Avatars } from '../mail/Avatars';

const COLORS: string[] = ['#6E5CF6', '#E58A2E', '#1FAF7C', '#E4528F', '#2B93E0'];

/** Who a message is from: their logo or picture when the mail is really theirs, else an initial. */
@Component
export struct AvatarView {
  @Prop name: string;
  @Prop @Watch('look') address: string;
  @Prop @Watch('look') authenticity: string;
  @Prop side: number = 40;
  /** The badge for a logo a verified mark certificate vouches for. */
  @State private avatar: Avatar | undefined = undefined;

  aboutToAppear(): void {
    this.look();
  }

  private look(): void {
    const address = this.address;
    this.avatar = undefined;
    Avatars.of(address, this.authenticity).then((avatar) => {
      if (this.address === address) {
        this.avatar = avatar;
      }
    });
  }

  private initial(): string {
    const letters = (this.name.length > 0 ? this.name : this.address).trim().replace(/^["'<(]+/, '');
    return letters.length > 0 ? Array.from(letters)[0].toUpperCase() : '?';
  }

  private tint(): string {
    let sum = 0;
    for (const letter of this.address.toLowerCase()) {
      sum = (sum * 31 + (letter.codePointAt(0) ?? 0)) % 100003;
    }
    return COLORS[sum % COLORS.length];
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      if (this.avatar !== undefined) {
        Image(this.avatar.picture)
          .width(this.side)
          .height(this.side)
          .borderRadius(this.side / 2)
          .backgroundColor(Color.White)
          .objectFit(ImageFit.Contain)
        if (this.avatar.mark !== undefined) {
          Image($r('app.media.verified'))
            .width(this.side * 0.4)
            .height(this.side * 0.4)
        }
      } else {
        Text(this.initial())
          .width(this.side)
          .height(this.side)
          .borderRadius(this.side / 2)
          .backgroundColor(this.tint())
          .fontColor(Color.White)
          .fontSize(this.side * 0.42)
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Center)
      }
    }
    .width(this.side)
    .height(this.side)
    .accessibilityLevel('no')
  }
}
