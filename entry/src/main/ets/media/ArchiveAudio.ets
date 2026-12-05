import { common } from '@kit.AbilityKit';
import { media } from '@kit.MediaKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

export class ArchiveAudio {
  private context: common.UIAbilityContext;
  private active: media.AVPlayer | null = null;
  private activeFile: string = '';
  private tasks: Promise<void> = Promise.resolve();
  private request: number = 0;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  play(file: string): void {
    const request = ++this.request;
    this.tasks = this.tasks.then(async () => {
      if (request !== this.request) {
        return;
      }
      await this.closePlayer();
      if (request !== this.request) {
        return;
      }
      const player = await media.createAVPlayer();
      this.active = player;
      const descriptor = await this.context.resourceManager.getRawFd(file);
      this.activeFile = file;
      if (request !== this.request) {
        await this.closePlayer();
        return;
      }
      player.on('stateChange', (state: media.AVPlayerState) => {
        if (this.active !== player || request !== this.request) {
          return;
        }
        if (state === 'initialized') {
          player.prepare().catch(() => this.stop());
        } else if (state === 'prepared') {
          player.play().catch(() => this.stop());
        } else if (state === 'completed') {
          this.stop();
        }
      });
      player.on('error', () => {
        if (this.active === player && request === this.request) {
          this.stop();
        }
      });
      player.fdSrc = { fd: descriptor.fd, offset: descriptor.offset, length: descriptor.length };
    }).catch(async () => {
      hilog.warn(0x0121, 'SeventhLetter', 'Could not play archive audio');
      await this.closePlayer();
    });
  }

  stop(): void {
    this.request++;
    this.tasks = this.tasks.then(() => this.closePlayer());
  }

  private async closePlayer(): Promise<void> {
    const player = this.active;
    const file = this.activeFile;
    this.active = null;
    this.activeFile = '';
    if (player !== null) {
      try {
        await player.release();
      } catch (_) {
        hilog.warn(0x0121, 'SeventhLetter', 'Could not release the audio player');
      }
    }
    if (file.length > 0) {
      try {
        await this.context.resourceManager.closeRawFd(file);
      } catch (_) {
        hilog.warn(0x0121, 'SeventhLetter', 'Could not close the audio file');
      }
    }
  }
}
