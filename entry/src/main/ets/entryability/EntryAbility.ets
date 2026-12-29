import { UIAbility } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { flush } from 'libhitechcloud_mail_harmony.so';

export default class EntryAbility extends UIAbility {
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
