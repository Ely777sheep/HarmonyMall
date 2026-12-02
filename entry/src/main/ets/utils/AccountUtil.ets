import { appAccount, BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { StoredAccountRecord, UserProfile } from '../model/MallModels';
import { PrefKeys } from '../common/CommonConstants';
import { PreferencesUtil } from './PreferencesUtil';
import { Logger } from './Logger';

const TAG: string = 'AccountUtil';

/**
 * 早期版本落盘的账号记录没有签到字段，读取时统一补齐默认值，避免出现 undefined。
 */
interface LegacyAccountRecord {
  username: string;
  password: string;
  nickname: string;
  email: string;
  phone: string;
  signature: string;
  vipLevel: string;
  points: number;
  balance: number;
  checkInStreak?: number;
  lastCheckInDate?: string;
}

export class AccountUtil {
  private static appContext: common.Context | undefined = undefined;
  private static accountManager: appAccount.AppAccountManager | undefined = undefined;

  static init(context: common.Context): void {
    AccountUtil.appContext = context;
    try {
      AccountUtil.accountManager = appAccount.createAppAccountManager();
      Logger.info(TAG, 'AppAccountManager created successfully.');
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.warn(TAG, `AppAccountManager init fallback: code=${error.code}, msg=${error.message}`);
      AccountUtil.accountManager = undefined;
    }
  }

  private static createDefaultAccounts(): StoredAccountRecord[] {
    const demoAccount: StoredAccountRecord = {
      username: 'harmony_vip',
      password: '123456',
      nickname: '鸿蒙探索者',
      email: 'vip@harmonymall.cn',
      phone: '138****8888',
      signature: '品质生活，鸿蒙智选',
      vipLevel: '黑金会员',
      points: 1680,
      balance: 8888.00,
      checkInStreak: 3,
      lastCheckInDate: ''
    };
    return [demoAccount];
  }

  /**
   * 把账号级签到状态回写到账号列表，避免退出登录后连签天数丢失。
   */
  static async syncCheckInState(
    username: string,
    checkInStreak: number,
    lastCheckInDate: string
  ): Promise<void> {
    const cleanName: string = username.trim();
    if (cleanName.length === 0) {
      return;
    }
    const accounts: StoredAccountRecord[] = await AccountUtil.loadAccounts();
    const updated: StoredAccountRecord[] = [];
    let found: boolean = false;
    for (let i: number = 0; i < accounts.length; i++) {
      const rec: StoredAccountRecord = accounts[i];
      if (rec.username === cleanName) {
        found = true;
        const nextRec: StoredAccountRecord = {
          username: rec.username,
          password: rec.password,
          nickname: rec.nickname,
          email: rec.email,
          phone: rec.phone,
          signature: rec.signature,
          vipLevel: rec.vipLevel,
          points: rec.points,
          balance: rec.balance,
          checkInStreak: checkInStreak,
          lastCheckInDate: lastCheckInDate
        };
        updated.push(nextRec);
      } else {
        updated.push(rec);
      }
    }
    if (found) {
      await AccountUtil.saveAccounts(updated);
    }
  }

  /**
   * 把积分/余额等会变动的资产回写到账号列表。
   * 不回写的话，退出登录再登录会把攒下的积分和充值余额一起丢掉。
   */
  static async syncAccountStats(
    username: string,
    nickname: string,
    points: number,
    balance: number,
    checkInStreak: number,
    lastCheckInDate: string
  ): Promise<void> {
    const cleanName: string = username.trim();
    if (cleanName.length === 0) {
      return;
    }
    const accounts: StoredAccountRecord[] = await AccountUtil.loadAccounts();
    const updated: StoredAccountRecord[] = [];
    let found: boolean = false;
    for (let i: number = 0; i < accounts.length; i++) {
      const rec: StoredAccountRecord = accounts[i];
      if (rec.username === cleanName) {
        found = true;
        const nextRec: StoredAccountRecord = {
          username: rec.username,
          password: rec.password,
          nickname: nickname.trim().length > 0 ? nickname.trim() : rec.nickname,
          email: rec.email,
          phone: rec.phone,
          signature: rec.signature,
          vipLevel: rec.vipLevel,
          points: points,
          balance: balance,
          checkInStreak: checkInStreak,
          lastCheckInDate: lastCheckInDate
        };
        updated.push(nextRec);
      } else {
        updated.push(rec);
      }
    }
    if (found) {
      await AccountUtil.saveAccounts(updated);
    }
  }

  private static normalizeRecords(raw: LegacyAccountRecord[]): StoredAccountRecord[] {
    const result: StoredAccountRecord[] = [];
    for (let i: number = 0; i < raw.length; i++) {
      const rec: LegacyAccountRecord = raw[i];
      result.push({
        username: rec.username,
        password: rec.password,
        nickname: rec.nickname,
        email: rec.email,
        phone: rec.phone,
        signature: rec.signature,
        vipLevel: rec.vipLevel,
        points: rec.points,
        balance: rec.balance,
        checkInStreak: rec.checkInStreak !== undefined && rec.checkInStreak > 0 ? rec.checkInStreak : 0,
        lastCheckInDate: rec.lastCheckInDate !== undefined ? rec.lastCheckInDate : ''
      });
    }
    return result;
  }

  private static async loadAccounts(): Promise<StoredAccountRecord[]> {
    const raw: string = await PreferencesUtil.getString(PrefKeys.ACCOUNTS_MAP, '');
    if (raw.length === 0) {
      const defaults: StoredAccountRecord[] = AccountUtil.createDefaultAccounts();
      await PreferencesUtil.putString(PrefKeys.ACCOUNTS_MAP, JSON.stringify(defaults));
      return defaults;
    }
    try {
      const parsed: LegacyAccountRecord[] = JSON.parse(raw) as LegacyAccountRecord[];
      if (Array.isArray(parsed) && parsed.length > 0) {
        return AccountUtil.normalizeRecords(parsed);
      }
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      Logger.error(TAG, `Failed to parse accounts list: ${error.message}`);
    }
    return AccountUtil.createDefaultAccounts();
  }

  private static async saveAccounts(accounts: StoredAccountRecord[]): Promise<void> {
    await PreferencesUtil.putString(PrefKeys.ACCOUNTS_MAP, JSON.stringify(accounts));
  }

  static async getAllAccounts(): Promise<StoredAccountRecord[]> {
    return await AccountUtil.loadAccounts();
  }

  static async registerAccount(
    username: string,
    password: string,
    email: string,
    signature: string
  ): Promise<boolean> {
    const cleanName: string = username.trim();
    const cleanPass: string = password.trim();
    if (cleanName.length === 0 || cleanPass.length < 4) {
      return false;
    }

    const accounts: StoredAccountRecord[] = await AccountUtil.loadAccounts();
    for (let i: number = 0; i < accounts.length; i++) {
      if (accounts[i].username === cleanName) {
        return false;
      }
    }

    // Attempt native HarmonyOS AppAccount registration (gracefully tolerated on simulator)
    if (AccountUtil.accountManager !== undefined) {
      try {
        await AccountUtil.accountManager.createAccount(cleanName);
        await AccountUtil.accountManager.setCredential(cleanName, 'password', cleanPass);
        await AccountUtil.accountManager.setCustomData(cleanName, 'email', email);
        await AccountUtil.accountManager.setCustomData(cleanName, 'signature', signature);
        Logger.info(TAG, `AppAccount registered: ${cleanName}`);
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `AppAccount register fallback for ${cleanName}: code=${error.code}, msg=${error.message}`);
      }
    }

    const newRecord: StoredAccountRecord = {
      username: cleanName,
      password: cleanPass,
      nickname: cleanName,
      email: email.length > 0 ? email : `${cleanName}@harmonymall.cn`,
      phone: '139****6666',
      signature: signature.length > 0 ? signature : '热爱生活，乐享鸿蒙优品',
      vipLevel: '黄金会员',
      points: 200,
      balance: 2000.00,
      checkInStreak: 0,
      lastCheckInDate: ''
    };

    const nextAccounts: StoredAccountRecord[] = accounts.slice();
    nextAccounts.push(newRecord);
    await AccountUtil.saveAccounts(nextAccounts);
    return true;
  }

  static async loginAccount(username: string, password: string): Promise<UserProfile | undefined> {
    const cleanName: string = username.trim();
    const cleanPass: string = password.trim();
    if (cleanName.length === 0 || cleanPass.length === 0) {
      return undefined;
    }

    const accounts: StoredAccountRecord[] = await AccountUtil.loadAccounts();
    for (let i: number = 0; i < accounts.length; i++) {
      const record: StoredAccountRecord = accounts[i];
      if (record.username === cleanName && record.password === cleanPass) {
        const profile: UserProfile = {
          isLoggedIn: true,
          username: record.username,
          nickname: record.nickname,
          email: record.email,
          phone: record.phone,
          signature: record.signature,
          vipLevel: record.vipLevel,
          points: record.points,
          balance: record.balance,
          checkInStreak: record.checkInStreak,
          lastCheckInDate: record.lastCheckInDate
        };
        Logger.info(TAG, `Account login succeeded: ${cleanName}`);
        return profile;
      }
    }

    // Secondary verification via native AppAccount credential if registered directly
    if (AccountUtil.accountManager !== undefined) {
      try {
        const storedCred: string = await AccountUtil.accountManager.getCredential(cleanName, 'password');
        if (storedCred === cleanPass) {
          const email: string = await AccountUtil.accountManager.getCustomData(cleanName, 'email');
          const sig: string = await AccountUtil.accountManager.getCustomData(cleanName, 'signature');
          const profile: UserProfile = {
            isLoggedIn: true,
            username: cleanName,
            nickname: cleanName,
            email: email.length > 0 ? email : `${cleanName}@harmonymall.cn`,
            phone: '138****0000',
            signature: sig.length > 0 ? sig : '品质生活，鸿蒙智选',
            vipLevel: '黄金会员',
            points: 500,
            balance: 3000.00,
            checkInStreak: 1,
            lastCheckInDate: ''
          };
          return profile;
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `AppAccount credential check skipped: code=${error.code}`);
      }
    }

    return undefined;
  }

  static async updateAccountInfo(
    username: string,
    nickname: string,
    email: string,
    signature: string
  ): Promise<boolean> {
    const cleanName: string = username.trim();
    if (cleanName.length === 0) {
      return false;
    }

    if (AccountUtil.accountManager !== undefined) {
      try {
        await AccountUtil.accountManager.setCustomData(cleanName, 'email', email);
        await AccountUtil.accountManager.setCustomData(cleanName, 'signature', signature);
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `AppAccount update fallback: code=${error.code}`);
      }
    }

    const accounts: StoredAccountRecord[] = await AccountUtil.loadAccounts();
    const updated: StoredAccountRecord[] = [];
    let found: boolean = false;
    for (let i: number = 0; i < accounts.length; i++) {
      const rec: StoredAccountRecord = accounts[i];
      if (rec.username === cleanName) {
        found = true;
        const nextRec: StoredAccountRecord = {
          username: rec.username,
          password: rec.password,
          nickname: nickname.trim().length > 0 ? nickname.trim() : rec.nickname,
          email: email.trim(),
          phone: rec.phone,
          signature: signature.trim(),
          vipLevel: rec.vipLevel,
          points: rec.points,
          balance: rec.balance,
          checkInStreak: rec.checkInStreak,
          lastCheckInDate: rec.lastCheckInDate
        };
        updated.push(nextRec);
      } else {
        updated.push(rec);
      }
    }

    if (found) {
      await AccountUtil.saveAccounts(updated);
    }
    return found;
  }

  static async deleteAccount(username: string): Promise<boolean> {
    const cleanName: string = username.trim();
    if (cleanName.length === 0) {
      return false;
    }

    if (AccountUtil.accountManager !== undefined) {
      try {
        await AccountUtil.accountManager.removeAccount(cleanName);
        Logger.info(TAG, `AppAccount removed: ${cleanName}`);
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `AppAccount remove fallback: code=${error.code}`);
      }
    }

    const accounts: StoredAccountRecord[] = await AccountUtil.loadAccounts();
    const remaining: StoredAccountRecord[] = [];
    let removed: boolean = false;
    for (let i: number = 0; i < accounts.length; i++) {
      if (accounts[i].username === cleanName) {
        removed = true;
      } else {
        remaining.push(accounts[i]);
      }
    }

    await AccountUtil.saveAccounts(remaining);
    return removed;
  }

  static isInitialized(): boolean {
    return AccountUtil.appContext !== undefined;
  }
}
