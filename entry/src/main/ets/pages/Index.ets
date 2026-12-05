import { common } from '@kit.AbilityKit';
import { ArchiveButton } from '../components/ArchiveButton';
import { ArchiveCard, BRASS, INK, LINE, MUTED, PANEL, PARCHMENT } from '../components/ArchiveCard';
import { ArchiveAudio } from '../media/ArchiveAudio';
import { LoadStatus, ProgressRepository } from '../storage/ProgressRepository';
import { EVIDENCE, ENDINGS } from '../story/StoryContent';
import { StoryEngine } from '../story/StoryEngine';
import { ChoiceOption, ChoiceResult, Evidence, EvidenceId, StoryEnding, StoryState } from '../story/StoryTypes';

@Entry
@Component
struct Index {
  private engine: StoryEngine = new StoryEngine();
  private paths: NavPathStack = new NavPathStack();
  private sceneScroller: Scroller = new Scroller();
  private repository: ProgressRepository | null = null;
  private audio: ArchiveAudio | null = null;
  @State private progress: StoryState = this.engine.createState();
  @State private hasSave: boolean = false;
  @State private loading: boolean = true;
  @State private saving: boolean = false;
  @State private muted: boolean = false;
  @State private warning: string = '';
  @State private feedback: string = '';
  @State private selectedEvidence: EvidenceId = EvidenceId.Envelope;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.repository = new ProgressRepository(context, this.engine);
    this.audio = new ArchiveAudio(context);
    this.restore();
  }

  aboutToDisappear(): void {
    this.audio?.stop();
  }

  private async restore(): Promise<void> {
    this.loading = true;
    this.warning = '';
    const result = await this.repository?.loadProgress();
    if (result?.state) {
      this.progress = result.state;
      this.hasSave = true;
    } else if (result?.status === LoadStatus.Invalid) {
      this.warning = '这份档案的进度无法恢复，可以重新调查。';
    } else if (result?.status === LoadStatus.Failed) {
      this.warning = '暂时无法读取档案。';
    }
    this.loading = false;
  }

  private async startNew(): Promise<void> {
    if (this.saving || this.loading) {
      return;
    }
    if (this.hasSave || this.warning.length > 0) {
      try {
        const result = await this.getUIContext().getPromptAction().showDialog({
          title: '重新调查',
          message: '新的调查会替换当前档案进度。',
          buttons: [{ text: '取消', color: MUTED }, { text: '重新调查', color: '#76542C' }]
        });
        if (result.index !== 1) {
          return;
        }
      } catch (_) {
        return;
      }
    }
    if (await this.persist(this.engine.createState())) {
      this.warning = '';
      this.feedback = '';
      this.paths.clear(false);
      this.paths.pushPathByName('investigation', undefined);
    }
  }

  private async persist(state: StoryState): Promise<boolean> {
    if (this.saving) {
      return false;
    }
    this.saving = true;
    const saved = await this.repository?.saveProgress(state);
    this.saving = false;
    if (saved !== true) {
      this.feedback = '进度暂未保存，请重试。';
      return false;
    }
    this.progress = state;
    this.hasSave = true;
    return true;
  }

  private async submit(result: ChoiceResult, closeEvidence: boolean): Promise<void> {
    if (this.saving) {
      return;
    }
    if (!result.accepted) {
      this.feedback = result.feedback;
      return;
    }
    if (await this.persist(result.state)) {
      this.feedback = closeEvidence ? result.feedback : '';
      this.audio?.stop();
      if (closeEvidence) {
        this.paths.pop();
      } else {
        this.sceneScroller.scrollEdge(Edge.Top);
      }
    }
  }

  private showEvidence(id: EvidenceId): void {
    this.selectedEvidence = id;
    this.feedback = '';
    this.paths.pushPathByName('evidence', undefined);
  }

  private getEvidence(): Evidence {
    return this.engine.getEvidence(this.selectedEvidence) ?? EVIDENCE[0];
  }

  private canCollect(id: EvidenceId): boolean {
    return !this.progress.evidenceIds.includes(id) &&
      this.engine.getInvestigableEvidence(this.progress).some((entry: Evidence) => entry.id === id);
  }

  private toggleAudio(): void {
    this.muted = !this.muted;
    if (this.muted) {
      this.audio?.stop();
    }
  }

  @Builder
  pageBar(title: string, showNotebook: boolean) {
    Row({ space: 4 }) {
      ArchiveButton({ label: '‹ 返回', onSelect: () => { this.paths.pop(); } })
      Text(title)
        .layoutWeight(1)
        .fontSize(15)
        .fontColor(PARCHMENT)
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      if (showNotebook) {
        ArchiveButton({
          label: '线索册 ' + this.progress.evidenceIds.length,
          onSelect: () => { this.paths.pushPathByName('notebook', undefined); }
        })
      } else {
        Blank().width(53)
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12 })
    .border({ width: { bottom: 1 }, color: LINE })
  }

  @Builder
  audioControls(file: string, label: string) {
    Row({ space: 8 }) {
      ArchiveButton({ label: this.muted ? '开启声音' : '静音', onSelect: () => { this.toggleAudio(); } })
      if (!this.muted) {
        ArchiveButton({ label, onSelect: () => { this.audio?.play(file); } })
      }
    }
    .width('100%')
    .backgroundColor(PANEL)
    .borderRadius(8)
  }

  @Builder
  notice() {
    if (this.feedback.length > 0) {
      Text(this.feedback).fontSize(13).fontColor(BRASS).lineHeight(20)
    }
  }

  @Builder
  home() {
    Scroll() {
      Column() {
        Stack({ alignContent: Alignment.BottomStart }) {
          Image($r('app.media.night_gallery'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Cover)
            .accessibilityDescription('闭馆后的校史馆，空展柜旁亮着一盏灯')
          Column()
            .width('100%')
            .height('100%')
            .linearGradient({ direction: GradientDirection.Bottom,
              colors: [['#08111719', 0], ['#15111719', 0.42], [INK, 1]] })
          Column({ space: 9 }) {
            Text('校史馆  /  21:47').fontSize(13).fontColor(BRASS).letterSpacing(2)
            Text('闭馆前的\n第七封信')
              .fontSize(43).fontWeight(FontWeight.Bold).lineHeight(54).fontColor(PARCHMENT)
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')
          .padding({ left: 25, right: 25, bottom: 20 })
        }
        .height(420)
        .width('100%')

        Column({ space: 16 }) {
          Text('展厅已经清场。明早的复核单上，已经有了你的名字。')
            .fontSize(17).lineHeight(27).fontColor(MUTED).width('100%')
          if (this.loading) {
            Text('正在读取调查档案…').fontSize(14).fontColor(BRASS)
          } else if (this.hasSave) {
            ArchiveButton({
              label: this.progress.endingId === null ? '继续调查' : '查看结局',
              primary: true,
              available: !this.saving,
              onSelect: () => {
                this.feedback = '';
                this.paths.pushPathByName('investigation', undefined);
              }
            })
            ArchiveButton({ label: '重新调查', onSelect: () => { this.startNew(); } })
          } else {
            ArchiveButton({ label: '开始调查', primary: true, available: !this.saving,
              onSelect: () => { this.startNew(); } })
          }
          if (this.warning.length > 0) {
            Text(this.warning).fontSize(13).lineHeight(21).fontColor(MUTED)
            ArchiveButton({ label: '重试读取', onSelect: () => { this.restore(); } })
          }
          this.notice()
        }
        .width('100%')
        .padding({ left: 25, right: 25, top: 5, bottom: 30 })
      }
      .width('100%')
      .constraintSize({ maxWidth: 540 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
    .backgroundColor(INK)
  }

  @Builder
  investigation() {
    Column() {
      this.pageBar('调查档案', true)
      Scroll(this.sceneScroller) {
        Column({ space: 18 }) {
          Text(this.engine.getScene(this.progress).chapter).fontSize(13).fontColor(BRASS).letterSpacing(2)
          Text(this.engine.getScene(this.progress).title)
            .fontSize(30).fontWeight(FontWeight.Bold).lineHeight(39).fontColor(PARCHMENT)
          Text(this.engine.getScene(this.progress).text).fontSize(16).lineHeight(27).fontColor(PARCHMENT)
          if (this.engine.getSceneDetail(this.progress).length > 0) {
            Text(this.engine.getSceneDetail(this.progress)).fontSize(14).lineHeight(24).fontColor(BRASS)
          }
          if (this.engine.getScene(this.progress).audio !== undefined) {
            this.audioControls(this.engine.getScene(this.progress).audio ?? '', '播放闭馆广播')
          }
          if (this.engine.getInvestigableEvidence(this.progress).length > 0) {
            Text('现场档案').fontSize(14).fontColor(BRASS)
            ForEach(this.engine.getInvestigableEvidence(this.progress), (entry: Evidence) => {
              ArchiveCard({
                title: entry.title,
                description: entry.source,
                note: this.progress.evidenceIds.includes(entry.id) ? '已登记，可复查' : '',
                onSelect: () => { this.showEvidence(entry.id); }
              })
            }, (entry: Evidence) => entry.id + (this.progress.evidenceIds.includes(entry.id) ? ':saved' : ''))
          }
          Text('你的决定').fontSize(14).fontColor(BRASS)
          ForEach(this.engine.getAvailableChoices(this.progress), (option: ChoiceOption) => {
            ArchiveCard({
              title: option.choice.title,
              description: option.choice.description,
              note: option.lockedReason,
              available: option.enabled,
              onSelect: () => { this.submit(this.engine.applyChoice(this.progress, option.choice.id), false); }
            })
          }, (option: ChoiceOption) => option.choice.id + ':' + option.lockedReason)
          this.notice()
        }
        .width('100%')
        .constraintSize({ maxWidth: 540 })
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 21, right: 21, top: 22, bottom: 32 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(INK)
  }

  @Builder
  notebook() {
    Column() {
      this.pageBar('线索册', false)
      Scroll() {
        Column({ space: 14 }) {
          if (this.progress.evidenceIds.length === 0) {
            Text('已登记的档案会显示在这里。').fontSize(15).fontColor(MUTED).lineHeight(25)
          }
          ForEach(this.engine.getCollectedEvidence(this.progress), (entry: Evidence) => {
            ArchiveCard({
              title: entry.title,
              description: entry.source,
              note: entry.reference,
              onSelect: () => { this.showEvidence(entry.id); }
            })
          }, (entry: Evidence) => entry.id)
        }
        .width('100%')
        .constraintSize({ maxWidth: 540 })
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 21, right: 21, top: 22, bottom: 32 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(INK)
  }

  @Builder
  evidenceDetail(entry: Evidence) {
    Column() {
      this.pageBar('档案详情', false)
      Scroll() {
        Column({ space: 20 }) {
          Text(entry.reference).fontSize(13).fontColor(BRASS).letterSpacing(2)
          Text(entry.title).fontSize(29).lineHeight(37).fontWeight(FontWeight.Bold).fontColor(PARCHMENT)
          Text(entry.source).fontSize(14).fontColor(MUTED)
          Text(entry.excerpt)
            .width('100%')
            .padding(18)
            .lineHeight(26)
            .borderRadius(8)
            .fontSize(16)
            .fontColor('#31251A')
            .backgroundColor('#DED1B5')
          Text(entry.description).fontSize(16).lineHeight(27).fontColor(PARCHMENT)
          if (entry.audio !== undefined) {
            this.audioControls(entry.audio, '回听布展录音')
          }
          if (this.canCollect(entry.id)) {
            ArchiveButton({ label: '登记线索', primary: true, available: !this.saving,
              onSelect: () => { this.submit(this.engine.collectEvidence(this.progress, entry.id), true); } })
          } else if (this.progress.evidenceIds.includes(entry.id)) {
            Text('已存入线索册').fontSize(14).fontColor(BRASS)
          }
          this.notice()
        }
        .width('100%')
        .constraintSize({ maxWidth: 540 })
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 21, right: 21, top: 22, bottom: 32 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(INK)
  }

  @Builder
  ending(ending: StoryEnding) {
    Column() {
      this.pageBar('结局回顾', true)
      Scroll() {
        Column({ space: 17 }) {
          Text(ending.type).fontSize(14).fontColor(BRASS).letterSpacing(2)
          Text(ending.title).fontSize(37).fontWeight(FontWeight.Bold).lineHeight(46).fontColor(PARCHMENT)
          Text(ending.body).fontSize(16).lineHeight(28).fontColor(PARCHMENT)
          Text(ending.finalLine).fontSize(18).lineHeight(29).fontColor(BRASS)
          if (ending.audio !== undefined) {
            this.audioControls(ending.audio, '播放结局录音')
          }
          if (this.progress.firstFatalChoiceId !== null) {
            Column({ space: 8 }) {
              Text('路线分开的一步').fontSize(13).fontColor(BRASS)
              Text(this.engine.getChoice(this.progress.firstFatalChoiceId)?.title ?? '')
                .fontSize(16).fontWeight(FontWeight.Medium).fontColor(PARCHMENT)
              Text(this.engine.getChoice(this.progress.firstFatalChoiceId)?.consequence ?? '')
                .fontSize(14).lineHeight(23).fontColor(MUTED)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(15)
            .backgroundColor(PANEL)
            .borderRadius(8)
          }
          Text('调查路径').fontSize(14).fontColor(BRASS)
          ForEach(this.progress.history, (id: string) => {
            if (this.engine.getChoice(id) !== undefined) {
              Text('•  ' + (this.engine.getChoice(id)?.title ?? '')).fontSize(15).lineHeight(23).fontColor(MUTED)
            }
          }, (id: string) => id)
          ArchiveButton({ label: '重新调查', primary: true, available: !this.saving,
            onSelect: () => { this.startNew(); } })
          this.notice()
        }
        .width('100%')
        .constraintSize({ maxWidth: 540 })
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 21, right: 21, top: 22, bottom: 32 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(INK)
  }

  @Builder
  destination(name: string) {
    if (name === 'investigation') {
      NavDestination() {
        if (this.progress.endingId === null) {
          this.investigation()
        } else {
          this.ending(this.engine.getEnding(this.progress.endingId) ?? ENDINGS[0])
        }
      }
      .hideTitleBar(true)
      .systemBarStyle({ statusBarContentColor: PARCHMENT })
      .onHidden(() => { this.audio?.stop(); })
    } else if (name === 'notebook') {
      NavDestination() { this.notebook() }
        .hideTitleBar(true)
        .systemBarStyle({ statusBarContentColor: PARCHMENT })
    } else if (name === 'evidence') {
      NavDestination() { this.evidenceDetail(this.getEvidence()) }
        .hideTitleBar(true)
        .systemBarStyle({ statusBarContentColor: PARCHMENT })
        .onHidden(() => { this.audio?.stop(); })
    }
  }

  build() {
    Navigation(this.paths) {
      this.home()
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .systemBarStyle({ statusBarContentColor: PARCHMENT })
    .navDestination(this.destination)
    .width('100%')
    .height('100%')
    .backgroundColor(INK)
  }
}
