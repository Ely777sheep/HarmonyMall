import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { Logger } from '../utils/Logger';

const TAG: string = 'SettingsPage';

@Entry
@Component
struct SettingsPage {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.PRIVACY_MODE) privacyMode: boolean = false;
  @StorageProp(StorageKeys.BIOMETRIC_PAY_ENABLED) biometricPayEnabled: boolean = true;
  @StorageProp(StorageKeys.PAYMENT_PIN) paymentPin: string = CommonConstants.DEFAULT_PAYMENT_PIN;

  @State showPinModal: boolean = false;
  @State oldPinInput: string = '';
  @State newPinInput: string = '';
  @State confirmPinInput: string = '';
  @State pinError: string = '';
  @State showResetConfirm: boolean = false;

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private handleSelectTheme(palette: ThemePalette): void {
    if (palette.id === this.themeId) {
      promptAction.showToast({ message: `当前已是「${palette.name}」主题`, duration: 1400 });
      return;
    }
    ThemeManager.setTheme(palette.id).then((): void => {
      promptAction.showToast({
        message: `已切换为「${palette.name}」并持久化保存`,
        duration: 1800
      });
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to persist theme: ${err.message}`);
    });
  }

  private handlePrivacyToggle(isOn: boolean): void {
    if (isOn === this.privacyMode) {
      return;
    }
    MallStore.setPrivacyMode(isOn).then((appliedByWindow: boolean): void => {
      if (appliedByWindow) {
        promptAction.showToast({
          message: isOn ? '已开启防截屏隐私保护（系统窗口已生效）' : '已关闭防截屏隐私保护',
          duration: 2000
        });
      } else {
        promptAction.showToast({
          message: isOn
            ? '隐私防截屏偏好已开启（模拟器暂不支持窗口级拦截，真机自动生效）'
            : '隐私防截屏偏好已关闭',
          duration: 2200
        });
      }
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to set privacy mode: ${err.message}`);
      promptAction.showToast({ message: '隐私模式设置失败', duration: 1800 });
    });
  }

  private handleBiometricToggle(isOn: boolean): void {
    if (isOn === this.biometricPayEnabled) {
      return;
    }
    MallStore.setBiometricPayEnabled(isOn);
    promptAction.showToast({
      message: isOn ? '已开启生物识别快捷支付' : '已关闭生物识别，将使用6位支付密码验证',
      duration: 1800
    });
  }

  private isSixDigits(value: string): boolean {
    if (value.length !== 6) {
      return false;
    }
    for (let i: number = 0; i < value.length; i++) {
      const ch: string = value.charAt(i);
      if (ch < '0' || ch > '9') {
        return false;
      }
    }
    return true;
  }

  private openPinModal(): void {
    this.oldPinInput = '';
    this.newPinInput = '';
    this.confirmPinInput = '';
    this.pinError = '';
    this.showPinModal = true;
  }

  private handleSaveNewPin(): void {
    const cleanOld: string = this.oldPinInput.trim();
    const cleanNew: string = this.newPinInput.trim();
    const cleanConfirm: string = this.confirmPinInput.trim();

    if (cleanOld !== this.paymentPin) {
      this.pinError = '原支付密码不正确（默认演示密码为 123456）';
      return;
    }
    if (!this.isSixDigits(cleanNew)) {
      this.pinError = '新支付密码必须为 6 位纯数字';
      return;
    }
    if (cleanNew !== cleanConfirm) {
      this.pinError = '两次输入的新密码不一致';
      return;
    }

    MallStore.setPaymentPin(cleanNew);
    this.showPinModal = false;
    promptAction.showToast({ message: '6位支付密码已修改并安全保存', duration: 2000 });
  }

  private handleClearLocalTraces(): void {
    MallStore.clearSearchHistory();
    MallStore.clearFootprints();
    promptAction.showToast({ message: '已清空搜索历史与浏览足迹', duration: 1800 });
  }

  private handleConfirmResetDemo(): void {
    this.showResetConfirm = false;
    MallStore.resetDemoData().then((): void => {
      promptAction.showToast({
        message: '已重置全部演示数据、主题与默认账号',
        duration: 2000
      });
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Reset demo data failed: ${err.message}`);
      promptAction.showToast({ message: '重置数据失败，请重试', duration: 1800 });
    });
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
        router.back();
      })

      Text('设置与主题')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 8 })

      Blank()
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 10, right: 14 })
    .backgroundColor(this.getTheme().headerBgColor)
  }

  @Builder
  buildThemeSection() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Image(resolveMedia('ic_theme'))
          .width(20)
          .height(20)
          .fillColor(this.getTheme().primaryColor)
        Column({ space: 2 }) {
          Text('主题换肤（ArkData Preferences）')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Text('即时全局换肤，重启应用自动恢复偏好设置')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width(CommonConstants.FULL_PERCENT)

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(ThemeManager.PALETTES, (palette: ThemePalette) => {
          Column({ space: 8 }) {
            // Color swatch strip
            Row({ space: 4 }) {
              Row()
                .layoutWeight(2)
                .height(28)
                .backgroundColor(palette.primaryColor)
                .borderRadius({ topLeft: 6, bottomLeft: 6 })
              Row()
                .layoutWeight(1)
                .height(28)
                .backgroundColor(palette.primaryDarkColor)
              Row()
                .layoutWeight(1)
                .height(28)
                .backgroundColor(palette.accentColor)
              Row()
                .layoutWeight(1)
                .height(28)
                .backgroundColor(palette.primaryLightColor)
                .borderRadius({ topRight: 6, bottomRight: 6 })
            }
            .width(CommonConstants.FULL_PERCENT)

            Row() {
              Text(palette.name)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(CommonConstants.TEXT_PRIMARY)
              Blank()
              if (this.themeId === palette.id) {
                Row() {
                  Image(resolveMedia('ic_check'))
                    .width(12)
                    .height(12)
                    .fillColor('#FFFFFF')
                }
                .width(20)
                .height(20)
                .justifyContent(FlexAlign.Center)
                .backgroundColor(palette.primaryColor)
                .borderRadius(10)
              }
            }
            .width(CommonConstants.FULL_PERCENT)

            Text(palette.description)
              .fontSize(11)
              .fontColor(CommonConstants.TEXT_SECONDARY)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width(CommonConstants.FULL_PERCENT)
          }
          .width('48.5%')
          .padding(10)
          .margin({ bottom: 10 })
          .backgroundColor(this.themeId === palette.id ? palette.primaryLightColor : CommonConstants.PAGE_BG_COLOR)
          .border({
            width: this.themeId === palette.id ? 1.8 : 1,
            color: this.themeId === palette.id ? palette.primaryColor : CommonConstants.DIVIDER_COLOR
          })
          .borderRadius(10)
          .onClick((): void => {
            this.handleSelectTheme(palette);
          })
        }, (palette: ThemePalette): string => palette.id)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildSecuritySection() {
    Column({ space: 6 }) {
      Row({ space: 8 }) {
        Image(resolveMedia('ic_shield'))
          .width(20)
          .height(20)
          .fillColor(this.getTheme().primaryColor)
        Text('安全与隐私保护')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ bottom: 6 })

      // Privacy Window Anti-Screenshot Toggle
      Row({ space: 12 }) {
        Column({ space: 3 }) {
          Text('窗口防截屏隐私保护')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Text('调用 Window.setWindowPrivacyMode 禁止截屏与录屏')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.privacyMode })
          .selectedColor(this.getTheme().primaryColor)
          .onChange((isOn: boolean): void => {
            this.handlePrivacyToggle(isOn);
          })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ top: 8, bottom: 8 })

      Divider().color(CommonConstants.DIVIDER_COLOR)

      // Biometric Payment Toggle
      Row({ space: 12 }) {
        Column({ space: 3 }) {
          Text('生物识别支付验证（UserAuth）')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Text('结账优先调起人脸/指纹认证，模拟器自动降级为支付密码')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.biometricPayEnabled })
          .selectedColor(this.getTheme().primaryColor)
          .onChange((isOn: boolean): void => {
            this.handleBiometricToggle(isOn);
          })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ top: 8, bottom: 8 })

      Divider().color(CommonConstants.DIVIDER_COLOR)

      // Change 6-digit Payment PIN
      Row() {
        Column({ space: 3 }) {
          Text('修改 6 位支付密码')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Text('用于余额支付与无生物硬件设备的安全校验')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('••••••')
          .fontSize(14)
          .fontColor(CommonConstants.TEXT_MUTED)
          .margin({ right: 6 })
        Text('›')
          .fontSize(18)
          .fontColor(CommonConstants.TEXT_MUTED)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ top: 10, bottom: 6 })
      .onClick((): void => {
        this.openPinModal();
      })
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildDataSection() {
    Column({ space: 6 }) {
      Text('数据与缓存管理')
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(CommonConstants.TEXT_PRIMARY)
        .width(CommonConstants.FULL_PERCENT)
        .margin({ bottom: 4 })

      Row() {
        Column({ space: 2 }) {
          Text('清空搜索历史与浏览足迹')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Text('立即清除本地搜索词记录与商品浏览痕迹')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('清空')
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .backgroundColor(CommonConstants.PAGE_BG_COLOR)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .borderRadius(14)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ top: 8, bottom: 8 })
      .onClick((): void => {
        this.handleClearLocalTraces();
      })

      Divider().color(CommonConstants.DIVIDER_COLOR)

      Row() {
        Column({ space: 2 }) {
          Text('重置全部演示数据')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.DANGER_COLOR)
          Text('恢复初始商品订单、购物车、优惠券与默认会员状态')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('重置')
          .fontSize(12)
          .fontColor(CommonConstants.DANGER_COLOR)
          .backgroundColor('#FFF5F5')
          .border({ width: 1, color: '#FECACA' })
          .padding({ left: 12, right: 12, top: 5, bottom: 5 })
          .borderRadius(14)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ top: 8, bottom: 4 })
      .onClick((): void => {
        this.showResetConfirm = true;
      })
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildAboutSection() {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Image(resolveMedia('app_icon'))
          .width(50)
          .height(50)
          .borderRadius(12)

        Column({ space: 4 }) {
          Text(CommonConstants.APP_NAME)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Text('HarmonyOS Next 旗舰全功能电商实战项目')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width(CommonConstants.FULL_PERCENT)

      Divider().color(CommonConstants.DIVIDER_COLOR)

      Row() {
        Text('应用版本')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
        Blank()
        Text('v1.0.0')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_PRIMARY)
      }
      .width(CommonConstants.FULL_PERCENT)

      Row() {
        Text('应用包名')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
        Blank()
        Text('com.homework.harmonymall')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_PRIMARY)
      }
      .width(CommonConstants.FULL_PERCENT)

      Row() {
        Text('目标 SDK')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
        Blank()
        Text('HarmonyOS 5.0.0(12)')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getTheme().primaryColor)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildPinModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showPinModal = false;
        })

      Column({ space: 12 }) {
        Row() {
          Text('修改 6 位支付密码')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Blank()
          Text('✕')
            .fontSize(16)
            .fontColor(CommonConstants.TEXT_MUTED)
            .padding(4)
            .onClick((): void => {
              this.showPinModal = false;
            })
        }
        .width(CommonConstants.FULL_PERCENT)

        Text('默认初始支付密码为 123456')
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .width(CommonConstants.FULL_PERCENT)

        TextInput({ text: this.oldPinInput, placeholder: '请输入原 6 位支付密码' })
          .type(InputType.NUMBER_PASSWORD)
          .maxLength(6)
          .height(44)
          .backgroundColor(CommonConstants.PAGE_BG_COLOR)
          .borderRadius(8)
          .onChange((val: string): void => {
            this.oldPinInput = val;
          })

        TextInput({ text: this.newPinInput, placeholder: '请输入新 6 位数字密码' })
          .type(InputType.NUMBER_PASSWORD)
          .maxLength(6)
          .height(44)
          .backgroundColor(CommonConstants.PAGE_BG_COLOR)
          .borderRadius(8)
          .onChange((val: string): void => {
            this.newPinInput = val;
          })

        TextInput({ text: this.confirmPinInput, placeholder: '请再次输入新支付密码' })
          .type(InputType.NUMBER_PASSWORD)
          .maxLength(6)
          .height(44)
          .backgroundColor(CommonConstants.PAGE_BG_COLOR)
          .borderRadius(8)
          .onChange((val: string): void => {
            this.confirmPinInput = val;
          })

        if (this.pinError.length > 0) {
          Text(this.pinError)
            .fontSize(12)
            .fontColor(CommonConstants.DANGER_COLOR)
            .width(CommonConstants.FULL_PERCENT)
        }

        Row({ space: 10 }) {
          Button('取消')
            .layoutWeight(1)
            .height(42)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(21)
            .onClick((): void => {
              this.showPinModal = false;
            })

          Button('确认修改')
            .layoutWeight(1)
            .height(42)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius(21)
            .onClick((): void => {
              this.handleSaveNewPin();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .margin({ top: 4 })
      }
      .width('86%')
      .padding(18)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildResetConfirmModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showResetConfirm = false;
        })

      Column({ space: 14 }) {
        Text('确认重置演示数据？')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text('将清空本地持久化存储，恢复默认主题、订单、购物车、收货地址及测试会员数据。')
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
              this.showResetConfirm = false;
            })

          Button('确认重置')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(CommonConstants.DANGER_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.handleConfirmResetDemo();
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
          Column({ space: 12 }) {
            this.buildThemeSection()
            this.buildSecuritySection()
            this.buildDataSection()
            this.buildAboutSection()
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 12, right: 12, top: 12, bottom: 24 })
        }
        .layoutWeight(1)
        .width(CommonConstants.FULL_PERCENT)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      if (this.showPinModal) {
        this.buildPinModal()
      }

      if (this.showResetConfirm) {
        this.buildResetConfirmModal()
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
