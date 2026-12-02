import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  AccountRouteParams,
  StoredAccountRecord,
  ThemeId,
  ThemePalette,
  UserProfile
} from '../model/MallModels';
import { CommonConstants, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { createDefaultUserProfile } from '../viewmodel/InitialData';
import { AccountUtil } from '../utils/AccountUtil';
import { Logger } from '../utils/Logger';

const TAG: string = 'AccountPage';

@Entry
@Component
struct AccountPage {
  @StorageProp(StorageKeys.USER_PROFILE) userProfile: UserProfile = createDefaultUserProfile();
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;

  // 'profile' | 'edit' | 'login' | 'register'
  @State viewMode: string = 'profile';

  // Login form state
  @State loginUsername: string = '';
  @State loginPassword: string = '';
  @State showLoginPwd: boolean = false;

  // Register form state
  @State regUsername: string = '';
  @State regEmail: string = '';
  @State regSignature: string = '';
  @State regPassword: string = '';
  @State regConfirmPassword: string = '';
  @State showRegPwd: boolean = false;
  @State showRegConfirmPwd: boolean = false;
  @State formError: string = '';

  // Edit profile form state
  @State editNickname: string = '';
  @State editEmail: string = '';
  @State editSignature: string = '';

  // Account Switcher & Delete Confirm modals
  @State showAccountPicker: boolean = false;
  @State registeredAccounts: StoredAccountRecord[] = [];
  @State showDeleteConfirm: boolean = false;
  @State showLogoutConfirm: boolean = false;

  aboutToAppear(): void {
    const params: AccountRouteParams | undefined = router.getParams() as AccountRouteParams | undefined;
    if (params !== undefined && params !== null && params.initialMode !== undefined) {
      const requested: string = params.initialMode;
      if (requested === 'login' || requested === 'register') {
        this.viewMode = requested;
      } else if (requested === 'profile') {
        this.viewMode = this.userProfile.isLoggedIn ? 'profile' : 'login';
      } else {
        this.viewMode = this.userProfile.isLoggedIn ? 'profile' : 'login';
      }
    } else {
      this.viewMode = this.userProfile.isLoggedIn ? 'profile' : 'login';
    }
    this.loadRegisteredAccounts();
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private loadRegisteredAccounts(): void {
    AccountUtil.getAllAccounts().then((list: StoredAccountRecord[]): void => {
      this.registeredAccounts = list;
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to load accounts: ${err.message}`);
    });
  }

  private createGuestProfile(): UserProfile {
    const guest: UserProfile = {
      isLoggedIn: false,
      username: '',
      nickname: '未登录游客',
      email: '',
      phone: '',
      signature: '登录同步个人资产与订单',
      vipLevel: '普通用户',
      points: 0,
      balance: 0,
      checkInStreak: 0,
      lastCheckInDate: ''
    };
    return guest;
  }

  private fillDemoCredentials(): void {
    this.loginUsername = 'harmony_vip';
    this.loginPassword = '123456';
    this.formError = '';
    promptAction.showToast({ message: '已填充测试账号 harmony_vip', duration: 1500 });
  }

  private handleLogin(): void {
    const name: string = this.loginUsername.trim();
    const pwd: string = this.loginPassword.trim();
    if (name.length === 0) {
      this.formError = '请输入用户名';
      promptAction.showToast({ message: '请输入用户名', duration: 1600 });
      return;
    }
    if (pwd.length === 0) {
      this.formError = '请输入登录密码';
      promptAction.showToast({ message: '请输入登录密码', duration: 1600 });
      return;
    }
    this.formError = '';
    AccountUtil.loginAccount(name, pwd).then((profile: UserProfile | undefined): void => {
      if (profile !== undefined) {
        MallStore.updateUserProfile(profile);
        this.viewMode = 'profile';
        this.loginPassword = '';
        this.loadRegisteredAccounts();
        promptAction.showToast({ message: `欢迎回来，${profile.nickname}`, duration: 1800 });
      } else {
        this.formError = '用户名或密码错误，请核对后重试';
        promptAction.showToast({ message: '用户名或密码错误', duration: 1800 });
      }
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Login failed: ${err.message}`);
      promptAction.showToast({ message: '登录异常，请稍后重试', duration: 1800 });
    });
  }

  private handleRegister(): void {
    const name: string = this.regUsername.trim();
    const email: string = this.regEmail.trim();
    const sig: string = this.regSignature.trim();
    const pwd: string = this.regPassword.trim();
    const confirmPwd: string = this.regConfirmPassword.trim();

    if (name.length < 3 || name.length > 15) {
      this.formError = '用户名长度须为 3-15 位字符';
      promptAction.showToast({ message: this.formError, duration: 1800 });
      return;
    }
    if (email.length > 0 && (email.indexOf('@') < 1 || email.indexOf('.') < 0)) {
      this.formError = '请输入正确的邮箱格式（如 user@harmonymall.cn）';
      promptAction.showToast({ message: this.formError, duration: 1800 });
      return;
    }
    if (pwd.length < 6 || pwd.length > 18) {
      this.formError = '密码长度须为 6-18 位字符';
      promptAction.showToast({ message: this.formError, duration: 1800 });
      return;
    }
    if (pwd !== confirmPwd) {
      this.formError = '两次输入的密码不一致';
      promptAction.showToast({ message: this.formError, duration: 1800 });
      return;
    }

    this.formError = '';
    AccountUtil.registerAccount(name, pwd, email, sig).then((ok: boolean): void => {
      if (ok) {
        this.loginUsername = name;
        this.loginPassword = '';
        this.regUsername = '';
        this.regEmail = '';
        this.regSignature = '';
        this.regPassword = '';
        this.regConfirmPassword = '';
        this.loadRegisteredAccounts();
        this.viewMode = 'login';
        promptAction.showToast({ message: '注册成功！请使用新账号登录', duration: 2000 });
      } else {
        this.formError = '该用户名已被注册，请更换其他用户名';
        promptAction.showToast({ message: this.formError, duration: 1800 });
      }
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Register failed: ${err.message}`);
      promptAction.showToast({ message: '注册异常，请重试', duration: 1800 });
    });
  }

  private enterEditMode(): void {
    this.editNickname = this.userProfile.nickname;
    this.editEmail = this.userProfile.email;
    this.editSignature = this.userProfile.signature;
    this.formError = '';
    this.viewMode = 'edit';
  }

  private handleSaveProfile(): void {
    const cleanNick: string = this.editNickname.trim();
    const cleanEmail: string = this.editEmail.trim();
    const cleanSig: string = this.editSignature.trim();

    if (cleanNick.length === 0) {
      this.formError = '昵称不能为空';
      promptAction.showToast({ message: '昵称不能为空', duration: 1600 });
      return;
    }
    if (cleanEmail.length > 0 && (cleanEmail.indexOf('@') < 1 || cleanEmail.indexOf('.') < 0)) {
      this.formError = '请输入合法的邮箱地址';
      promptAction.showToast({ message: '请输入合法的邮箱地址', duration: 1600 });
      return;
    }

    const updatedProfile: UserProfile = {
      isLoggedIn: this.userProfile.isLoggedIn,
      username: this.userProfile.username,
      nickname: cleanNick,
      email: cleanEmail.length > 0 ? cleanEmail : this.userProfile.email,
      phone: this.userProfile.phone,
      signature: cleanSig.length > 0 ? cleanSig : '品质生活，鸿蒙智选',
      vipLevel: this.userProfile.vipLevel,
      points: this.userProfile.points,
      balance: this.userProfile.balance,
      checkInStreak: this.userProfile.checkInStreak,
      lastCheckInDate: this.userProfile.lastCheckInDate
    };

    AccountUtil.updateAccountInfo(
      this.userProfile.username,
      updatedProfile.nickname,
      updatedProfile.email,
      updatedProfile.signature
    ).then((_ok: boolean): void => {
      MallStore.updateUserProfile(updatedProfile);
      this.loadRegisteredAccounts();
      this.viewMode = 'profile';
      promptAction.showToast({ message: '个人资料已更新并同步至系统账号', duration: 1800 });
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Update account info failed: ${err.message}`);
      MallStore.updateUserProfile(updatedProfile);
      this.viewMode = 'profile';
      promptAction.showToast({ message: '个人资料已更新', duration: 1800 });
    });
  }

  private handleSwitchToAccount(account: StoredAccountRecord): void {
    AccountUtil.loginAccount(account.username, account.password).then((profile: UserProfile | undefined): void => {
      this.showAccountPicker = false;
      if (profile !== undefined) {
        MallStore.updateUserProfile(profile);
        this.viewMode = 'profile';
        promptAction.showToast({ message: `已切换至账号 ${profile.nickname}`, duration: 1800 });
      }
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Switch account failed: ${err.message}`);
    });
  }

  private handleLogout(): void {
    MallStore.updateUserProfile(this.createGuestProfile());
    this.viewMode = 'login';
    this.loginPassword = '';
    promptAction.showToast({ message: '已退出当前账号', duration: 1800 });
  }

  private handleDeleteAccountConfirmed(): void {
    const targetUsername: string = this.userProfile.username;
    this.showDeleteConfirm = false;
    AccountUtil.deleteAccount(targetUsername).then((_removed: boolean): void => {
      MallStore.updateUserProfile(this.createGuestProfile());
      this.loadRegisteredAccounts();
      this.viewMode = 'login';
      promptAction.showToast({ message: `账号 ${targetUsername} 已注销删除`, duration: 2000 });
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Delete account failed: ${err.message}`);
      promptAction.showToast({ message: '注销账号失败，请重试', duration: 1800 });
    });
  }

  private getPageTitle(): string {
    if (this.viewMode === 'edit') {
      return '修改个人资料';
    }
    if (this.viewMode === 'login') {
      return '账号登录';
    }
    if (this.viewMode === 'register') {
      return '注册新账号';
    }
    return '账号与会员信息';
  }

  @Builder
  buildHeader() {
    Row() {
      Row() {
        Image(resolveMedia('ic_back'))
          .width(22)
          .height(22)
          .fillColor(this.getTheme().headerTextColor)
      }
      .width(36)
      .height(36)
      .justifyContent(FlexAlign.Center)
      .onClick((): void => {
        if (this.viewMode === 'edit') {
          this.viewMode = 'profile';
        } else {
          router.back();
        }
      })

      Text(this.getPageTitle())
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 8 })

      Blank()

      Text(this.userProfile.isLoggedIn ? '已登录' : '未登录')
        .fontSize(11)
        .fontColor(this.getTheme().headerTextColor)
        .backgroundColor('#28FFFFFF')
        .padding({ left: 10, right: 10, top: 4, bottom: 4 })
        .borderRadius(12)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 10, right: 14 })
    .backgroundColor(this.getTheme().headerBgColor)
  }

  @Builder
  buildProfileView() {
    Column({ space: 12 }) {
      // Hero card
      Row({ space: 14 }) {
        Image(resolveMedia('avatar_default'))
          .width(64)
          .height(64)
          .borderRadius(32)
          .border({ width: 2, color: this.getTheme().primaryLightColor })

        Column({ space: 6 }) {
          Row({ space: 8 }) {
            Text(this.userProfile.nickname)
              .fontSize(19)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Text(this.userProfile.vipLevel)
              .fontSize(11)
              .fontColor('#3D2600')
              .backgroundColor('#F8DCA0')
              .padding({ left: 8, right: 8, top: 2, bottom: 2 })
              .borderRadius(10)
          }

          Text(`AppAccount 账号：${this.userProfile.username}`)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)

          Text(this.userProfile.signature)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_MUTED)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding(16)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)

      // Detail list card (directly bound to this.userProfile & this.themeId)
      Column() {
        Row() {
          Text('所属应用').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(CommonConstants.APP_NAME).fontSize(14).fontWeight(FontWeight.Medium).fontColor(CommonConstants.TEXT_PRIMARY)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
        Divider().color(CommonConstants.DIVIDER_COLOR)

        Row() {
          Text('用户名').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(this.userProfile.username).fontSize(14).fontWeight(FontWeight.Medium).fontColor(CommonConstants.TEXT_PRIMARY)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
        Divider().color(CommonConstants.DIVIDER_COLOR)

        Row() {
          Text('用户昵称').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(this.userProfile.nickname).fontSize(14).fontWeight(FontWeight.Medium).fontColor(CommonConstants.TEXT_PRIMARY)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
        Divider().color(CommonConstants.DIVIDER_COLOR)

        Row() {
          Text('绑定邮箱').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(this.userProfile.email)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: '65%' })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
        Divider().color(CommonConstants.DIVIDER_COLOR)

        Row() {
          Text('个性签名').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(this.userProfile.signature)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: '65%' })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
        Divider().color(CommonConstants.DIVIDER_COLOR)

        Row() {
          Text('会员等级').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(this.userProfile.vipLevel).fontSize(14).fontWeight(FontWeight.Medium).fontColor('#B4760B')
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
        Divider().color(CommonConstants.DIVIDER_COLOR)

        Row() {
          Text('当前积分').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(`${this.userProfile.points} 积分`).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.getTheme().primaryColor)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
        Divider().color(CommonConstants.DIVIDER_COLOR)

        Row() {
          Text('账户余额').fontSize(14).fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(`¥${this.userProfile.balance.toFixed(2)}`).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.getTheme().priceColor)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 12, bottom: 12 })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 16, right: 16, top: 4, bottom: 4 })
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)

      // Action buttons
      Column({ space: 10 }) {
        Button('修改资料')
          .width(CommonConstants.FULL_PERCENT)
          .height(44)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .borderRadius(22)
          .onClick((): void => {
            this.enterEditMode();
          })

        Button('切换账号')
          .width(CommonConstants.FULL_PERCENT)
          .height(44)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getTheme().primaryColor)
          .backgroundColor(this.getTheme().primaryLightColor)
          .borderRadius(22)
          .onClick((): void => {
            this.loadRegisteredAccounts();
            this.showAccountPicker = true;
          })

        Row({ space: 10 }) {
          Button('退出登录')
            .layoutWeight(1)
            .height(42)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .border({ width: 1, color: CommonConstants.DIVIDER_COLOR })
            .borderRadius(21)
            .onClick((): void => {
              this.showLogoutConfirm = true;
            })

          Button('删除账号')
            .layoutWeight(1)
            .height(42)
            .fontSize(14)
            .fontColor(CommonConstants.DANGER_COLOR)
            .backgroundColor('#FFF5F5')
            .border({ width: 1, color: '#FECACA' })
            .borderRadius(21)
            .onClick((): void => {
              this.showDeleteConfirm = true;
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ top: 4 })
    }
    .width(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildEditProfileView() {
    Column({ space: 14 }) {
      Column({ space: 12 }) {
        Text('编辑账号信息')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .width(CommonConstants.FULL_PERCENT)

        Column({ space: 6 }) {
          Text('账号用户名（不可修改）')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Text(this.userProfile.username)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_MUTED)
            .width(CommonConstants.FULL_PERCENT)
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(8)
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        Column({ space: 6 }) {
          Text('用户昵称 *')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          TextInput({ text: this.editNickname, placeholder: '请输入用户昵称' })
            .height(44)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(8)
            .onChange((val: string): void => {
              this.editNickname = val;
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        Column({ space: 6 }) {
          Text('绑定邮箱')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          TextInput({ text: this.editEmail, placeholder: '请输入绑定邮箱' })
            .height(44)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(8)
            .onChange((val: string): void => {
              this.editEmail = val;
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        Column({ space: 6 }) {
          Text('个性签名')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          TextInput({ text: this.editSignature, placeholder: '介绍一下自己吧' })
            .height(44)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(8)
            .onChange((val: string): void => {
              this.editSignature = val;
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        if (this.formError.length > 0) {
          Text(this.formError)
            .fontSize(12)
            .fontColor(CommonConstants.DANGER_COLOR)
            .width(CommonConstants.FULL_PERCENT)
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding(16)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)

      Row({ space: 12 }) {
        Button('取消')
          .layoutWeight(1)
          .height(44)
          .fontSize(15)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .backgroundColor(CommonConstants.CARD_BG_COLOR)
          .borderRadius(22)
          .onClick((): void => {
            this.viewMode = 'profile';
          })

        Button('保存资料')
          .layoutWeight(2)
          .height(44)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .borderRadius(22)
          .onClick((): void => {
            this.handleSaveProfile();
          })
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildLoginView() {
    Column({ space: 14 }) {
      // Brand block
      Column({ space: 8 }) {
        Image(resolveMedia('app_icon'))
          .width(64)
          .height(64)
          .borderRadius(16)
        Text(CommonConstants.APP_NAME)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Text('HarmonyOS AppAccount 应用账号安全登录')
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ top: 12, bottom: 8 })

      // Login form card
      Column({ space: 12 }) {
        Column({ space: 6 }) {
          Text('用户名')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          TextInput({ text: this.loginUsername, placeholder: '请输入用户名（如 harmony_vip）' })
            .height(46)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(10)
            .onChange((val: string): void => {
              this.loginUsername = val;
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        Column({ space: 6 }) {
          Text('登录密码')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Row({ space: 8 }) {
            TextInput({ text: this.loginPassword, placeholder: '请输入登录密码' })
              .type(this.showLoginPwd ? InputType.Normal : InputType.Password)
              .layoutWeight(1)
              .height(46)
              .backgroundColor(CommonConstants.PAGE_BG_COLOR)
              .borderRadius(10)
              .onChange((val: string): void => {
                this.loginPassword = val;
              })

            Text(this.showLoginPwd ? '隐藏' : '显示')
              .fontSize(12)
              .fontColor(this.getTheme().primaryColor)
              .padding({ left: 10, right: 10, top: 10, bottom: 10 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(10)
              .onClick((): void => {
                this.showLoginPwd = !this.showLoginPwd;
              })
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        if (this.formError.length > 0) {
          Text(this.formError)
            .fontSize(12)
            .fontColor(CommonConstants.DANGER_COLOR)
            .width(CommonConstants.FULL_PERCENT)
        }

        // Demo account helper banner
        Row() {
          Column({ space: 2 }) {
            Text('测试账号: harmony_vip / 123456')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.getTheme().primaryColor)
            Text('支持本地 AppAccount 与 Preferences 双重验证')
              .fontSize(10)
              .fontColor(CommonConstants.TEXT_SECONDARY)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('一键填充测试账号')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .borderRadius(14)
            .onClick((): void => {
              this.fillDemoCredentials();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding(10)
        .backgroundColor(this.getTheme().primaryLightColor)
        .borderRadius(10)

        Button('登录')
          .width(CommonConstants.FULL_PERCENT)
          .height(46)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .borderRadius(23)
          .margin({ top: 4 })
          .onClick((): void => {
            this.handleLogin();
          })

        Button('去注册')
          .width(CommonConstants.FULL_PERCENT)
          .height(44)
          .fontSize(15)
          .fontColor(this.getTheme().primaryColor)
          .backgroundColor(CommonConstants.CARD_BG_COLOR)
          .border({ width: 1.2, color: this.getTheme().primaryColor })
          .borderRadius(22)
          .onClick((): void => {
            this.formError = '';
            this.viewMode = 'register';
          })

        if (this.registeredAccounts.length > 0) {
          Text(`已注册 ${this.registeredAccounts.length} 个本地账号 · 点击快速选择`)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .padding({ top: 6, bottom: 2 })
            .onClick((): void => {
              this.loadRegisteredAccounts();
              this.showAccountPicker = true;
            })
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding(16)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)
    }
    .width(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildRegisterView() {
    Column({ space: 14 }) {
      Column({ space: 12 }) {
        Text('创建鸿蒙优品商城账号')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .width(CommonConstants.FULL_PERCENT)

        Text('新用户注册即赠 200 会员积分与 ¥2000 体验余额')
          .fontSize(12)
          .fontColor(this.getTheme().primaryColor)
          .width(CommonConstants.FULL_PERCENT)

        // Username
        Column({ space: 4 }) {
          Text('用户名 *必填（3-15位字符）')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          TextInput({ text: this.regUsername, placeholder: '请输入用户名' })
            .height(44)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(8)
            .onChange((val: string): void => {
              this.regUsername = val;
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        // Email
        Column({ space: 4 }) {
          Text('电子邮箱（选填）')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          TextInput({ text: this.regEmail, placeholder: '例如：member@harmonymall.cn' })
            .height(44)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(8)
            .onChange((val: string): void => {
              this.regEmail = val;
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        // Signature
        Column({ space: 4 }) {
          Text('个性签名（选填）')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          TextInput({ text: this.regSignature, placeholder: '一句话介绍您的购物品味' })
            .height(44)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(8)
            .onChange((val: string): void => {
              this.regSignature = val;
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        // Password
        Column({ space: 4 }) {
          Text('登录密码 *必填（6-18位字符）')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Row({ space: 8 }) {
            TextInput({ text: this.regPassword, placeholder: '请设置 6-18 位登录密码' })
              .type(this.showRegPwd ? InputType.Normal : InputType.Password)
              .layoutWeight(1)
              .height(44)
              .backgroundColor(CommonConstants.PAGE_BG_COLOR)
              .borderRadius(8)
              .onChange((val: string): void => {
                this.regPassword = val;
              })

            Text(this.showRegPwd ? '隐藏' : '显示')
              .fontSize(12)
              .fontColor(this.getTheme().primaryColor)
              .padding({ left: 10, right: 10, top: 10, bottom: 10 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(8)
              .onClick((): void => {
                this.showRegPwd = !this.showRegPwd;
              })
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        // Confirm Password
        Column({ space: 4 }) {
          Text('确认密码 *必填')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Row({ space: 8 }) {
            TextInput({ text: this.regConfirmPassword, placeholder: '请再次输入登录密码' })
              .type(this.showRegConfirmPwd ? InputType.Normal : InputType.Password)
              .layoutWeight(1)
              .height(44)
              .backgroundColor(CommonConstants.PAGE_BG_COLOR)
              .borderRadius(8)
              .onChange((val: string): void => {
                this.regConfirmPassword = val;
              })

            Text(this.showRegConfirmPwd ? '隐藏' : '显示')
              .fontSize(12)
              .fontColor(this.getTheme().primaryColor)
              .padding({ left: 10, right: 10, top: 10, bottom: 10 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(8)
              .onClick((): void => {
                this.showRegConfirmPwd = !this.showRegConfirmPwd;
              })
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .alignItems(HorizontalAlign.Start)
        .width(CommonConstants.FULL_PERCENT)

        if (this.formError.length > 0) {
          Text(this.formError)
            .fontSize(12)
            .fontColor(CommonConstants.DANGER_COLOR)
            .width(CommonConstants.FULL_PERCENT)
        }

        Button('立即注册')
          .width(CommonConstants.FULL_PERCENT)
          .height(46)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .borderRadius(23)
          .margin({ top: 6 })
          .onClick((): void => {
            this.handleRegister();
          })

        Text('已有账号？返回登录')
          .fontSize(13)
          .fontColor(this.getTheme().primaryColor)
          .padding({ top: 6, bottom: 4 })
          .onClick((): void => {
            this.formError = '';
            this.viewMode = 'login';
          })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding(16)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)
    }
    .width(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildAccountPickerModal() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showAccountPicker = false;
        })

      Column({ space: 12 }) {
        Row() {
          Text('选择或切换已注册账号')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Blank()
          Text('✕')
            .fontSize(16)
            .fontColor(CommonConstants.TEXT_MUTED)
            .padding(4)
            .onClick((): void => {
              this.showAccountPicker = false;
            })
        }
        .width(CommonConstants.FULL_PERCENT)

        if (this.registeredAccounts.length === 0) {
          Text('暂无已保存账号，请注册新账号')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_MUTED)
            .padding({ top: 18, bottom: 18 })
        } else {
          Column({ space: 8 }) {
            ForEach(this.registeredAccounts, (acc: StoredAccountRecord) => {
              Row({ space: 12 }) {
                Image(resolveMedia('avatar_default'))
                  .width(42)
                  .height(42)
                  .borderRadius(21)

                Column({ space: 2 }) {
                  Row({ space: 6 }) {
                    Text(acc.nickname)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(CommonConstants.TEXT_PRIMARY)
                    Text(acc.vipLevel)
                      .fontSize(10)
                      .fontColor('#3D2600')
                      .backgroundColor('#F8DCA0')
                      .padding({ left: 6, right: 6, top: 1, bottom: 1 })
                      .borderRadius(8)
                  }
                  Text(`@${acc.username} · ${acc.email}`)
                    .fontSize(11)
                    .fontColor(CommonConstants.TEXT_SECONDARY)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                if (this.userProfile.isLoggedIn && this.userProfile.username === acc.username) {
                  Text('当前使用')
                    .fontSize(11)
                    .fontColor(this.getTheme().primaryColor)
                    .backgroundColor(this.getTheme().primaryLightColor)
                    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                    .borderRadius(10)
                } else {
                  Text('切换')
                    .fontSize(12)
                    .fontColor('#FFFFFF')
                    .backgroundColor(this.getTheme().primaryColor)
                    .padding({ left: 12, right: 12, top: 5, bottom: 5 })
                    .borderRadius(12)
                }
              }
              .width(CommonConstants.FULL_PERCENT)
              .padding(10)
              .backgroundColor(CommonConstants.PAGE_BG_COLOR)
              .borderRadius(10)
              .onClick((): void => {
                this.handleSwitchToAccount(acc);
              })
            }, (acc: StoredAccountRecord): string => acc.username)
          }
          .width(CommonConstants.FULL_PERCENT)
        }

        Row({ space: 10 }) {
          Button('密码登录其他账号')
            .layoutWeight(1)
            .height(40)
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.showAccountPicker = false;
              this.formError = '';
              this.viewMode = 'login';
            })

          Button('注册新账号')
            .layoutWeight(1)
            .height(40)
            .fontSize(13)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius(20)
            .onClick((): void => {
              this.showAccountPicker = false;
              this.formError = '';
              this.viewMode = 'register';
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .margin({ top: 4 })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 16, right: 16, top: 16, bottom: 24 })
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 18, topRight: 18 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildDeleteConfirmModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showDeleteConfirm = false;
        })

      Column({ space: 14 }) {
        Text('确认删除账号？')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text(`删除账号「${this.userProfile.username}」将同时移除 AppAccount 与本地登录凭证，此操作不可撤销。`)
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .lineHeight(20)
          .textAlign(TextAlign.Center)

        Row({ space: 10 }) {
          Button('取消')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.showDeleteConfirm = false;
            })

          Button('确认删除')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(CommonConstants.DANGER_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.handleDeleteAccountConfirmed();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width('84%')
      .padding(20)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildLogoutConfirmModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showLogoutConfirm = false;
        })

      Column({ space: 14 }) {
        Text('确认退出登录？')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text(`退出后将以游客身份浏览，购物车与订单数据仍保留在本机，重新登录「${this.userProfile.nickname}」即可恢复。`)
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .lineHeight(20)
          .textAlign(TextAlign.Center)

        Row({ space: 10 }) {
          Button('取消')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.showLogoutConfirm = false;
            })

          Button('确认退出')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius(20)
            .onClick((): void => {
              this.showLogoutConfirm = false;
              this.handleLogout();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width('84%')
      .padding(20)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        this.buildHeader()

        Scroll() {
          Column() {
            if (this.viewMode === 'profile' && this.userProfile.isLoggedIn) {
              this.buildProfileView()
            } else if (this.viewMode === 'edit' && this.userProfile.isLoggedIn) {
              this.buildEditProfileView()
            } else if (this.viewMode === 'register') {
              this.buildRegisterView()
            } else {
              this.buildLoginView()
            }
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding(12)
        }
        .layoutWeight(1)
        .width(CommonConstants.FULL_PERCENT)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      if (this.showAccountPicker) {
        this.buildAccountPickerModal()
      }

      if (this.showDeleteConfirm) {
        this.buildDeleteConfirmModal()
      }

      if (this.showLogoutConfirm) {
        this.buildLogoutConfirmModal()
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
