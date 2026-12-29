import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { flush } from 'libhitechcloud_mail_harmony.so';
import { SIGN_IN_CALLBACK } from '../pages/AddAccountPage';

export default class EntryAbility extends UIAbility {
  onCreate(_want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    // Opened by a sign-in's return after the app was closed: that sign-in went with it.
    AppStorage.setOrCreate(SIGN_IN_CALLBACK, '');
  }

  onNewWant(want: Want): void {
    if (want.uri?.startsWith('vn.hitechcloud.mail:')) {
      AppStorage.setOrCreate(SIGN_IN_CALLBACK, want.uri);
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (error) => {
      if (error?.code) {
        hilog.error(0, 'HiTechCloudMail', 'the first page did not load: %{public}d', error.code);
      }
    });
  }

  onBackground(): void {
    // Rejects only while the engine is not open: then there is nothing to write.
    flush().catch(() => {
    });
  }
}
