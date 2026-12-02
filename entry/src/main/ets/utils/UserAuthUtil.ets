import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Logger } from './Logger';

const TAG: string = 'UserAuthUtil';

export class UserAuthUtil {
  static isFaceAvailable(): boolean {
    try {
      userAuth.getAvailableStatus(userAuth.UserAuthType.FACE, userAuth.AuthTrustLevel.ATL1);
      return true;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.info(TAG, `Face auth unavailable: code=${error.code}`);
      return false;
    }
  }

  static isFingerprintAvailable(): boolean {
    try {
      userAuth.getAvailableStatus(userAuth.UserAuthType.FINGERPRINT, userAuth.AuthTrustLevel.ATL1);
      return true;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.info(TAG, `Fingerprint auth unavailable: code=${error.code}`);
      return false;
    }
  }

  static isPinAuthAvailable(): boolean {
    try {
      userAuth.getAvailableStatus(userAuth.UserAuthType.PIN, userAuth.AuthTrustLevel.ATL1);
      return true;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.info(TAG, `System PIN auth unavailable: code=${error.code}`);
      return false;
    }
  }

  static isAnySystemAuthAvailable(): boolean {
    return UserAuthUtil.isFaceAvailable() ||
      UserAuthUtil.isFingerprintAvailable() ||
      UserAuthUtil.isPinAuthAvailable();
  }

  static authenticate(title: string, onResult: (success: boolean, message: string) => void): void {
    const availableTypes: userAuth.UserAuthType[] = [];
    if (UserAuthUtil.isFaceAvailable()) {
      availableTypes.push(userAuth.UserAuthType.FACE);
    }
    if (UserAuthUtil.isFingerprintAvailable()) {
      availableTypes.push(userAuth.UserAuthType.FINGERPRINT);
    }
    if (UserAuthUtil.isPinAuthAvailable()) {
      availableTypes.push(userAuth.UserAuthType.PIN);
    }

    if (availableTypes.length === 0) {
      onResult(false, '当前设备未启用系统生物识别，请使用支付密码验证');
      return;
    }

    try {
      const challenge: Uint8Array = new Uint8Array([0x48, 0x4D, 0x41, 0x4C, 0x4C, 0x32, 0x30, 0x32]);
      const authParam: userAuth.AuthParam = {
        challenge: challenge,
        authType: availableTypes,
        authTrustLevel: userAuth.AuthTrustLevel.ATL1
      };
      const widgetParam: userAuth.WidgetParam = {
        title: title
      };

      const authInstance: userAuth.UserAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
      const callback: userAuth.IAuthCallback = {
        onResult: (result: userAuth.UserAuthResult): void => {
          try {
            authInstance.off('result', callback);
          } catch (offErr) {
            const offError: BusinessError = offErr as BusinessError;
            Logger.warn(TAG, `UserAuth off('result') warning: code=${offError.code}`);
          }
          if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
            Logger.info(TAG, 'System biometric/PIN authentication succeeded.');
            onResult(true, '身份认证通过');
          } else {
            Logger.warn(TAG, `System authentication failed: result=${result.result}`);
            onResult(false, '系统认证未通过，可切换支付密码完成付款');
          }
        }
      };
      authInstance.on('result', callback);
      authInstance.start();
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `UserAuth invocation error: code=${error.code}, msg=${error.message}`);
      onResult(false, '系统认证不可用，已切换为支付密码验证');
    }
  }
}
