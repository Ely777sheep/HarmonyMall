import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  AddressItem,
  AddressRouteParams,
  CartItem,
  CheckoutRouteParams,
  CouponItem,
  OrderGoodsSnapshot,
  OrderItem,
  OrderListRouteParams,
  PaymentMethod,
  ThemeId,
  ThemePalette,
  UserProfile
} from '../model/MallModels';
import { CommonConstants, RouteUrls, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { PaymentAuthDialog } from '../view/PaymentAuthDialog';
import { Logger } from '../utils/Logger';

const TAG: string = 'CheckoutPage';

interface PaymentOptionItem {
  method: PaymentMethod;
  title: string;
  subtitle: string;
  badge: string;
}

@Entry
@Component
struct CheckoutPage {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.ADDRESSES) addresses: AddressItem[] = [];
  @StorageProp(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID) selectedAddressId: string = '';
  @StorageProp(StorageKeys.USER_PROFILE) userProfile: UserProfile = MallStore.getUserProfile();
  @StorageProp(StorageKeys.CLAIMED_COUPON_IDS) @Watch('refreshUsableCoupons') claimedCouponIds: string[] = [];
  @StorageProp(StorageKeys.USED_COUPON_IDS) @Watch('refreshUsableCoupons') usedCouponIds: string[] = [];

  @State checkoutMode: string = 'cart';
  @State checkoutItems: CartItem[] = [];
  @State usableCoupons: CouponItem[] = [];
  @State selectedCouponId: string = '';
  @State userClearedCoupon: boolean = false;
  @State selectedPaymentMethod: PaymentMethod = PaymentMethod.BALANCE;
  @State orderNote: string = '';

  @State showCouponSheet: boolean = false;
  @State showPaymentDialog: boolean = false;
  @State showAbandonPayModal: boolean = false;
  @State showInsufficientBalanceModal: boolean = false;
  /** 防重入锁：一次结算流程只允许提交一单，避免连点生成重复订单 */
  @State isSubmitting: boolean = false;

  private buyNowSnapshotItem: CartItem | undefined = undefined;

  private readonly paymentOptions: PaymentOptionItem[] = [
    {
      method: PaymentMethod.BALANCE,
      title: '账户余额',
      subtitle: '优先使用钱包余额结算',
      badge: '余额'
    },
    {
      method: PaymentMethod.HUAWEI_PAY,
      title: '华为支付',
      subtitle: 'HarmonyOS 原生安全加密通道',
      badge: '推荐'
    },
    {
      method: PaymentMethod.BANK_CARD,
      title: '银行卡快捷支付',
      subtitle: '支持储蓄卡 / 信用卡极速支付',
      badge: '快捷'
    },
    {
      method: PaymentMethod.MOCK_PAY,
      title: '模拟快捷支付',
      subtitle: '课程大作业演示免余额校验通道',
      badge: '演示'
    }
  ];

  aboutToAppear(): void {
    const params: CheckoutRouteParams | undefined = router.getParams() as CheckoutRouteParams | undefined;
    if (params !== undefined && params !== null) {
      this.checkoutMode = params.mode === 'buy_now' ? 'buy_now' : 'cart';
      if (params.buyNowItem !== undefined) {
        this.buyNowSnapshotItem = params.buyNowItem;
      }
      if (params.selectedAddressId !== undefined && params.selectedAddressId.length > 0) {
        AppStorage.setOrCreate<string>(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID, params.selectedAddressId);
      }
    }
    this.syncCheckoutState();
  }

  onPageShow(): void {
    this.syncCheckoutState();
  }

  private syncCheckoutState(): void {
    if (this.checkoutMode === 'buy_now' && this.buyNowSnapshotItem !== undefined) {
      this.checkoutItems = [this.buyNowSnapshotItem];
    } else {
      // 结算前对齐库存快照，避免展示的件数/金额与真实库存脱节
      MallStore.syncCartStock();
      this.checkoutItems = MallStore.getSelectedCartItems();
    }

    // Ensure selected address id points to a valid address if any exist
    if (this.addresses.length > 0) {
      let found: boolean = false;
      for (let i: number = 0; i < this.addresses.length; i++) {
        if (this.addresses[i].id === this.selectedAddressId) {
          found = true;
          break;
        }
      }
      if (!found) {
        const defAddr: AddressItem | undefined = MallStore.getDefaultAddress();
        if (defAddr !== undefined) {
          AppStorage.setOrCreate<string>(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID, defAddr.id);
        }
      }
    }

    this.refreshUsableCoupons();
  }

  private refreshUsableCoupons(): void {
    const subtotal: number = this.getSubtotal();
    // 传入明细，让「限定品类」的券按适用范围内的金额核算门槛
    const list: CouponItem[] = MallStore.getUsableCoupons(subtotal, this.buildOrderSnapshots());
    this.usableCoupons = list;

    if (this.userClearedCoupon) {
      this.selectedCouponId = '';
      return;
    }

    let currentValid: boolean = false;
    for (let i: number = 0; i < list.length; i++) {
      if (list[i].id === this.selectedCouponId) {
        currentValid = true;
        break;
      }
    }
    if (!currentValid) {
      this.selectedCouponId = list.length > 0 ? list[0].id : '';
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getCurrentAddress(): AddressItem | undefined {
    for (let i: number = 0; i < this.addresses.length; i++) {
      if (this.addresses[i].id === this.selectedAddressId) {
        return this.addresses[i];
      }
    }
    for (let i: number = 0; i < this.addresses.length; i++) {
      if (this.addresses[i].isDefault) {
        return this.addresses[i];
      }
    }
    if (this.addresses.length > 0) {
      return this.addresses[0];
    }
    return undefined;
  }

  private getTotalItemCount(): number {
    let count: number = 0;
    for (let i: number = 0; i < this.checkoutItems.length; i++) {
      count += this.checkoutItems[i].quantity;
    }
    return count;
  }

  private getSubtotal(): number {
    let subtotal: number = 0;
    for (let i: number = 0; i < this.checkoutItems.length; i++) {
      subtotal += this.checkoutItems[i].price * this.checkoutItems[i].quantity;
    }
    return Math.round(subtotal * 100) / 100;
  }

  private getSelectedCoupon(): CouponItem | undefined {
    if (this.selectedCouponId.length === 0) {
      return undefined;
    }
    for (let i: number = 0; i < this.usableCoupons.length; i++) {
      if (this.usableCoupons[i].id === this.selectedCouponId) {
        return this.usableCoupons[i];
      }
    }
    return undefined;
  }

  private getDiscountAmount(): number {
    const cp: CouponItem | undefined = this.getSelectedCoupon();
    if (cp === undefined) {
      return 0;
    }
    // 限定品类的券只能抵扣该品类内的金额，避免跨品类超额抵扣
    const scopeSubtotal: number = MallStore.getCouponScopeSubtotal(cp, this.buildOrderSnapshots());
    return Math.max(0, Math.min(scopeSubtotal, cp.discountAmount));
  }

  private getShippingFee(): number {
    const subtotal: number = this.getSubtotal();
    if (subtotal <= 0 || subtotal >= CommonConstants.FREE_SHIPPING_THRESHOLD) {
      return 0;
    }
    return CommonConstants.STANDARD_SHIPPING_FEE;
  }

  private getFinalPayAmount(): number {
    const raw: number = this.getSubtotal() - this.getDiscountAmount() + this.getShippingFee();
    return Math.max(0, Math.round(raw * 100) / 100);
  }

  private openAddressSelector(): void {
    const currentAddr: AddressItem | undefined = this.getCurrentAddress();
    const params: AddressRouteParams = {
      selectMode: true,
      currentSelectedId: currentAddr !== undefined ? currentAddr.id : ''
    };
    router.pushUrl({
      url: RouteUrls.ADDRESS_MANAGE,
      params: params
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open address manage: ${err.message}`);
    });
  }

  private openCouponCenter(): void {
    this.showCouponSheet = false;
    router.pushUrl({
      url: RouteUrls.COUPON_CENTER
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open coupon center: ${err.message}`);
    });
  }

  private buildOrderSnapshots(): OrderGoodsSnapshot[] {
    const list: OrderGoodsSnapshot[] = [];
    for (let i: number = 0; i < this.checkoutItems.length; i++) {
      const it: CartItem = this.checkoutItems[i];
      list.push({
        goodsId: it.goodsId,
        skuId: it.skuId,
        title: it.title,
        imageName: it.imageName,
        skuLabel: it.skuLabel,
        price: it.price,
        quantity: it.quantity
      });
    }
    return list;
  }

  private handleSubmitOrderTap(): void {
    // 已在提交中则忽略连点
    if (this.isSubmitting) {
      return;
    }
    if (this.checkoutItems.length === 0) {
      promptAction.showToast({ message: '没有可结算的商品' });
      return;
    }

    const addr: AddressItem | undefined = this.getCurrentAddress();
    if (addr === undefined) {
      promptAction.showToast({ message: '请先添加收货地址' });
      this.openAddressSelector();
      return;
    }

    const finalAmount: number = this.getFinalPayAmount();
    if (this.selectedPaymentMethod === PaymentMethod.BALANCE && this.userProfile.balance < finalAmount) {
      this.showInsufficientBalanceModal = true;
      return;
    }

    this.showPaymentDialog = true;
  }

  private completeOrderCreation(paidImmediately: boolean): void {
    // 防重入：支付回调可能因连点/动画重复触发，第二次直接忽略
    if (this.isSubmitting) {
      return;
    }

    const addr: AddressItem | undefined = this.getCurrentAddress();
    if (addr === undefined) {
      promptAction.showToast({ message: '收货地址无效，请重新选择' });
      return;
    }

    this.isSubmitting = true;

    const snapshots: OrderGoodsSnapshot[] = this.buildOrderSnapshots();
    const couponId: string = this.selectedCouponId;
    const discount: number = this.getDiscountAmount();
    const shippingFee: number = this.getShippingFee();

    const created: OrderItem | undefined = MallStore.createOrder(
      snapshots,
      addr,
      this.selectedPaymentMethod,
      couponId,
      discount,
      shippingFee,
      this.orderNote.trim(),
      paidImmediately
    );

    // 下单被拒绝（空单 / 库存不足 / 余额不足）：解锁并提示，不跳转
    if (created === undefined) {
      this.isSubmitting = false;
      this.showPaymentDialog = false;
      promptAction.showToast({ message: '下单失败：商品库存或账户余额不足，请返回重试' });
      return;
    }

    if (this.checkoutMode === 'cart') {
      MallStore.removeSelectedCartItems();
    }

    if (paidImmediately) {
      promptAction.showToast({ message: '支付成功！商家正在为您准备发货' });
    } else {
      promptAction.showToast({ message: '已保存待付款订单，可前往订单页继续支付' });
    }

    const orderParams: OrderListRouteParams = {
      initialTabIndex: paidImmediately ? 2 : 1
    };
    router.replaceUrl({
      url: RouteUrls.ORDER_LIST,
      params: orderParams
    }).catch((err: BusinessError): void => {
      this.isSubmitting = false;
      Logger.error(TAG, `Failed to replace route to OrderListPage: ${err.message}`);
    });
  }

  private handlePaymentSuccess(): void {
    this.showPaymentDialog = false;
    this.completeOrderCreation(true);
  }

  private handlePaymentCancel(): void {
    this.showPaymentDialog = false;
    this.showAbandonPayModal = true;
  }

  @Builder
  buildTopBar() {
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

      Text('确认订单')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 6 })

      Blank()
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 10, right: 14 })
    .backgroundColor(this.getTheme().headerBgColor)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildAddressCard() {
    Column() {
      if (this.getCurrentAddress() !== undefined) {
        Row() {
          Row() {
            Image(resolveMedia('ic_location'))
              .width(20)
              .height(20)
              .fillColor(this.getTheme().primaryColor)
          }
          .width(36)
          .height(36)
          .borderRadius(18)
          .backgroundColor(this.getTheme().primaryLightColor)
          .justifyContent(FlexAlign.Center)
          .margin({ right: 12 })

          Column() {
            Row({ space: 6 }) {
              if (this.getCurrentAddress()?.isDefault === true) {
                Text('默认')
                  .fontSize(10)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .backgroundColor(this.getTheme().primaryColor)
                  .borderRadius(4)
                  .padding({ left: 5, right: 5, top: 2, bottom: 2 })
              }

              if ((this.getCurrentAddress()?.tag ?? '').length > 0) {
                Text(this.getCurrentAddress()?.tag ?? '')
                  .fontSize(10)
                  .fontColor(this.getTheme().primaryColor)
                  .backgroundColor(this.getTheme().primaryLightColor)
                  .borderRadius(4)
                  .padding({ left: 5, right: 5, top: 2, bottom: 2 })
              }

              Text(this.getCurrentAddress()?.receiverName ?? '')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(CommonConstants.TEXT_PRIMARY)

              Text(this.getCurrentAddress()?.phone ?? '')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_SECONDARY)
            }
            .alignItems(VerticalAlign.Center)

            Text(`${this.getCurrentAddress()?.province ?? ''}${this.getCurrentAddress()?.city ?? ''}${this.getCurrentAddress()?.district ?? ''} ${this.getCurrentAddress()?.detailAddress ?? ''}`)
              .fontSize(13)
              .fontColor(CommonConstants.TEXT_SECONDARY)
              .margin({ top: 6 })
              .lineHeight(18)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Text('>')
            .fontSize(18)
            .fontColor(CommonConstants.TEXT_MUTED)
            .margin({ left: 8 })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Center)
      } else {
        Row() {
          Image(resolveMedia('ic_location'))
            .width(22)
            .height(22)
            .fillColor(this.getTheme().primaryColor)
            .margin({ right: 10 })

          Column() {
            Text('暂无收货地址')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
            Text('点击添加您的收货人信息')
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_SECONDARY)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Text('去添加 >')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.getTheme().primaryColor)
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Center)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .onClick((): void => {
      this.openAddressSelector();
    })
  }

  @Builder
  buildOrderItemsCard() {
    Column() {
      Row() {
        Text('自营')
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .borderRadius(4)
          .padding({ left: 5, right: 5, top: 2, bottom: 2 })
          .margin({ right: 6 })

        Text('鸿蒙官方自营旗舰店')
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Blank()

        Text(`共 ${this.getTotalItemCount()} 件`)
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ bottom: 12 })

      Column({ space: 12 }) {
        ForEach(this.checkoutItems, (item: CartItem): void => {
          Row() {
            Image(resolveMedia(item.imageName))
              .width(74)
              .height(74)
              .borderRadius(8)
              .objectFit(ImageFit.Cover)
              .backgroundColor('#F8F9FB')
              .margin({ right: 10 })

            Column() {
              Text(item.title)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .lineHeight(19)

              Text(item.skuLabel)
                .fontSize(11)
                .fontColor(CommonConstants.TEXT_SECONDARY)
                .backgroundColor('#F2F4F7')
                .borderRadius(4)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .margin({ top: 5 })

              Row() {
                Text(`¥${item.price.toFixed(2)}`)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.getTheme().priceColor)

                Blank()

                Text(`x${item.quantity}`)
                  .fontSize(13)
                  .fontColor(CommonConstants.TEXT_SECONDARY)
              }
              .width(CommonConstants.FULL_PERCENT)
              .margin({ top: 6 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width(CommonConstants.FULL_PERCENT)
          .alignItems(VerticalAlign.Top)
        }, (item: CartItem): string => `checkout_item_${item.cartKey}_${item.quantity}`)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildCouponRowCard() {
    Row() {
      Image(resolveMedia('ic_coupon'))
        .width(18)
        .height(18)
        .fillColor(this.getTheme().primaryColor)
        .margin({ right: 8 })

      Text('优惠券')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(CommonConstants.TEXT_PRIMARY)

      if (this.usableCoupons.length > 0) {
        Text(`${this.usableCoupons.length}张可用`)
          .fontSize(11)
          .fontColor(this.getTheme().primaryColor)
          .backgroundColor(this.getTheme().primaryLightColor)
          .borderRadius(10)
          .padding({ left: 7, right: 7, top: 2, bottom: 2 })
          .margin({ left: 8 })
      }

      Blank()

      if (this.getSelectedCoupon() !== undefined) {
        Text(`-¥${this.getDiscountAmount().toFixed(2)}`)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getTheme().priceColor)
      } else {
        Text(this.usableCoupons.length > 0 ? '不使用优惠券' : '暂无可用')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_MUTED)
      }

      Text(' >')
        .fontSize(14)
        .fontColor(CommonConstants.TEXT_MUTED)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .alignItems(VerticalAlign.Center)
    .onClick((): void => {
      this.refreshUsableCoupons();
      this.showCouponSheet = true;
    })
  }

  @Builder
  buildPaymentMethodCard() {
    Column() {
      Text('支付方式')
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(CommonConstants.TEXT_PRIMARY)
        .width(CommonConstants.FULL_PERCENT)
        .margin({ bottom: 10 })

      Column({ space: 10 }) {
        ForEach(this.paymentOptions, (option: PaymentOptionItem): void => {
          Row() {
            Column() {
              Row({ space: 6 }) {
                Text(option.title)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)

                Text(option.badge)
                  .fontSize(10)
                  .fontColor(this.getTheme().primaryColor)
                  .backgroundColor(this.getTheme().primaryLightColor)
                  .borderRadius(4)
                  .padding({ left: 5, right: 5, top: 1, bottom: 1 })

                if (option.method === PaymentMethod.BALANCE && this.userProfile.balance < this.getFinalPayAmount()) {
                  Text('余额不足')
                    .fontSize(10)
                    .fontColor(CommonConstants.DANGER_COLOR)
                    .backgroundColor('#FEE4E2')
                    .borderRadius(4)
                    .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                }
              }

              Text(option.method === PaymentMethod.BALANCE
                ? `当前可用余额 ¥${this.userProfile.balance.toFixed(2)}`
                : option.subtitle)
                .fontSize(12)
                .fontColor(CommonConstants.TEXT_SECONDARY)
                .margin({ top: 3 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            Column() {
              if (this.selectedPaymentMethod === option.method) {
                Image(resolveMedia('ic_check'))
                  .width(12)
                  .height(12)
                  .fillColor('#FFFFFF')
              }
            }
            .width(20)
            .height(20)
            .borderRadius(10)
            .backgroundColor(this.selectedPaymentMethod === option.method ? this.getTheme().primaryColor : '#FFFFFF')
            .border({
              width: this.selectedPaymentMethod === option.method ? 0 : 1.5,
              color: '#CBD5E1'
            })
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding(10)
          .borderRadius(10)
          .backgroundColor(this.selectedPaymentMethod === option.method ? '#FAFAFB' : '#FFFFFF')
          .border({
            width: 1,
            color: this.selectedPaymentMethod === option.method ? this.getTheme().primaryColor : '#EAECF0'
          })
          .onClick((): void => {
            this.selectedPaymentMethod = option.method;
          })
        }, (option: PaymentOptionItem): string => `pay_opt_${option.method}`)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildNoteCard() {
    Row() {
      Text('订单备注')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(CommonConstants.TEXT_PRIMARY)
        .width(72)

      TextInput({ placeholder: '选填：配送时间或包装说明', text: this.orderNote })
        .layoutWeight(1)
        .height(38)
        .fontSize(13)
        .backgroundColor('#F8F9FB')
        .borderRadius(8)
        .padding({ left: 10, right: 10 })
        .onChange((val: string): void => {
          this.orderNote = val;
        })
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildPriceSummaryCard() {
    Column({ space: 10 }) {
      Row() {
        Text('商品总额')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
        Blank()
        Text(`¥${this.getSubtotal().toFixed(2)}`)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_PRIMARY)
      }
      .width(CommonConstants.FULL_PERCENT)

      Row() {
        Text('优惠券减免')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
        Blank()
        Text(this.getDiscountAmount() > 0 ? `-¥${this.getDiscountAmount().toFixed(2)}` : '¥0.00')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getDiscountAmount() > 0 ? this.getTheme().priceColor : CommonConstants.TEXT_PRIMARY)
      }
      .width(CommonConstants.FULL_PERCENT)

      Row() {
        Row() {
          Text('运费')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Text(` (满¥${CommonConstants.FREE_SHIPPING_THRESHOLD}免运费)`)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_MUTED)
        }
        Blank()
        Text(this.getShippingFee() === 0 ? '免运费' : `¥${this.getShippingFee().toFixed(2)}`)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getShippingFee() === 0 ? CommonConstants.SUCCESS_COLOR : CommonConstants.TEXT_PRIMARY)
      }
      .width(CommonConstants.FULL_PERCENT)

      Divider()
        .color(CommonConstants.DIVIDER_COLOR)

      Row() {
        Text('实付款')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Blank()
        Text(`¥${this.getFinalPayAmount().toFixed(2)}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getTheme().priceColor)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildBottomPayBar() {
    Row() {
      Column() {
        Row() {
          Text(`共${this.getTotalItemCount()}件  实付 `)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Text('¥')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTheme().priceColor)
            .margin({ top: 3 })
          Text(this.getFinalPayAmount().toFixed(2))
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTheme().priceColor)
        }
        .alignItems(VerticalAlign.Bottom)

        if (this.getDiscountAmount() > 0) {
          Text(`已用券立减 ¥${this.getDiscountAmount().toFixed(2)}`)
            .fontSize(11)
            .fontColor(this.getTheme().primaryColor)
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Button('提交订单')
        .height(42)
        .borderRadius(21)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .backgroundColor(this.checkoutItems.length > 0 ? this.getTheme().primaryColor : '#CBD5E1')
        .padding({ left: 26, right: 26 })
        .onClick((): void => {
          this.handleSubmitOrderTap();
        })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(64)
    .padding({ left: 16, right: 16 })
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .border({ width: { top: 1 }, color: CommonConstants.DIVIDER_COLOR })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildCouponSheetModal() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showCouponSheet = false;
        })

      Column() {
        Row() {
          Text('选择优惠券')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)

          Blank()

          Text('去领券中心 >')
            .fontSize(13)
            .fontColor(this.getTheme().primaryColor)
            .margin({ right: 12 })
            .onClick((): void => {
              this.openCouponCenter();
            })

          Text('关闭')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .onClick((): void => {
              this.showCouponSheet = false;
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)

        Scroll() {
          Column({ space: 10 }) {
            // Option: do not use coupon
            Row() {
              Text('不使用优惠券')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(CommonConstants.TEXT_PRIMARY)

              Blank()

              Column() {
                if (this.selectedCouponId.length === 0) {
                  Image(resolveMedia('ic_check'))
                    .width(12)
                    .height(12)
                    .fillColor('#FFFFFF')
                }
              }
              .width(20)
              .height(20)
              .borderRadius(10)
              .backgroundColor(this.selectedCouponId.length === 0 ? this.getTheme().primaryColor : '#FFFFFF')
              .border({
                width: this.selectedCouponId.length === 0 ? 0 : 1.5,
                color: '#CBD5E1'
              })
              .justifyContent(FlexAlign.Center)
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(14)
            .backgroundColor('#F8F9FB')
            .borderRadius(10)
            .onClick((): void => {
              this.userClearedCoupon = true;
              this.selectedCouponId = '';
              this.showCouponSheet = false;
            })

            if (this.usableCoupons.length === 0) {
              Column() {
                Text('暂无满足当前订单金额的已领优惠券')
                  .fontSize(13)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .margin({ top: 16, bottom: 12 })

                Button('去领券中心领券')
                  .height(36)
                  .borderRadius(18)
                  .fontSize(13)
                  .fontColor('#FFFFFF')
                  .backgroundColor(this.getTheme().primaryColor)
                  .padding({ left: 18, right: 18 })
                  .onClick((): void => {
                    this.openCouponCenter();
                  })
              }
              .width(CommonConstants.FULL_PERCENT)
              .padding({ bottom: 20 })
              .alignItems(HorizontalAlign.Center)
            } else {
              ForEach(this.usableCoupons, (cp: CouponItem): void => {
                Row() {
                  Column() {
                    Row() {
                      Text('¥')
                        .fontSize(13)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(this.getTheme().priceColor)
                      Text(`${cp.discountAmount}`)
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(this.getTheme().priceColor)
                    }
                    .alignItems(VerticalAlign.Bottom)

                    Text(cp.minSpend > 0 ? `满¥${cp.minSpend}可用` : '无门槛')
                      .fontSize(10)
                      .fontColor(CommonConstants.TEXT_SECONDARY)
                      .margin({ top: 2 })
                  }
                  .width(86)
                  .alignItems(HorizontalAlign.Center)

                  Column() {
                    Text(cp.title)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(CommonConstants.TEXT_PRIMARY)
                    Text(cp.subtitle)
                      .fontSize(11)
                      .fontColor(CommonConstants.TEXT_SECONDARY)
                      .margin({ top: 3 })
                    Text(`有效期至 ${cp.expireDate}`)
                      .fontSize(10)
                      .fontColor(CommonConstants.TEXT_MUTED)
                      .margin({ top: 4 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)

                  Column() {
                    if (this.selectedCouponId === cp.id) {
                      Image(resolveMedia('ic_check'))
                        .width(12)
                        .height(12)
                        .fillColor('#FFFFFF')
                    }
                  }
                  .width(20)
                  .height(20)
                  .borderRadius(10)
                  .backgroundColor(this.selectedCouponId === cp.id ? this.getTheme().primaryColor : '#FFFFFF')
                  .border({
                    width: this.selectedCouponId === cp.id ? 0 : 1.5,
                    color: '#CBD5E1'
                  })
                  .justifyContent(FlexAlign.Center)
                }
                .width(CommonConstants.FULL_PERCENT)
                .padding(12)
                .backgroundColor(this.selectedCouponId === cp.id ? this.getTheme().primaryLightColor : '#FFFFFF')
                .border({
                  width: 1,
                  color: this.selectedCouponId === cp.id ? this.getTheme().primaryColor : '#EAECF0',
                  radius: 10
                })
                .onClick((): void => {
                  this.userClearedCoupon = false;
                  this.selectedCouponId = cp.id;
                  this.showCouponSheet = false;
                })
              }, (cp: CouponItem): string => `sheet_cp_${cp.id}`)
            }
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding(14)
        }
        .constraintSize({ maxHeight: 340 })
        .scrollBar(BarState.Off)
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 18, topRight: 18 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildAbandonPayModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showAbandonPayModal = false;
        })

      Column() {
        Text('确认放弃本次支付？')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text('您可以将本次订单保存为“待付款”订单，稍后在我的订单中随时完成付款。')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .lineHeight(20)
          .textAlign(TextAlign.Center)
          .margin({ top: 10, bottom: 18 })

        Button('继续支付')
          .width(CommonConstants.FULL_PERCENT)
          .height(42)
          .borderRadius(21)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .onClick((): void => {
            this.showAbandonPayModal = false;
            this.showPaymentDialog = true;
          })

        Button('放弃支付 (保存待付款订单)')
          .width(CommonConstants.FULL_PERCENT)
          .height(42)
          .borderRadius(21)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .backgroundColor('#F2F4F7')
          .margin({ top: 10 })
          .onClick((): void => {
            this.showAbandonPayModal = false;
            this.completeOrderCreation(false);
          })

        Text('返回修改订单')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_MUTED)
          .margin({ top: 12 })
          .onClick((): void => {
            this.showAbandonPayModal = false;
          })
      }
      .width('84%')
      .padding(20)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
      .alignItems(HorizontalAlign.Center)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildInsufficientBalanceModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showInsufficientBalanceModal = false;
        })

      Column() {
        Text('账户余额不足')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text(`当前余额 ¥${this.userProfile.balance.toFixed(2)}，订单需支付 ¥${this.getFinalPayAmount().toFixed(2)}。您可切换支付方式或立即模拟充值。`)
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .lineHeight(20)
          .textAlign(TextAlign.Center)
          .margin({ top: 10, bottom: 18 })

        Button('切换至华为支付并付款')
          .width(CommonConstants.FULL_PERCENT)
          .height(42)
          .borderRadius(21)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .onClick((): void => {
            this.selectedPaymentMethod = PaymentMethod.HUAWEI_PAY;
            this.showInsufficientBalanceModal = false;
            this.showPaymentDialog = true;
          })

        Button('立即模拟充值 ¥2000')
          .width(CommonConstants.FULL_PERCENT)
          .height(42)
          .borderRadius(21)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getTheme().primaryColor)
          .backgroundColor(this.getTheme().primaryLightColor)
          .margin({ top: 10 })
          .onClick((): void => {
            MallStore.rechargeBalance(2000);
            this.showInsufficientBalanceModal = false;
            promptAction.showToast({ message: '已模拟充值 ¥2000.00' });
          })

        Text('取消')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_MUTED)
          .margin({ top: 12 })
          .onClick((): void => {
            this.showInsufficientBalanceModal = false;
          })
      }
      .width('84%')
      .padding(20)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
      .alignItems(HorizontalAlign.Center)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack() {
      Column() {
        this.buildTopBar()

        Scroll() {
          Column({ space: 10 }) {
            this.buildAddressCard()
            this.buildOrderItemsCard()
            this.buildCouponRowCard()
            this.buildPaymentMethodCard()
            this.buildNoteCard()
            this.buildPriceSummaryCard()
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 12, right: 12, top: 10, bottom: 20 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        this.buildBottomPayBar()
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      if (this.showCouponSheet) {
        this.buildCouponSheetModal()
      }

      if (this.showAbandonPayModal) {
        this.buildAbandonPayModal()
      }

      if (this.showInsufficientBalanceModal) {
        this.buildInsufficientBalanceModal()
      }

      if (this.showPaymentDialog) {
        PaymentAuthDialog({
          amount: this.getFinalPayAmount(),
          paymentMethod: this.selectedPaymentMethod,
          onCancel: (): void => {
            this.handlePaymentCancel();
          },
          onSuccess: (): void => {
            this.handlePaymentSuccess();
          }
        })
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
