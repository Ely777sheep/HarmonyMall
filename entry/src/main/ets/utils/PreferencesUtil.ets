import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../common/CommonConstants';
import { Logger } from './Logger';

const TAG: string = 'PreferencesUtil';

export class PreferencesUtil {
  private static store: preferences.Preferences | undefined = undefined;

  static async init(context: common.Context): Promise<void> {
    if (PreferencesUtil.store !== undefined) {
      return;
    }
    try {
      const options: preferences.Options = {
        name: CommonConstants.PREFERENCES_NAME
      };
      PreferencesUtil.store = await preferences.getPreferences(context, options);
      Logger.info(TAG, 'Preferences initialized successfully.');
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `Failed to init preferences: code=${error.code}, msg=${error.message}`);
    }
  }

  static async putString(key: string, value: string): Promise<void> {
    if (PreferencesUtil.store === undefined) {
      Logger.warn(TAG, `Store not ready when putting string key=${key}`);
      return;
    }
    try {
      await PreferencesUtil.store.put(key, value);
      await PreferencesUtil.store.flush();
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `putString failed key=${key}: code=${error.code}, msg=${error.message}`);
    }
  }

  static async getString(key: string, defaultVal: string): Promise<string> {
    if (PreferencesUtil.store === undefined) {
      return defaultVal;
    }
    try {
      const value: preferences.ValueType = await PreferencesUtil.store.get(key, defaultVal);
      if (typeof value === 'string') {
        return value;
      }
      return defaultVal;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `getString failed key=${key}: code=${error.code}, msg=${error.message}`);
      return defaultVal;
    }
  }

  static async putBoolean(key: string, value: boolean): Promise<void> {
    if (PreferencesUtil.store === undefined) {
      Logger.warn(TAG, `Store not ready when putting boolean key=${key}`);
      return;
    }
    try {
      await PreferencesUtil.store.put(key, value);
      await PreferencesUtil.store.flush();
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `putBoolean failed key=${key}: code=${error.code}, msg=${error.message}`);
    }
  }

  static async getBoolean(key: string, defaultVal: boolean): Promise<boolean> {
    if (PreferencesUtil.store === undefined) {
      return defaultVal;
    }
    try {
      const value: preferences.ValueType = await PreferencesUtil.store.get(key, defaultVal);
      if (typeof value === 'boolean') {
        return value;
      }
      return defaultVal;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `getBoolean failed key=${key}: code=${error.code}, msg=${error.message}`);
      return defaultVal;
    }
  }

  static async deleteKey(key: string): Promise<void> {
    if (PreferencesUtil.store === undefined) {
      return;
    }
    try {
      await PreferencesUtil.store.delete(key);
      await PreferencesUtil.store.flush();
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `deleteKey failed key=${key}: code=${error.code}, msg=${error.message}`);
    }
  }

  static async clearAll(): Promise<void> {
    if (PreferencesUtil.store === undefined) {
      return;
    }
    try {
      await PreferencesUtil.store.clear();
      await PreferencesUtil.store.flush();
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `clearAll failed: code=${error.code}, msg=${error.message}`);
    }
  }
}
