export const INK = '#111719';
export const PANEL = '#1C2527';
export const LINE = '#384345';
export const PARCHMENT = '#F7EEDB';
export const MUTED = '#B9C5BD';
export const BRASS = '#D9BA82';

@Component
export struct ArchiveCard {
  @Prop title: string = '';
  @Prop description: string = '';
  @Prop note: string = '';
  @Prop available: boolean = true;
  onSelect: () => void = () => {};

  build() {
    Button({ type: ButtonType.Normal, stateEffect: this.available }) {
      Row({ space: 12 }) {
        Column({ space: 6 }) {
          Text(this.title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(PARCHMENT)
          if (this.description.length > 0) {
            Text(this.description).fontSize(13).lineHeight(20).fontColor(MUTED)
          }
          if (this.note.length > 0) {
            Text(this.note).fontSize(12).lineHeight(18).fontColor(BRASS)
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        if (this.available) {
          Text('›').fontSize(24).fontColor(BRASS)
        }
      }
      .width('100%')
      .padding({ top: 14, bottom: 14, left: 15, right: 15 })
    }
    .width('100%')
    .constraintSize({ minHeight: 52 })
    .padding(0)
    .backgroundColor(PANEL)
    .border({ width: 1, color: LINE, radius: 8 })
    .enabled(this.available)
    .onClick(this.onSelect)
  }
}
