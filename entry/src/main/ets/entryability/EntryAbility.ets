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
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    Logger.info(TAG, `Ability onCreate: launchReason=${launchParam.launchReason}, bundle=${want.bundleName ?? ''}`);
    MallStore.initDefaults();
    AccountUtil.init(this.context);
    MallStore.hydrateFromPreferences(this.context).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to hydrate store from preferences: ${err.message}`);
    });
  }

  onDestroy(): void {
    Logger.info(TAG, 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    Logger.info(TAG, 'Ability onWindowStageCreate');
    try {
      const mainWindow: window.Window = windowStage.getMainWindowSync();
      WindowPrivacyUtil.setMainWindow(mainWindow);
      const privacyEnabled: boolean = AppStorage.get<boolean>(StorageKeys.PRIVACY_MODE) ?? false;
      if (privacyEnabled) {
        WindowPrivacyUtil.setPrivacyMode(true).catch((err: BusinessError): void => {
          Logger.warn(TAG, `Apply saved privacy mode failed: ${err.message}`);
        });
      }
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.warn(TAG, `getMainWindowSync warning: code=${error.code}, msg=${error.message}`);
    }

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
