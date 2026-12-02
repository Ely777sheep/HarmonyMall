import { promptAction } from '@kit.ArkUI';
import { PaymentMethod, ThemeId, ThemePalette } from '../model/MallModels';
import { CommonConstants, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { UserAuthUtil } from '../utils/UserAuthUtil';

interface PinKeyItem {
  label: string;
  value: string;
  isEmpty: boolean;
  isDelete: boolean;
}

@Component
export struct PaymentAuthDialog {
  @Prop amount: number = 0;
  @Prop paymentMethod: PaymentMethod = PaymentMethod.BALANCE;
  onCancel: () => void = (): void => {};
  onSuccess: () => void = (): void => {};

  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.BIOMETRIC_PAY_ENABLED) biometricPayEnabled: boolean = true;
  @StorageProp(StorageKeys.PAYMENT_PIN) storedPaymentPin: string = CommonConstants.DEFAULT_PAYMENT_PIN;

  @State pinInput: string = '';
  @State errorMessage: string = '';
  @State isAuthenticating: boolean = false;
  @State canUseSystemAuth: boolean = false;
  @State failedAttempts: number = 0;
  @State lockRemainSeconds: number = 0;

  private lockTimerId: number = -1;

  private readonly pinDots: number[] = [0, 1, 2, 3, 4, 5];
  private readonly keypadRows: PinKeyItem[][] = [
    [
      { label: '1', value: '1', isEmpty: false, isDelete: false },
      { label: '2', value: '2', isEmpty: false, isDelete: false },
      { label: '3', value: '3', isEmpty: false, isDelete: false }
    ],
    [
      { label: '4', value: '4', isEmpty: false, isDelete: false },
      { label: '5', value: '5', isEmpty: false, isDelete: false },
      { label: '6', value: '6', isEmpty: false, isDelete: false }
    ],
    [
      { label: '7', value: '7', isEmpty: false, isDelete: false },
      { label: '8', value: '8', isEmpty: false, isDelete: false },
      { label: '9', value: '9', isEmpty: false, isDelete: false }
    ],
    [
      { label: '清空', value: 'CLEAR', isEmpty: true, isDelete: false },
      { label: '0', value: '0', isEmpty: false, isDelete: false },
      { label: '删除', value: 'DEL', isEmpty: false, isDelete: true }
    ]
  ];

  aboutToAppear(): void {
    this.pinInput = '';
    this.errorMessage = '';
    this.isAuthenticating = false;
    this.failedAttempts = 0;
    this.lockRemainSeconds = 0;
    this.canUseSystemAuth = this.biometricPayEnabled && UserAuthUtil.isAnySystemAuthAvailable();
  }

  aboutToDisappear(): void {
    if (this.lockTimerId !== -1) {
      clearInterval(this.lockTimerId);
      this.lockTimerId = -1;
    }
  }

  /** 连续输错 3 次后锁定 30 秒，避免无限次暴力尝试支付密码。 */
  private startLockCountdown(): void {
    this.lockRemainSeconds = 30;
    if (this.lockTimerId !== -1) {
      clearInterval(this.lockTimerId);
    }
    this.lockTimerId = setInterval((): void => {
      if (this.lockRemainSeconds > 0) {
        this.lockRemainSeconds -= 1;
        if (this.lockRemainSeconds === 0) {
          this.failedAttempts = 0;
          this.errorMessage = '';
        }
      } else {
        if (this.lockTimerId !== -1) {
          clearInterval(this.lockTimerId);
          this.lockTimerId = -1;
        }
      }
    }, 1000);
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getPaymentMethodLabel(): string {
    switch (this.paymentMethod) {
      case PaymentMethod.BALANCE:
        return '账户余额支付';
      case PaymentMethod.HUAWEI_PAY:
        return '华为支付';
      case PaymentMethod.BANK_CARD:
        return '银行卡快捷支付';
      default:
        return '模拟快捷支付';
    }
  }

  private getExpectedPin(): string {
    const saved: string | undefined = AppStorage.get<string>(StorageKeys.PAYMENT_PIN);
    if (saved !== undefined && saved.length === 6) {
      return saved;
    }
    if (this.storedPaymentPin.length === 6) {
      return this.storedPaymentPin;
    }
    return CommonConstants.DEFAULT_PAYMENT_PIN;
  }

  private triggerSystemAuth(): void {
    if (this.isAuthenticating) {
      return;
    }
    this.isAuthenticating = true;
    this.errorMessage = '';
    UserAuthUtil.authenticate(
      `确认支付 ¥${this.amount.toFixed(2)}`,
      (success: boolean, message: string): void => {
        this.isAuthenticating = false;
        if (success) {
          promptAction.showToast({ message: message });
          this.onSuccess();
        } else {
          this.errorMessage = message;
          promptAction.showToast({ message: message });
        }
      }
    );
  }

  private handleKeyTap(key: PinKeyItem): void {
    if (this.isAuthenticating || this.lockRemainSeconds > 0) {
      return;
    }
    if (key.value === 'CLEAR') {
      this.pinInput = '';
      this.errorMessage = '';
      return;
    }
    if (key.isDelete) {
      if (this.pinInput.length > 0) {
        this.pinInput = this.pinInput.substring(0, this.pinInput.length - 1);
        this.errorMessage = '';
      }
      return;
    }
    if (this.pinInput.length >= 6) {
      return;
    }
    this.pinInput = `${this.pinInput}${key.value}`;
    this.errorMessage = '';

    if (this.pinInput.length === 6) {
      this.verifyPinInput();
    }
  }

  private verifyPinInput(): void {
    const expected: string = this.getExpectedPin();
    if (this.pinInput === expected) {
      this.errorMessage = '';
      this.failedAttempts = 0;
      this.onSuccess();
      return;
    }
    this.failedAttempts += 1;
    this.pinInput = '';
    if (this.failedAttempts >= 3) {
      this.errorMessage = `支付密码连续输错 ${this.failedAttempts} 次，已锁定 ${this.lockRemainSeconds > 0 ? this.lockRemainSeconds : 30} 秒`;
      this.startLockCountdown();
      promptAction.showToast({ message: '支付密码连续错误，已临时锁定 30 秒' });
      return;
    }
    this.errorMessage = `支付密码错误，还可尝试 ${3 - this.failedAttempts} 次（默认密码 123456）`;
    promptAction.showToast({ message: '支付密码错误，请重新输入' });
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          if (!this.isAuthenticating) {
            this.onCancel();
          }
        })

      Column() {
        // Header bar
        Row() {
          Row() {
            Image(resolveMedia('ic_shield'))
              .width(18)
              .height(18)
              .fillColor(this.getTheme().primaryColor)
              .margin({ right: 6 })
            Text('安全支付验证')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
          }
          .alignItems(VerticalAlign.Center)

          Blank()

          Text('取消')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .padding({ left: 10, right: 4, top: 4, bottom: 4 })
            .onClick((): void => {
              if (!this.isAuthenticating) {
                this.onCancel();
              }
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)

        // Amount & payment method summary
        Column() {
          Text(this.getPaymentMethodLabel())
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .margin({ top: 14 })

          Row() {
            Text('¥')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
              .margin({ top: 6, right: 2 })
            Text(this.amount.toFixed(2))
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
          }
          .alignItems(VerticalAlign.Bottom)
          .margin({ top: 4, bottom: 12 })

          // Optional system biometric / lockscreen quick auth button
          if (this.canUseSystemAuth) {
            Button() {
              Row() {
                Image(resolveMedia('ic_shield'))
                  .width(16)
                  .height(16)
                  .fillColor('#FFFFFF')
                  .margin({ right: 6 })
                Text(this.isAuthenticating ? '正在唤起系统安全认证...' : '指纹 / 面容 / 锁屏验证支付')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
              }
            }
            .width('86%')
            .height(42)
            .borderRadius(21)
            .backgroundColor(this.getTheme().primaryColor)
            .margin({ bottom: 12 })
            .onClick((): void => {
              this.triggerSystemAuth();
            })
          }

          Text('请输入6位数字支付密码')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .margin({ bottom: 10 })

          // 6 masked PIN dot boxes
          Row({ space: 8 }) {
            ForEach(this.pinDots, (dotIndex: number): void => {
              Column() {
                if (this.pinInput.length > dotIndex) {
                  Column()
                    .width(12)
                    .height(12)
                    .borderRadius(6)
                    .backgroundColor(CommonConstants.TEXT_PRIMARY)
                }
              }
              .width(44)
              .height(44)
              .borderRadius(8)
              .backgroundColor('#F8F9FB')
              .border({
                width: this.pinInput.length === dotIndex ? 1.5 : 1,
                color: this.pinInput.length === dotIndex ? this.getTheme().primaryColor : '#D0D5DD'
              })
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
            }, (dotIndex: number): string => `pin_dot_${dotIndex}`)
          }
          .justifyContent(FlexAlign.Center)

          if (this.errorMessage.length > 0) {
            Text(this.errorMessage)
              .fontSize(12)
              .fontColor(CommonConstants.DANGER_COLOR)
              .margin({ top: 8 })
              .textAlign(TextAlign.Center)
              .padding({ left: 16, right: 16 })
          }

          Text('测试默认支付密码: 123456')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_MUTED)
            .margin({ top: 8, bottom: 14 })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(HorizontalAlign.Center)

        // Built-in 0-9 numeric PIN keyboard
        Column({ space: 6 }) {
          ForEach(this.keypadRows, (rowItems: PinKeyItem[], rowIdx: number): void => {
            Row({ space: 6 }) {
              ForEach(rowItems, (keyItem: PinKeyItem): void => {
                Button() {
                  Text(keyItem.label)
                    .fontSize(keyItem.isEmpty || keyItem.isDelete ? 14 : 21)
                    .fontWeight(keyItem.isEmpty || keyItem.isDelete ? FontWeight.Medium : FontWeight.Bold)
                    .fontColor(keyItem.isDelete ? CommonConstants.DANGER_COLOR : CommonConstants.TEXT_PRIMARY)
                }
                .layoutWeight(1)
                .height(48)
                .borderRadius(8)
                .backgroundColor(keyItem.isEmpty || keyItem.isDelete ? '#EAECEF' : '#FFFFFF')
                .opacity(this.lockRemainSeconds > 0 ? 0.4 : 1)
                .enabled(this.lockRemainSeconds === 0)
                .onClick((): void => {
                  this.handleKeyTap(keyItem);
                })
              }, (keyItem: PinKeyItem): string => `pin_key_${keyItem.value}`)
            }
            .width(CommonConstants.FULL_PERCENT)
          }, (_rowItems: PinKeyItem[], rowIdx: number): string => `pin_row_${rowIdx}`)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 10, right: 10, top: 10, bottom: 16 })
        .backgroundColor('#F2F4F7')
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
