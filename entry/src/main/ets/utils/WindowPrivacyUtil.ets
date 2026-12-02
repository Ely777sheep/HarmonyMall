import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { Logger } from './Logger';

const TAG: string = 'WindowPrivacyUtil';

export class WindowPrivacyUtil {
  private static mainWindow: window.Window | undefined = undefined;

  static setMainWindow(win: window.Window): void {
    WindowPrivacyUtil.mainWindow = win;
    Logger.info(TAG, 'Main window registered for privacy control.');
  }

  static async setPrivacyMode(enabled: boolean): Promise<boolean> {
    if (WindowPrivacyUtil.mainWindow === undefined) {
      Logger.warn(TAG, 'Main window not initialized; skipping setWindowPrivacyMode.');
      return false;
    }
    try {
      await WindowPrivacyUtil.mainWindow.setWindowPrivacyMode(enabled);
      Logger.info(TAG, `Window privacy mode set to ${enabled ? 'ON' : 'OFF'}.`);
      return true;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.warn(TAG, `setWindowPrivacyMode failed (expected on some emulators): code=${error.code}, msg=${error.message}`);
      return false;
    }
  }
}
