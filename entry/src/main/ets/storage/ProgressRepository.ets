import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { StoryEngine } from '../story/StoryEngine';
import { StoryState } from '../story/StoryTypes';

const PROGRESS_KEY = 'current_progress';

export enum LoadStatus {
  Empty,
  Ready,
  Invalid,
  Failed
}

export interface LoadResult {
  status: LoadStatus;
  state: StoryState | null;
}

export class ProgressRepository {
  private context: common.UIAbilityContext;
  private engine: StoryEngine;
  private store: preferences.Preferences | null = null;
  private lastSaved: string = '';

  constructor(context: common.UIAbilityContext, engine: StoryEngine) {
    this.context = context;
    this.engine = engine;
  }

  async loadProgress(): Promise<LoadResult> {
    try {
      const store = await this.getStore();
      const value = await store.get(PROGRESS_KEY, '');
      if (typeof value !== 'string') {
        return { status: LoadStatus.Invalid, state: null };
      }
      this.lastSaved = value;
      if (value.length === 0) {
        return { status: LoadStatus.Empty, state: null };
      }
      const state = this.engine.restoreProgress(value);
      return { status: state === null ? LoadStatus.Invalid : LoadStatus.Ready, state };
    } catch (_) {
      hilog.error(0x0121, 'SeventhLetter', 'Failed to load progress');
      return { status: LoadStatus.Failed, state: null };
    }
  }

  async saveProgress(state: StoryState): Promise<boolean> {
    let store: preferences.Preferences | null = null;
    try {
      store = await this.getStore();
      const value = JSON.stringify(state);
      await store.put(PROGRESS_KEY, value);
      await store.flush();
      this.lastSaved = value;
      return true;
    } catch (_) {
      hilog.error(0x0121, 'SeventhLetter', 'Failed to write progress');
      if (store !== null) {
        try {
          await store.put(PROGRESS_KEY, this.lastSaved);
          await store.flush();
        } catch (_) {
          hilog.error(0x0121, 'SeventhLetter', 'Failed to restore the previous progress');
        }
      }
      return false;
    }
  }

  private async getStore(): Promise<preferences.Preferences> {
    if (this.store === null) {
      this.store = await preferences.getPreferences(this.context, { name: 'seventh_letter' });
    }
    return this.store;
  }
}
