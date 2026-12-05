import { BRASS, INK } from './ArchiveCard';

@Component
export struct ArchiveButton {
  @Prop label: string = '';
  @Prop primary: boolean = false;
  @Prop available: boolean = true;
  onSelect: () => void = () => {};

  build() {
    Button(this.label, { type: ButtonType.Normal })
      .fontSize(this.primary ? 16 : 14)
      .fontWeight(this.primary ? FontWeight.Medium : FontWeight.Regular)
      .fontColor(this.primary ? INK : BRASS)
      .backgroundColor(this.primary ? BRASS : Color.Transparent)
      .padding({ left: 9, right: 9 })
      .borderRadius(8)
      .height(this.primary ? 52 : 44)
      .width(this.primary ? '100%' : undefined)
      .enabled(this.available)
      .onClick(this.onSelect)
  }
}
