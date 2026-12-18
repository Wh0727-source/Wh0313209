import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { HomeStore } from '../viewmodel/HomeStore';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, 'HomeRuleHub', '%{public}s', 'Ability onCreate');
    HomeStore.getInstance().init(this.context).catch((error: Error) => {
      hilog.error(0x0000, 'HomeRuleHub', 'init failed: %{public}s', error.message);
    });
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, 'HomeRuleHub', 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      HomeStore.getInstance().init(this.context).then(() => {
        HomeStore.getInstance().startSimulation();
      }).catch((error: Error) => {
        hilog.error(0x0000, 'HomeRuleHub', 'startSimulation failed: %{public}s', error.message);
      });
    });
  }
}