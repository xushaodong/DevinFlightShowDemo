import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const TAG: string = '[EntryAbility]';
const DOMAIN: number = 0xFF00;

/**
 * EntryAbility - 应用入口 Ability
 * 管理应用生命周期，处理 Socket 连接的前后台切换
 */
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'Ability onWindowStageCreate');

    // 设置全屏显示（大屏设备）
    windowStage.getMainWindow().then((mainWindow: window.Window) => {
      // 设置全屏
      mainWindow.setWindowLayoutFullScreen(true).then(() => {
        hilog.info(DOMAIN, TAG, 'Window set to full screen');
      }).catch((err: Error) => {
        hilog.error(DOMAIN, TAG, `Failed to set full screen: ${err.message}`);
      });
    }).catch((err: Error) => {
      hilog.error(DOMAIN, TAG, `Failed to get main window: ${err.message}`);
    });

    // 加载主页面
    windowStage.loadContent('pages/MainPage', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, `Failed to load content. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      hilog.info(DOMAIN, TAG, 'Content loaded successfully');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onForeground');
    // 应用回到前台，Socket 重连由 MainPage 组件管理
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onBackground');
    // 应用进入后台，Socket 断开由 MainPage 组件管理
  }
}
