import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { RouteUrls, StorageKeys } from '../common/CommonConstants';
import { AccountUtil } from '../utils/AccountUtil';
import { Logger } from '../utils/Logger';
import { WindowPrivacyUtil } from '../utils/WindowPrivacyUtil';
import { MallStore } from '../viewmodel/MallStore';

const TAG: string = 'EntryAbility';

export default class EntryAbility extends UIAbility {
  /**
   * 持久化数据水合任务。
   * 首屏必须在它完成后再 loadContent，否则页面会先读到种子数据、
   * 随后被异步水合覆盖，出现「闪一下旧数据 / 用户设置不生效」的竞态。
   */
  private hydrateTask: Promise<void> = Promise.resolve();

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    Logger.info(TAG, `Ability onCreate: launchReason=${launchParam.launchReason}, bundle=${want.bundleName ?? ''}`);
    MallStore.initDefaults();
    AccountUtil.init(this.context);
    // 不 await：onCreate 是同步回调，把 promise 存下来交给 onWindowStageCreate 等待
    this.hydrateTask = MallStore.hydrateFromPreferences(this.context).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to hydrate store from preferences: ${err.message}`);
    });
  }

  onDestroy(): void {
    Logger.info(TAG, 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    Logger.info(TAG, 'Ability onWindowStageCreate');
    let mainWindow: window.Window | undefined = undefined;
    try {
      mainWindow = windowStage.getMainWindowSync();
      WindowPrivacyUtil.setMainWindow(mainWindow);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.warn(TAG, `getMainWindowSync warning: code=${error.code}, msg=${error.message}`);
    }

    // 等水合完成后再挂载首屏，保证首屏读到的就是持久化后的数据
    this.hydrateTask.then((): void => {
      const privacyEnabled: boolean = AppStorage.get<boolean>(StorageKeys.PRIVACY_MODE) ?? false;
      if (privacyEnabled) {
        WindowPrivacyUtil.setPrivacyMode(true).catch((err: BusinessError): void => {
          Logger.warn(TAG, `Apply saved privacy mode failed: ${err.message}`);
        });
      }
      this.loadMainPage(windowStage);
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Hydrate task rejected, fallback to seed data: ${err.message}`);
      this.loadMainPage(windowStage);
    });
  }

  private loadMainPage(windowStage: window.WindowStage): void {
    windowStage.loadContent(RouteUrls.LIST_INDEX, (err: BusinessError): void => {
      if (err !== undefined && err !== null && err.code !== 0) {
        Logger.error(TAG, `Failed to load content ${RouteUrls.LIST_INDEX}: code=${err.code}, msg=${err.message}`);
        return;
      }
      Logger.info(TAG, `Succeeded in loading content: ${RouteUrls.LIST_INDEX}`);
    });
  }

  onWindowStageDestroy(): void {
    Logger.info(TAG, 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    Logger.info(TAG, 'Ability onForeground');
  }

  onBackground(): void {
    Logger.info(TAG, 'Ability onBackground');
  }
}
