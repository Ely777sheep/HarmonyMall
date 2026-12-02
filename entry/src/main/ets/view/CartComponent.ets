import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  CartItem,
  CheckoutRouteParams,
  CouponItem,
  GoodsDetailRouteParams,
  GoodsItem,
  OrderGoodsSnapshot,
  SkuOption,
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, formatPrice, RouteUrls, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { Logger } from '../utils/Logger';

const TAG: string = 'CartComponent';

@Component
export struct CartComponent {
  @Prop showBackHeader: boolean = false;
  onGoShopping: () => void = (): void => {};

  @StorageProp(StorageKeys.CART_ITEMS) cartItems: CartItem[] = [];
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.CLAIMED_COUPON_IDS) claimedCouponIds: string[] = [];
  @StorageProp(StorageKeys.USED_COUPON_IDS) usedCouponIds: string[] = [];

  @State isEditMode: boolean = false;
  @State recommendGoods: GoodsItem[] = [];

  aboutToAppear(): void {
    // 进入购物车时用最新商品数据对齐库存/价格快照，售罄条目自动取消勾选
    MallStore.syncCartStock();
    const allGoods: GoodsItem[] = MallStore.getAllGoods();
    const picks: GoodsItem[] = [];
    for (let i: number = 0; i < allGoods.length && picks.length < 8; i++) {
      if (allGoods[i].isFeatured) {
        picks.push(allGoods[i]);
      }
    }
    for (let i: number = 0; i < allGoods.length && picks.length < 8; i++) {
      if (!allGoods[i].isFeatured) {
        picks.push(allGoods[i]);
      }
    }
    this.recommendGoods = picks;
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getTotalQuantity(): number {
    let total: number = 0;
    for (let i: number = 0; i < this.cartItems.length; i++) {
      total += this.cartItems[i].quantity;
    }
    return total;
  }

  private getSelectedQuantity(): number {
    let total: number = 0;
    for (let i: number = 0; i < this.cartItems.length; i++) {
      if (this.cartItems[i].selected) {
        total += this.cartItems[i].quantity;
      }
    }
    return total;
  }

  private getSelectedKindCount(): number {
    let count: number = 0;
    for (let i: number = 0; i < this.cartItems.length; i++) {
      if (this.cartItems[i].selected) {
        count += 1;
      }
    }
    return count;
  }

  private getSelectedSubtotal(): number {
    let subtotal: number = 0;
    for (let i: number = 0; i < this.cartItems.length; i++) {
      if (this.cartItems[i].selected) {
        subtotal += this.cartItems[i].price * this.cartItems[i].quantity;
      }
    }
    return Math.round(subtotal * 100) / 100;
  }

  private getSelectableKindCount(): number {
    let count: number = 0;
    for (let i: number = 0; i < this.cartItems.length; i++) {
      if (this.cartItems[i].stock > 0) {
        count += 1;
      }
    }
    return count;
  }

  private isAllSelected(): boolean {
    if (this.cartItems.length === 0) {
      return false;
    }
    let selectableCount: number = 0;
    for (let i: number = 0; i < this.cartItems.length; i++) {
      // Sold-out rows are never selectable, so they must not block the "select all" state.
      if (this.cartItems[i].stock <= 0) {
        continue;
      }
      selectableCount += 1;
      if (!this.cartItems[i].selected) {
        return false;
      }
    }
    return selectableCount > 0;
  }

  /** 把当前勾选的购物车行转成订单快照，供券的品类范围核算使用。 */
  private getSelectedSnapshots(): OrderGoodsSnapshot[] {
    const list: OrderGoodsSnapshot[] = [];
    for (let i: number = 0; i < this.cartItems.length; i++) {
      const item: CartItem = this.cartItems[i];
      if (!item.selected || item.stock <= 0) {
        continue;
      }
      list.push({
        goodsId: item.goodsId,
        skuId: item.skuId,
        title: item.title,
        imageName: item.imageName,
        skuLabel: item.skuLabel,
        price: item.price,
        quantity: item.quantity
      });
    }
    return list;
  }

  private getEstimatedBestCoupon(subtotal: number): CouponItem | undefined {
    // 读一下两个券状态，让 ArkUI 在领券/用券后重新求值
    if (this.claimedCouponIds.length === 0 || this.usedCouponIds.length < 0) {
      return undefined;
    }
    if (subtotal <= 0) {
      return undefined;
    }
    // 传入勾选明细，让「限定品类」的券也按适用范围核算门槛，与结算页口径保持一致
    const usable: CouponItem[] = MallStore.getUsableCoupons(subtotal, this.getSelectedSnapshots());
    if (usable.length > 0) {
      return usable[0];
    }
    return undefined;
  }

  /** 券后预计可减金额（限定品类券按适用范围封顶），与结算页计算方式一致。 */
  private getEstimatedDiscount(): number {
    const cp: CouponItem | undefined = this.getEstimatedBestCoupon(this.getSelectedSubtotal());
    if (cp === undefined) {
      return 0;
    }
    const scopeSubtotal: number = MallStore.getCouponScopeSubtotal(cp, this.getSelectedSnapshots());
    return Math.max(0, Math.min(scopeSubtotal, cp.discountAmount));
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

  private quickAddRecommendGoods(goods: GoodsItem): void {
    const firstSku: SkuOption = goods.skus.length > 0 ? goods.skus[0] : {
      skuId: `${goods.id}_default`,
      color: '标准款',
      edition: '官方标配',
      price: goods.price,
      stock: goods.stock
    };
    const added: boolean = MallStore.addToCart(goods, firstSku, 1);
    if (added) {
      promptAction.showToast({ message: `已将「${goods.title.substring(0, 10)}...」加入购物车` });
    } else {
      promptAction.showToast({ message: '该商品已售罄，暂时无法加入购物车' });
    }
  }

  private handleDecreaseQuantity(item: CartItem): void {
    if (item.quantity <= 1) {
      promptAction.showToast({ message: '至少购买1件，左滑或点击管理可删除' });
      return;
    }
    MallStore.updateCartQuantity(item.cartKey, -1);
  }

  private handleIncreaseQuantity(item: CartItem): void {
    if (item.stock <= 0) {
      promptAction.showToast({ message: '该规格已售罄，无法继续加购' });
      return;
    }
    if (item.quantity >= item.stock) {
      promptAction.showToast({ message: `已达到当前库存上限（${item.stock} 件）` });
      return;
    }
    const ok: boolean = MallStore.updateCartQuantity(item.cartKey, 1);
    if (!ok) {
      promptAction.showToast({ message: '库存不足，无法继续加购' });
    }
  }

  private handleDeleteSingleItem(cartKey: string): void {
    MallStore.removeCartItem(cartKey);
    promptAction.showToast({ message: '已移出购物车' });
    if (MallStore.getCartItems().length === 0) {
      this.isEditMode = false;
    }
  }

  private handleBatchMoveToFavorites(): void {
    const selected: CartItem[] = MallStore.getSelectedCartItems();
    if (selected.length === 0) {
      promptAction.showToast({ message: '请先选择要收藏的商品' });
      return;
    }
    let addedCount: number = 0;
    for (let i: number = 0; i < selected.length; i++) {
      if (!MallStore.isFavorite(selected[i].goodsId)) {
        MallStore.toggleFavorite(selected[i].goodsId);
        addedCount += 1;
      }
    }
    promptAction.showToast({
      message: addedCount > 0 ? `已将 ${addedCount} 件商品加入收藏` : '所选商品均已在收藏夹中'
    });
  }

  private handleBatchDelete(): void {
    const selectedCount: number = this.getSelectedKindCount();
    if (selectedCount === 0) {
      promptAction.showToast({ message: '请先选择要删除的商品' });
      return;
    }
    MallStore.removeSelectedCartItems();
    promptAction.showToast({ message: `已删除 ${selectedCount} 件商品` });
    if (MallStore.getCartItems().length === 0) {
      this.isEditMode = false;
    }
  }

  private handleGoCheckout(): void {
    const selectedQty: number = this.getSelectedQuantity();
    if (selectedQty === 0) {
      promptAction.showToast({ message: '请先勾选需要结算的商品' });
      return;
    }
    const routeParams: CheckoutRouteParams = { mode: 'cart' };
    router.pushUrl({
      url: RouteUrls.CHECKOUT,
      params: routeParams
    }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to navigate to checkout: ${err.message}`);
    });
  }

  @Builder
  buildSwipeDeleteButton(cartKey: string) {
    Row() {
      Text('删除')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
    }
    .width(72)
    .height('100%')
    .backgroundColor(CommonConstants.DANGER_COLOR)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .borderRadius({ topRight: CommonConstants.CARD_RADIUS, bottomRight: CommonConstants.CARD_RADIUS })
    .onClick((): void => {
      this.handleDeleteSingleItem(cartKey);
    })
  }

  @Builder
  buildHeader() {
    Row() {
      if (this.showBackHeader) {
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
      }

      Text(`购物车(${this.getTotalQuantity()})`)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 4 })

      Blank()

      if (this.cartItems.length > 0) {
        Text(this.isEditMode ? '完成' : '管理')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getTheme().headerTextColor)
          .padding({ left: 12, right: 8, top: 6, bottom: 6 })
          .onClick((): void => {
            this.isEditMode = !this.isEditMode;
          })
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.getTheme().headerBgColor)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildFreeShippingStrip() {
    Row() {
      Image(resolveMedia('ic_truck'))
        .width(16)
        .height(16)
        .fillColor(this.getSelectedSubtotal() >= CommonConstants.FREE_SHIPPING_THRESHOLD
          ? CommonConstants.SUCCESS_COLOR
          : this.getTheme().primaryColor)
        .margin({ right: 6 })

      if (this.getSelectedSubtotal() >= CommonConstants.FREE_SHIPPING_THRESHOLD) {
        Text(`已享满¥${CommonConstants.FREE_SHIPPING_THRESHOLD}免运费优惠，为您省下¥${CommonConstants.STANDARD_SHIPPING_FEE}运费`)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.SUCCESS_COLOR)
          .layoutWeight(1)
      } else {
        Text(`满¥${CommonConstants.FREE_SHIPPING_THRESHOLD}免运费，再购 ¥${(CommonConstants.FREE_SHIPPING_THRESHOLD - this.getSelectedSubtotal()).toFixed(2)} 即可免邮`)
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .layoutWeight(1)

        Text('去凑单 >')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getTheme().primaryColor)
          .onClick((): void => {
            this.onGoShopping();
          })
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: 14, right: 14, top: 9, bottom: 9 })
    .backgroundColor(this.getSelectedSubtotal() >= CommonConstants.FREE_SHIPPING_THRESHOLD
      ? '#ECFDF3'
      : this.getTheme().primaryLightColor)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildCartItemCard(item: CartItem) {
    Column() {
      // Shop bar
      Row() {
        if (item.isSelfOperated) {
          Text('自营')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius(4)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .margin({ right: 6 })
        }
        Text(item.shopName)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)

        if (this.isEditMode) {
          Image(resolveMedia('ic_delete'))
            .width(16)
            .height(16)
            .fillColor(CommonConstants.DANGER_COLOR)
            .onClick((): void => {
              this.handleDeleteSingleItem(item.cartKey);
            })
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ bottom: 10 })

      // Main item content
      Row() {
        // Checkbox
        Column() {
          if (item.selected) {
            Image(resolveMedia('ic_check'))
              .width(13)
              .height(13)
              .fillColor('#FFFFFF')
          }
        }
        .width(22)
        .height(22)
        .borderRadius(11)
        .backgroundColor(item.selected ? this.getTheme().primaryColor : '#FFFFFF')
        .border({
          width: item.selected ? 0 : 1.5,
          color: '#CBD5E1'
        })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .margin({ right: 10 })
        .opacity(item.stock <= 0 ? 0.4 : 1)
        .onClick((): void => {
          if (item.stock <= 0) {
            promptAction.showToast({ message: '该规格已售罄，无法选中结算', duration: 1500 });
            return;
          }
          MallStore.toggleCartSelect(item.cartKey);
        })

        // Product thumbnail
        Image(resolveMedia(item.imageName))
          .width(86)
          .height(86)
          .borderRadius(10)
          .objectFit(ImageFit.Cover)
          .backgroundColor('#F8F9FB')
          .margin({ right: 10 })
          .onClick((): void => {
            this.openGoodsDetail(item.goodsId);
          })

        // Title, SKU, price & stepper
        Column() {
          Text(item.title)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .lineHeight(19)
            .onClick((): void => {
              this.openGoodsDetail(item.goodsId);
            })

          Text(item.skuLabel)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor('#F2F4F7')
            .borderRadius(6)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .margin({ top: 6 })
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          if (item.stock <= 0) {
            Text('该规格已售罄')
              .fontSize(11)
              .fontColor(CommonConstants.DANGER_COLOR)
              .backgroundColor('#FFF1F0')
              .borderRadius(6)
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .margin({ top: 6 })
          }

          Blank()

          Row() {
            Row() {
              Text('¥')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)
                .margin({ top: 3 })
              Text(item.price.toFixed(2))
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)

              if (item.originalPrice > item.price) {
                Text(`¥${formatPrice(item.originalPrice)}`)
                  .fontSize(11)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
                  .margin({ left: 5, top: 3 })
              }
            }
            .alignItems(VerticalAlign.Bottom)

            Blank()

            // Quantity stepper
            Row() {
              Text('−')
                .width(26)
                .height(26)
                .fontSize(15)
                .fontColor(item.quantity <= 1 ? '#CBD5E1' : CommonConstants.TEXT_PRIMARY)
                .textAlign(TextAlign.Center)
                .backgroundColor('#F4F5F7')
                .borderRadius({ topLeft: 6, bottomLeft: 6 })
                .onClick((): void => {
                  this.handleDecreaseQuantity(item);
                })

              Text(`${item.quantity}`)
                .width(34)
                .height(26)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .textAlign(TextAlign.Center)
                .backgroundColor('#FAFAFB')

              Text('+')
                .width(26)
                .height(26)
                .fontSize(15)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .textAlign(TextAlign.Center)
                .backgroundColor('#F4F5F7')
                .borderRadius({ topRight: 6, bottomRight: 6 })
                .onClick((): void => {
                  this.handleIncreaseQuantity(item);
                })
            }
            .border({ width: 1, color: '#E4E7EC', radius: 6 })
          }
          .width(CommonConstants.FULL_PERCENT)
          .margin({ top: 8 })
          .alignItems(VerticalAlign.Center)
        }
        .layoutWeight(1)
        .height(92)
        .alignItems(HorizontalAlign.Start)
      }
      .width(CommonConstants.FULL_PERCENT)
      .alignItems(VerticalAlign.Center)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(12)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildRecommendSection() {
    Column() {
      Row() {
        Column()
          .width(24)
          .height(1.5)
          .backgroundColor('#D0D5DD')
        Image(resolveMedia('ic_heart_fill'))
          .width(14)
          .height(14)
          .fillColor(this.getTheme().primaryColor)
          .margin({ left: 8, right: 4 })
        Text('猜你喜欢')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .margin({ right: 8 })
        Column()
          .width(24)
          .height(1.5)
          .backgroundColor('#D0D5DD')
      }
      .width(CommonConstants.FULL_PERCENT)
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .margin({ top: 18, bottom: 12 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(this.recommendGoods, (goods: GoodsItem): void => {
          Column() {
            Image(resolveMedia(goods.imageName))
              .width(CommonConstants.FULL_PERCENT)
              .height(140)
              .borderRadius({ topLeft: CommonConstants.CARD_RADIUS, topRight: CommonConstants.CARD_RADIUS })
              .objectFit(ImageFit.Cover)
              .backgroundColor('#F8F9FB')

            Column() {
              Text(goods.title)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .lineHeight(18)
                .height(36)

              Row() {
                Row() {
                  Text('¥')
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.getTheme().priceColor)
                    .margin({ top: 3 })
                  Text(`${formatPrice(goods.price)}`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.getTheme().priceColor)
                }
                .alignItems(VerticalAlign.Bottom)

                Blank()

                Row() {
                  Image(resolveMedia('ic_cart'))
                    .width(14)
                    .height(14)
                    .fillColor('#FFFFFF')
                }
                .width(28)
                .height(28)
                .borderRadius(14)
                .backgroundColor(this.getTheme().primaryColor)
                .justifyContent(FlexAlign.Center)
                .onClick((): void => {
                  this.quickAddRecommendGoods(goods);
                })
              }
              .width(CommonConstants.FULL_PERCENT)
              .margin({ top: 8 })
              .alignItems(VerticalAlign.Center)
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(10)
            .alignItems(HorizontalAlign.Start)
          }
          .width('48.5%')
          .backgroundColor(CommonConstants.CARD_BG_COLOR)
          .borderRadius(CommonConstants.CARD_RADIUS)
          .margin({ bottom: 10 })
          .onClick((): void => {
            this.openGoodsDetail(goods.id);
          })
        }, (goods: GoodsItem): string => `cart_rec_${goods.id}`)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: 12, right: 12, bottom: 20 })
  }

  @Builder
  buildEmptyState() {
    Scroll() {
      Column() {
        Column() {
          Column() {
            Image(resolveMedia('empty_cart'))
              .width(150)
              .height(120)
              .objectFit(ImageFit.Contain)
              .margin({ top: 24, bottom: 12 })

            Text('购物车空空如也')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Text('去发现精选爆款与限时秒杀好物吧')
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_SECONDARY)
              .margin({ top: 6, bottom: 18 })

            Button('去逛逛')
              .width(140)
              .height(40)
              .borderRadius(20)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getTheme().primaryColor)
              .onClick((): void => {
                this.onGoShopping();
              })
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ bottom: 24 })
          .backgroundColor(CommonConstants.CARD_BG_COLOR)
          .borderRadius(CommonConstants.CARD_RADIUS)
          .alignItems(HorizontalAlign.Center)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 12, right: 12, top: 12 })

        this.buildRecommendSection()
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  buildBottomCheckoutBar() {
    Row() {
      // Select-All control
      Row() {
        Column() {
          if (this.isAllSelected()) {
            Image(resolveMedia('ic_check'))
              .width(13)
              .height(13)
              .fillColor('#FFFFFF')
          }
        }
        .width(22)
        .height(22)
        .borderRadius(11)
        .backgroundColor(this.isAllSelected() ? this.getTheme().primaryColor : '#FFFFFF')
        .border({
          width: this.isAllSelected() ? 0 : 1.5,
          color: '#CBD5E1'
        })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)

        Text('全选')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .margin({ left: 6 })
      }
      .onClick((): void => {
        if (this.getSelectableKindCount() === 0) {
          promptAction.showToast({ message: '购物车商品均已售罄，暂无可结算商品', duration: 1500 });
          return;
        }
        MallStore.toggleCartSelectAll(!this.isAllSelected());
      })

      Blank()

      if (this.isEditMode) {
        Row({ space: 8 }) {
          Button('移入收藏')
            .height(36)
            .borderRadius(18)
            .fontSize(13)
            .fontColor(this.getTheme().primaryColor)
            .backgroundColor(this.getTheme().primaryLightColor)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.handleBatchMoveToFavorites();
            })

          Button(`删除所选(${this.getSelectedKindCount()})`)
            .height(36)
            .borderRadius(18)
            .fontSize(13)
            .fontColor('#FFFFFF')
            .backgroundColor(CommonConstants.DANGER_COLOR)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.handleBatchDelete();
            })
        }
      } else {
        Row() {
          Column() {
            Row() {
              Text('合计: ')
                .fontSize(12)
                .fontColor(CommonConstants.TEXT_SECONDARY)
              Text('¥')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)
                .margin({ top: 3 })
              Text(this.getSelectedSubtotal().toFixed(2))
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)
            }
            .alignItems(VerticalAlign.Bottom)

            if (this.getEstimatedBestCoupon(this.getSelectedSubtotal()) !== undefined) {
              Text(`券后预计减 ¥${formatPrice(this.getEstimatedDiscount())}`)
                .fontSize(10)
                .fontColor(this.getTheme().primaryColor)
                .margin({ top: 2 })
            } else {
              Text(this.getSelectedSubtotal() >= CommonConstants.FREE_SHIPPING_THRESHOLD ? '已享免运费' : '不含运费')
                .fontSize(10)
                .fontColor(CommonConstants.TEXT_MUTED)
                .margin({ top: 2 })
            }
          }
          .alignItems(HorizontalAlign.End)
          .margin({ right: 10 })

          Button(`去结算(${this.getSelectedQuantity()})`)
            .height(40)
            .borderRadius(20)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getSelectedQuantity() > 0 ? this.getTheme().primaryColor : '#CBD5E1')
            .padding({ left: 18, right: 18 })
            .onClick((): void => {
              this.handleGoCheckout();
            })
        }
        .alignItems(VerticalAlign.Center)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(62)
    .padding({ left: 14, right: 14 })
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .border({ width: { top: 1 }, color: CommonConstants.DIVIDER_COLOR })
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Column() {
      this.buildHeader()

      if (this.cartItems.length === 0) {
        this.buildEmptyState()
      } else {
        this.buildFreeShippingStrip()

        List({ space: 10 }) {
          ForEach(this.cartItems, (item: CartItem): void => {
            ListItem() {
              this.buildCartItemCard(item)
            }
            .swipeAction({
              end: {
                builder: (): void => {
                  this.buildSwipeDeleteButton(item.cartKey);
                }
              }
            })
          }, (item: CartItem): string => `${item.cartKey}_${item.quantity}_${item.selected}_${item.stock}`)

          ListItem() {
            Text('左滑商品卡片可快速删除')
              .width(CommonConstants.FULL_PERCENT)
              .fontSize(11)
              .fontColor(CommonConstants.TEXT_MUTED)
              .textAlign(TextAlign.Center)
              .padding({ top: 6, bottom: 16 })
          }
        }
        .layoutWeight(1)
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 12, right: 12, top: 10 })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        this.buildBottomCheckoutBar()
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }
}
