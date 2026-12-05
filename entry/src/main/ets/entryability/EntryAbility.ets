import { UIAbility } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(stage: window.WindowStage): void {
    stage.getMainWindowSync().setWindowSystemBarProperties({
      statusBarColor: '#111719',
      statusBarContentColor: '#F7EEDB',
      navigationBarColor: '#111719',
      navigationBarContentColor: '#F7EEDB'
    }).catch(() => {
      hilog.warn(0x0121, 'SeventhLetter', 'Could not apply the system bar colors');
    });
    stage.loadContent('pages/Index', (error) => {
      if (error.code) {
        hilog.error(0x0121, 'SeventhLetter', 'Could not load the application page: %{public}d', error.code);
      }
    });
  }
}
