import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  GoodsDetailRouteParams,
  LogisticsNode,
  OrderGoodsSnapshot,
  OrderItem,
  OrderListRouteParams,
  OrderStatus,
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

const TAG: string = 'OrderListPage';

interface OrderTabMeta {
  index: number;
  title: string;
}

@Entry
@Component
struct OrderListPage {
  @StorageProp(StorageKeys.ORDERS) orders: OrderItem[] = [];
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.USER_PROFILE) userProfile: UserProfile = MallStore.getUserProfile();

  @State currentTabIndex: number = 0;

  // Payment state for PENDING_PAY order
  @State payingOrder: OrderItem | undefined = undefined;
  @State payingMethod: PaymentMethod = PaymentMethod.BALANCE;
  @State showPaymentDialog: boolean = false;

  // Logistics Timeline modal
  @State logisticsOrder: OrderItem | undefined = undefined;

  // Review modal
  @State reviewingOrder: OrderItem | undefined = undefined;
  @State reviewRating: number = 5;
  @State reviewContent: string = '';
  @State selectedReviewTags: string[] = ['物流超快', '品质极佳'];

  // Refund modal
  @State refundingOrder: OrderItem | undefined = undefined;
  @State selectedRefundReason: string = '不想要了';

  // 二次确认弹窗（删除订单 / 取消订单 / 确认收货）
  @State confirmOrder: OrderItem | undefined = undefined;
  @State confirmKind: string = '';

  private readonly tabs: OrderTabMeta[] = [
    { index: 0, title: '全部' },
    { index: 1, title: '待付款' },
    { index: 2, title: '待发货' },
    { index: 3, title: '待收货' },
    { index: 4, title: '待评价' },
    { index: 5, title: '售后' }
  ];

  private readonly starValues: number[] = [1, 2, 3, 4, 5];
  private readonly reviewTagPool: string[] = [
    '物流超快',
    '品质极佳',
    '性价比高',
    '外观惊艳',
    '包装精美',
    '客服贴心'
  ];
  private readonly refundReasons: string[] = [
    '不想要了',
    '规格拍错',
    '发货太慢',
    '质量问题'
  ];

  aboutToAppear(): void {
    const params: OrderListRouteParams | undefined = router.getParams() as OrderListRouteParams | undefined;
    if (params !== undefined && params !== null && params.initialTabIndex !== undefined &&
      params.initialTabIndex >= 0 && params.initialTabIndex <= 5) {
      this.currentTabIndex = params.initialTabIndex;
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getFilteredOrders(): OrderItem[] {
    if (this.currentTabIndex === 0) {
      return this.orders;
    }
    const result: OrderItem[] = [];
    for (let i: number = 0; i < this.orders.length; i++) {
      const order: OrderItem = this.orders[i];
      if (this.currentTabIndex === 1 && order.status === OrderStatus.PENDING_PAY) {
        result.push(order);
      } else if (this.currentTabIndex === 2 && order.status === OrderStatus.PENDING_SHIP) {
        result.push(order);
      } else if (this.currentTabIndex === 3 && order.status === OrderStatus.PENDING_RECEIVE) {
        result.push(order);
      } else if (this.currentTabIndex === 4 && order.status === OrderStatus.PENDING_REVIEW) {
        result.push(order);
      } else if (this.currentTabIndex === 5 && order.status === OrderStatus.AFTER_SALE) {
        result.push(order);
      }
    }
    return result;
  }

  private getTabCount(tabIndex: number): number {
    if (tabIndex === 0) {
      return this.orders.length;
    }
    let count: number = 0;
    for (let i: number = 0; i < this.orders.length; i++) {
      const st: OrderStatus = this.orders[i].status;
      if ((tabIndex === 1 && st === OrderStatus.PENDING_PAY) ||
        (tabIndex === 2 && st === OrderStatus.PENDING_SHIP) ||
        (tabIndex === 3 && st === OrderStatus.PENDING_RECEIVE) ||
        (tabIndex === 4 && st === OrderStatus.PENDING_REVIEW) ||
        (tabIndex === 5 && st === OrderStatus.AFTER_SALE)) {
        count += 1;
      }
    }
    return count;
  }

  private getStatusLabel(status: OrderStatus): string {
    switch (status) {
      case OrderStatus.PENDING_PAY:
        return '待付款';
      case OrderStatus.PENDING_SHIP:
        return '待发货';
      case OrderStatus.PENDING_RECEIVE:
        return '待收货';
      case OrderStatus.PENDING_REVIEW:
        return '待评价';
      case OrderStatus.COMPLETED:
        return '已完成';
      case OrderStatus.AFTER_SALE:
        return '售后/退款中';
      case OrderStatus.CANCELLED:
        return '已取消';
      default:
        return '处理中';
    }
  }

  private getStatusColor(status: OrderStatus): string {
    switch (status) {
      case OrderStatus.PENDING_PAY:
        return CommonConstants.WARNING_COLOR;
      case OrderStatus.PENDING_SHIP:
        return '#0A59F7';
      case OrderStatus.PENDING_RECEIVE:
        return this.getTheme().primaryColor;
      case OrderStatus.PENDING_REVIEW:
        return '#7A5AF8';
      case OrderStatus.COMPLETED:
        return CommonConstants.SUCCESS_COLOR;
      case OrderStatus.AFTER_SALE:
        return CommonConstants.DANGER_COLOR;
      default:
        return CommonConstants.TEXT_MUTED;
    }
  }

  private getPaymentMethodText(method: PaymentMethod): string {
    switch (method) {
      case PaymentMethod.BALANCE:
        return '账户余额';
      case PaymentMethod.HUAWEI_PAY:
        return '华为支付';
      case PaymentMethod.BANK_CARD:
        return '银行卡快捷';
      default:
        return '模拟快捷支付';
    }
  }

  private getOrderTotalQuantity(order: OrderItem): number {
    let total: number = 0;
    for (let i: number = 0; i < order.items.length; i++) {
      total += order.items[i].quantity;
    }
    return total;
  }

  private openGoodsDetail(goodsId: string): void {
    const params: GoodsDetailRouteParams = { goodsId: goodsId };
    router.pushUrl({
      url: RouteUrls.GOODS_DETAIL,
      params: params
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open goods detail: ${err.message}`);
    });
  }

  private handleStartPay(order: OrderItem): void {
    let methodToUse: PaymentMethod = order.paymentMethod;
    if (methodToUse === PaymentMethod.BALANCE && this.userProfile.balance < order.totalAmount) {
      methodToUse = PaymentMethod.HUAWEI_PAY;
      promptAction.showToast({ message: '账户余额不足，已自动切换为华为支付' });
    }
    this.payingOrder = order;
    this.payingMethod = methodToUse;
    this.showPaymentDialog = true;
  }

  private handlePaySuccess(): void {
    this.showPaymentDialog = false;
    if (this.payingOrder === undefined) {
      return;
    }
    const ok: boolean = MallStore.payOrder(this.payingOrder.orderId, this.payingMethod);
    this.payingOrder = undefined;
    if (ok) {
      promptAction.showToast({ message: '付款成功！订单已进入待发货状态' });
    } else {
      promptAction.showToast({ message: '付款未能完成，请检查余额或订单状态' });
    }
  }

  private handleCancelOrder(order: OrderItem): void {
    this.confirmOrder = order;
    this.confirmKind = 'cancel';
  }

  private handleSimulateShip(order: OrderItem): void {
    MallStore.simulateShipOrder(order.orderId);
    promptAction.showToast({ message: '模拟发货成功！可前往“待收货”查看物流' });
  }

  private handleConfirmReceipt(order: OrderItem): void {
    this.confirmOrder = order;
    this.confirmKind = 'receipt';
  }

  private getConfirmTitle(): string {
    if (this.confirmKind === 'delete') {
      return '确认删除订单？';
    }
    if (this.confirmKind === 'cancel') {
      return '确认取消订单？';
    }
    return '确认已收到货？';
  }

  private getConfirmDesc(): string {
    if (this.confirmKind === 'delete') {
      return '删除后该订单记录将不可恢复，订单内的商品与物流信息也会一并移除。';
    }
    if (this.confirmKind === 'cancel') {
      return '取消后订单将关闭，占用的库存与优惠券会立即释放，无法恢复。';
    }
    return '确认收货后订单将进入待评价状态，请确保已收到全部商品。';
  }

  private handleConfirmAction(): void {
    const target: OrderItem | undefined = this.confirmOrder;
    const kind: string = this.confirmKind;
    this.confirmOrder = undefined;
    this.confirmKind = '';
    if (target === undefined) {
      return;
    }
    if (kind === 'delete') {
      MallStore.deleteOrder(target.orderId);
      promptAction.showToast({ message: '订单记录已删除' });
    } else if (kind === 'cancel') {
      MallStore.cancelOrder(target.orderId);
      promptAction.showToast({ message: '订单已取消' });
    } else {
      MallStore.confirmReceipt(target.orderId);
      promptAction.showToast({ message: '已确认收货，快去发表评价赢积分吧' });
    }
  }

  private handleReorder(order: OrderItem): void {
    const addedCount: number = MallStore.reorderToCart(order);
    if (addedCount === 0) {
      promptAction.showToast({ message: '订单内商品均已售罄，无法再次购买' });
      return;
    }
    if (addedCount < order.items.length) {
      promptAction.showToast({ message: `部分商品已售罄，已加入 ${addedCount} 件到购物车` });
    } else {
      promptAction.showToast({ message: '已将订单商品重新加入购物车' });
    }
    router.pushUrl({
      url: RouteUrls.CART
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to navigate to cart: ${err.message}`);
    });
  }

  private handleDeleteOrder(order: OrderItem): void {
    this.confirmOrder = order;
    this.confirmKind = 'delete';
  }

  private openReviewModal(order: OrderItem): void {
    this.reviewingOrder = order;
    this.reviewRating = 5;
    this.reviewContent = '';
    this.selectedReviewTags = ['物流超快', '品质极佳'];
  }

  private toggleReviewTag(tag: string): void {
    const next: string[] = this.selectedReviewTags.slice();
    const idx: number = next.indexOf(tag);
    if (idx >= 0) {
      next.splice(idx, 1);
    } else {
      next.push(tag);
    }
    this.selectedReviewTags = next;
  }

  private handleSubmitReview(): void {
    if (this.reviewingOrder === undefined) {
      return;
    }
    const text: string = this.reviewContent.trim();
    const finalContent: string = text.length > 0 ? text : '商品质量非常满意，物流速度快，五星好评推荐！';
    const firstItem: OrderGoodsSnapshot | undefined =
      this.reviewingOrder.items.length > 0 ? this.reviewingOrder.items[0] : undefined;

    if (firstItem !== undefined) {
      const added: boolean = MallStore.addReview(
        firstItem.goodsId,
        this.reviewRating,
        firstItem.skuLabel,
        finalContent,
        this.selectedReviewTags,
        this.reviewingOrder.orderId
      );
      if (!added) {
        this.reviewingOrder = undefined;
        promptAction.showToast({ message: '该订单已评价过，无法重复提交', duration: 1800 });
        return;
      }
    }
    this.reviewingOrder = undefined;
    promptAction.showToast({ message: '评价发布成功！恭喜获得 +15 会员积分' });
  }

  private openRefundModal(order: OrderItem): void {
    this.refundingOrder = order;
    this.selectedRefundReason = '不想要了';
  }

  private handleSubmitRefund(): void {
    if (this.refundingOrder === undefined) {
      return;
    }
    MallStore.applyRefund(this.refundingOrder.orderId, this.selectedRefundReason);
    this.refundingOrder = undefined;
    promptAction.showToast({ message: '退款售后申请已提交，客服将优先处理' });
  }

  private getLogisticsNodes(): LogisticsNode[] {
    if (this.logisticsOrder === undefined) {
      return [];
    }
    return this.logisticsOrder.logistics;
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

      Text('我的订单')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 6 })

      Blank()

      Text(`共 ${this.orders.length} 笔`)
        .fontSize(12)
        .fontColor(this.getTheme().headerTextColor)
        .opacity(0.9)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 10, right: 14 })
    .backgroundColor(this.getTheme().headerBgColor)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildFilterTabs() {
    Row() {
      ForEach(this.tabs, (tab: OrderTabMeta): void => {
        Column() {
          Row({ space: 2 }) {
            Text(tab.title)
              .fontSize(13)
              .fontWeight(this.currentTabIndex === tab.index ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.currentTabIndex === tab.index
                ? this.getTheme().primaryColor
                : CommonConstants.TEXT_SECONDARY)

            if (tab.index > 0 && this.getTabCount(tab.index) > 0) {
              Text(`${this.getTabCount(tab.index)}`)
                .fontSize(9)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .backgroundColor(this.getTheme().badgeBgColor)
                .borderRadius(7)
                .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            }
          }
          .alignItems(VerticalAlign.Center)

          Column()
            .width(22)
            .height(3)
            .borderRadius(1.5)
            .backgroundColor(this.currentTabIndex === tab.index ? this.getTheme().primaryColor : Color.Transparent)
            .margin({ top: 6 })
        }
        .layoutWeight(1)
        .padding({ top: 10, bottom: 6 })
        .alignItems(HorizontalAlign.Center)
        .onClick((): void => {
          this.currentTabIndex = tab.index;
        })
      }, (tab: OrderTabMeta): string => `ord_tab_${tab.index}_${this.getTabCount(tab.index)}`)
    }
    .width(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .border({ width: { bottom: 1 }, color: CommonConstants.DIVIDER_COLOR })
  }

  @Builder
  buildOrderCard(order: OrderItem) {
    Column() {
      // Order header
      Row() {
        Text(`订单号 ${order.orderId}`)
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)

        Text(this.getStatusLabel(order.status))
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getStatusColor(order.status))
          .margin({ left: 8 })
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ bottom: 10 })

      // Goods snapshots
      Column({ space: 10 }) {
        ForEach(order.items, (snap: OrderGoodsSnapshot, idx: number): void => {
          Row() {
            Image(resolveMedia(snap.imageName))
              .width(72)
              .height(72)
              .borderRadius(8)
              .objectFit(ImageFit.Cover)
              .backgroundColor('#F8F9FB')
              .margin({ right: 10 })

            Column() {
              Text(snap.title)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .lineHeight(19)

              Text(snap.skuLabel)
                .fontSize(11)
                .fontColor(CommonConstants.TEXT_SECONDARY)
                .margin({ top: 4 })

              Row() {
                Text(`¥${snap.price.toFixed(2)}`)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(CommonConstants.TEXT_PRIMARY)

                Blank()

                Text(`x${snap.quantity}`)
                  .fontSize(12)
                  .fontColor(CommonConstants.TEXT_MUTED)
              }
              .width(CommonConstants.FULL_PERCENT)
              .margin({ top: 6 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width(CommonConstants.FULL_PERCENT)
          .alignItems(VerticalAlign.Top)
          .onClick((): void => {
            this.openGoodsDetail(snap.goodsId);
          })
        }, (snap: OrderGoodsSnapshot, idx: number): string => `${order.orderId}_it_${idx}_${snap.skuId}`)
      }
      .width(CommonConstants.FULL_PERCENT)

      // Refund reason banner if AFTER_SALE
      if (order.status === OrderStatus.AFTER_SALE && order.refundReason.length > 0) {
        Row() {
          Text(`售后原因：${order.refundReason}`)
            .fontSize(12)
            .fontColor(CommonConstants.DANGER_COLOR)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor('#FEF3F2')
        .borderRadius(6)
        .margin({ top: 10 })
      }

      // Meta & total amount row
      Row() {
        Text(`${order.createTime} · ${this.getPaymentMethodText(order.paymentMethod)}`)
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_MUTED)
          .layoutWeight(1)

        Text(`共${this.getOrderTotalQuantity(order)}件  ${order.status === OrderStatus.PENDING_PAY ? '应付' : '实付'} `)
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)

        Text(`¥${order.totalAmount.toFixed(2)}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getTheme().priceColor)
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ top: 12 })
      .alignItems(VerticalAlign.Bottom)

      Divider()
        .color(CommonConstants.DIVIDER_COLOR)
        .margin({ top: 10, bottom: 10 })

      // Status-appropriate action buttons
      Row({ space: 8 }) {
        Blank()

        if (order.status === OrderStatus.PENDING_PAY) {
          Button('取消订单')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor('#F2F4F7')
            .padding({ left: 12, right: 12 })
            .onClick((): void => {
              this.handleCancelOrder(order);
            })

          Button('立即付款')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.handleStartPay(order);
            })
        } else if (order.status === OrderStatus.PENDING_SHIP) {
          Button('申请退款')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor('#F2F4F7')
            .padding({ left: 12, right: 12 })
            .onClick((): void => {
              this.openRefundModal(order);
            })

          Button('模拟发货')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.handleSimulateShip(order);
            })
        } else if (order.status === OrderStatus.PENDING_RECEIVE) {
          Button('申请退款')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor('#F2F4F7')
            .padding({ left: 10, right: 10 })
            .onClick((): void => {
              this.openRefundModal(order);
            })

          Button('查看物流')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontColor(this.getTheme().primaryColor)
            .backgroundColor(this.getTheme().primaryLightColor)
            .padding({ left: 12, right: 12 })
            .onClick((): void => {
              this.logisticsOrder = order;
            })

          Button('确认收货')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.handleConfirmReceipt(order);
            })
        } else if (order.status === OrderStatus.PENDING_REVIEW) {
          Button('再来一单')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .backgroundColor('#F2F4F7')
            .padding({ left: 12, right: 12 })
            .onClick((): void => {
              this.handleReorder(order);
            })

          Button('发表评价')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.openReviewModal(order);
            })
        } else {
          Button('删除订单')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor('#F2F4F7')
            .padding({ left: 12, right: 12 })
            .onClick((): void => {
              this.handleDeleteOrder(order);
            })

          if (order.trackingNo.length > 0) {
            Button('查看物流')
              .height(32)
              .borderRadius(16)
              .fontSize(12)
              .fontColor(this.getTheme().primaryColor)
              .backgroundColor(this.getTheme().primaryLightColor)
              .padding({ left: 12, right: 12 })
              .onClick((): void => {
                this.logisticsOrder = order;
              })
          }

          Button('再来一单')
            .height(32)
            .borderRadius(16)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.handleReorder(order);
            })
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .alignItems(VerticalAlign.Center)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildLogisticsModal() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.logisticsOrder = undefined;
        })

      Column() {
        Row() {
          Row() {
            Image(resolveMedia('ic_truck'))
              .width(20)
              .height(20)
              .fillColor(this.getTheme().primaryColor)
              .margin({ right: 8 })
            Text('物流轨迹详情')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
          }

          Blank()

          Text('关闭')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .onClick((): void => {
              this.logisticsOrder = undefined;
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)

        // Carrier & Tracking header card
        Column({ space: 6 }) {
          Row() {
            Text(this.logisticsOrder?.carrier ?? '顺丰速运')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Blank()

            Text(`运单号：${this.logisticsOrder?.trackingNo ?? '待生成'}`)
              .fontSize(12)
              .fontColor(this.getTheme().primaryColor)
          }
          .width(CommonConstants.FULL_PERCENT)

          Text(`收件人：${this.logisticsOrder?.address.receiverName ?? ''}  ${this.logisticsOrder?.address.phone ?? ''}`)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .width(CommonConstants.FULL_PERCENT)

          Text(`地址：${this.logisticsOrder?.address.province ?? ''}${this.logisticsOrder?.address.city ?? ''}${this.logisticsOrder?.address.district ?? ''} ${this.logisticsOrder?.address.detailAddress ?? ''}`)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .width(CommonConstants.FULL_PERCENT)
        }
        .width('92%')
        .padding(12)
        .backgroundColor('#F8F9FB')
        .borderRadius(10)
        .margin({ top: 12, bottom: 10 })

        // Timeline nodes
        Scroll() {
          Column() {
            ForEach(this.getLogisticsNodes(), (node: LogisticsNode, idx: number): void => {
              Row() {
                Column() {
                  Column()
                    .width(idx === 0 ? 12 : 9)
                    .height(idx === 0 ? 12 : 9)
                    .borderRadius(6)
                    .backgroundColor(idx === 0 ? this.getTheme().primaryColor : '#CBD5E1')
                    .margin({ top: 4 })

                  if (idx < this.getLogisticsNodes().length - 1) {
                    Column()
                      .width(2)
                      .height(54)
                      .backgroundColor('#E4E7EC')
                      .margin({ top: 4 })
                  }
                }
                .width(22)
                .alignItems(HorizontalAlign.Center)

                Column() {
                  Row() {
                    Text(node.statusTitle)
                      .fontSize(14)
                      .fontWeight(idx === 0 ? FontWeight.Bold : FontWeight.Medium)
                      .fontColor(idx === 0 ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY)
                    Blank()
                    Text(node.location)
                      .fontSize(11)
                      .fontColor(CommonConstants.TEXT_MUTED)
                  }
                  .width(CommonConstants.FULL_PERCENT)

                  Text(node.description)
                    .fontSize(12)
                    .fontColor(CommonConstants.TEXT_SECONDARY)
                    .lineHeight(18)
                    .margin({ top: 4 })

                  Text(node.time)
                    .fontSize(11)
                    .fontColor(CommonConstants.TEXT_MUTED)
                    .margin({ top: 4, bottom: 14 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 8 })
              }
              .width(CommonConstants.FULL_PERCENT)
              .alignItems(VerticalAlign.Top)
            }, (node: LogisticsNode, idx: number): string => `log_node_${idx}_${node.time}`)
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 16, right: 16, top: 6, bottom: 16 })
        }
        .constraintSize({ maxHeight: 320 })
        .scrollBar(BarState.Off)
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildReviewModal() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.reviewingOrder = undefined;
        })

      Column() {
        Row() {
          Text('发表商品评价')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)

          Blank()

          Text('取消')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .onClick((): void => {
              this.reviewingOrder = undefined;
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)

        Column({ space: 14 }) {
          if ((this.reviewingOrder?.items.length ?? 0) > 0) {
            Row() {
              Image(resolveMedia(this.reviewingOrder?.items[0].imageName ?? 'goods_featured_1'))
                .width(52)
                .height(52)
                .borderRadius(8)
                .objectFit(ImageFit.Cover)
                .margin({ right: 10 })

              Column() {
                Text(this.reviewingOrder?.items[0].title ?? '')
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(this.reviewingOrder?.items[0].skuLabel ?? '')
                  .fontSize(11)
                  .fontColor(CommonConstants.TEXT_SECONDARY)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width(CommonConstants.FULL_PERCENT)
          }

          // Star rating picker
          Row() {
            Text('商品评分')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(CommonConstants.TEXT_PRIMARY)
              .margin({ right: 14 })

            Row({ space: 8 }) {
              ForEach(this.starValues, (star: number): void => {
                Image(resolveMedia('ic_star'))
                  .width(26)
                  .height(26)
                  .fillColor(star <= this.reviewRating ? CommonConstants.WARNING_COLOR : '#D0D5DD')
                  .onClick((): void => {
                    this.reviewRating = star;
                  })
              }, (star: number): string => `rv_star_${star}`)
            }

            Blank()

            Text(`${this.reviewRating}.0 分`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.WARNING_COLOR)
          }
          .width(CommonConstants.FULL_PERCENT)
          .alignItems(VerticalAlign.Center)

          // Impression tag chips
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.reviewTagPool, (tag: string): void => {
              Text(tag)
                .fontSize(12)
                .fontColor(this.selectedReviewTags.indexOf(tag) >= 0 ? '#FFFFFF' : CommonConstants.TEXT_SECONDARY)
                .backgroundColor(this.selectedReviewTags.indexOf(tag) >= 0
                  ? this.getTheme().primaryColor
                  : '#F2F4F7')
                .borderRadius(14)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .margin({ right: 8, bottom: 8 })
                .onClick((): void => {
                  this.toggleReviewTag(tag);
                })
            }, (tag: string): string => `rv_tag_${tag}_${this.selectedReviewTags.indexOf(tag) >= 0}`)
          }
          .width(CommonConstants.FULL_PERCENT)

          TextArea({ placeholder: '分享您的使用感受，优质评价可获得 +15 会员积分奖励...', text: this.reviewContent })
            .width(CommonConstants.FULL_PERCENT)
            .height(96)
            .fontSize(13)
            .backgroundColor('#F8F9FB')
            .borderRadius(10)
            .padding(10)
            .onChange((val: string): void => {
              this.reviewContent = val;
            })

          Button('提交评价 (+15积分)')
            .width(CommonConstants.FULL_PERCENT)
            .height(44)
            .borderRadius(22)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .onClick((): void => {
              this.handleSubmitReview();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding(16)
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildConfirmModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.confirmOrder = undefined;
          this.confirmKind = '';
        })

      Column({ space: 14 }) {
        Text(this.getConfirmTitle())
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text(this.getConfirmDesc())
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
              this.confirmOrder = undefined;
              this.confirmKind = '';
            })

          Button('确认')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(this.confirmKind === 'receipt' ? this.getTheme().primaryColor : CommonConstants.DANGER_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.handleConfirmAction();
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
  buildRefundModal() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.refundingOrder = undefined;
        })

      Column() {
        Row() {
          Text('申请售后 / 退款')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)

          Blank()

          Text('取消')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .onClick((): void => {
              this.refundingOrder = undefined;
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)

        Column({ space: 10 }) {
          Text(`退款金额：¥${(this.refundingOrder?.totalAmount ?? 0).toFixed(2)}`)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTheme().priceColor)
            .width(CommonConstants.FULL_PERCENT)
            .margin({ bottom: 4 })

          Text('请选择退款原因：')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .width(CommonConstants.FULL_PERCENT)

          ForEach(this.refundReasons, (reason: string): void => {
            Row() {
              Text(reason)
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_PRIMARY)
              Blank()
              Column() {
                if (this.selectedRefundReason === reason) {
                  Image(resolveMedia('ic_check'))
                    .width(12)
                    .height(12)
                    .fillColor('#FFFFFF')
                }
              }
              .width(20)
              .height(20)
              .borderRadius(10)
              .backgroundColor(this.selectedRefundReason === reason ? this.getTheme().primaryColor : '#FFFFFF')
              .border({
                width: this.selectedRefundReason === reason ? 0 : 1.5,
                color: '#CBD5E1'
              })
              .justifyContent(FlexAlign.Center)
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(12)
            .borderRadius(10)
            .backgroundColor(this.selectedRefundReason === reason ? this.getTheme().primaryLightColor : '#F8F9FB')
            .onClick((): void => {
              this.selectedRefundReason = reason;
            })
          }, (reason: string): string => `refund_reason_${reason}`)

          Button('提交退款申请')
            .width(CommonConstants.FULL_PERCENT)
            .height(44)
            .borderRadius(22)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(CommonConstants.DANGER_COLOR)
            .margin({ top: 8 })
            .onClick((): void => {
              this.handleSubmitRefund();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding(16)
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack() {
      Column() {
        this.buildTopBar()
        this.buildFilterTabs()

        if (this.getFilteredOrders().length === 0) {
          Column() {
            Image(resolveMedia('empty_order'))
              .width(146)
              .height(124)
              .objectFit(ImageFit.Contain)
              .margin({ top: 64, bottom: 14 })

            Text('暂无相关订单')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Text('去挑选心仪的鸿蒙优品吧')
              .fontSize(13)
              .fontColor(CommonConstants.TEXT_SECONDARY)
              .margin({ top: 6, bottom: 20 })

            Button('去逛逛')
              .width(136)
              .height(40)
              .borderRadius(20)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getTheme().primaryColor)
              .onClick((): void => {
                AppStorage.setOrCreate<number>(StorageKeys.MAIN_TAB_INDEX, 0);
                router.back();
              })
          }
          .layoutWeight(1)
          .width(CommonConstants.FULL_PERCENT)
          .alignItems(HorizontalAlign.Center)
        } else {
          List({ space: 10 }) {
            ForEach(this.getFilteredOrders(), (order: OrderItem): void => {
              ListItem() {
                this.buildOrderCard(order)
              }
            }, (order: OrderItem): string => `ord_${order.orderId}_${order.status}_${order.logistics.length}`)
          }
          .layoutWeight(1)
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 12, right: 12, top: 12, bottom: 20 })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      if (this.logisticsOrder !== undefined) {
        this.buildLogisticsModal()
      }

      if (this.reviewingOrder !== undefined) {
        this.buildReviewModal()
      }

      if (this.refundingOrder !== undefined) {
        this.buildRefundModal()
      }

      if (this.confirmOrder !== undefined) {
        this.buildConfirmModal()
      }

      if (this.showPaymentDialog && this.payingOrder !== undefined) {
        PaymentAuthDialog({
          amount: this.payingOrder.totalAmount,
          paymentMethod: this.payingMethod,
          onCancel: (): void => {
            this.showPaymentDialog = false;
            this.payingOrder = undefined;
            promptAction.showToast({ message: '已取消支付' });
          },
          onSuccess: (): void => {
            this.handlePaySuccess();
          }
        })
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
