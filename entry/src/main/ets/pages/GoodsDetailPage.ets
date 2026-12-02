import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  CartItem,
  CheckoutRouteParams,
  CouponItem,
  GoodsDetailRouteParams,
  GoodsItem,
  ProductReview,
  ProductSpecItem,
  SkuOption,
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, formatPrice, resolveMedia, RouteUrls, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { SkuSelectorSheet } from '../view/SkuSelectorSheet';
import { ServiceChatSheet } from '../view/ServiceChatSheet';
import { Logger } from '../utils/Logger';

const TAG: string = 'GoodsDetailPage';

interface ReviewFilterOption {
  key: string;
  label: string;
}

const REVIEW_FILTERS: ReviewFilterOption[] = [
  { key: 'all', label: '全部' },
  { key: 'good', label: '好评' },
  { key: 'image', label: '有图' },
  { key: 'followup', label: '追评' }
];

const STAR_NUMBERS: number[] = [1, 2, 3, 4, 5];

const REVIEW_PRESET_TAGS: string[] = [
  '物流很快',
  '品质出众',
  '性价比高',
  '包装精美',
  '客服热情'
];

@Entry
@Component
struct GoodsDetailPage {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.CART_TOTAL_COUNT) cartTotalCount: number = 0;
  @StorageProp(StorageKeys.REVIEWS) allReviews: ProductReview[] = [];
  @StorageProp(StorageKeys.FAVORITE_IDS) favoriteIds: string[] = [];
  @StorageProp(StorageKeys.CLAIMED_COUPON_IDS) claimedCouponIds: string[] = [];
  @StorageProp(StorageKeys.CURRENT_CITY) currentCity: string = CommonConstants.DEFAULT_CITY;

  @State goods: GoodsItem = new GoodsItem();
  @State currentImageIndex: number = 0;
  @State selectedSku: SkuOption = {
    skuId: '',
    color: '默认',
    edition: '官方标配',
    price: 0,
    stock: 99
  };
  @State selectedQuantity: number = 1;

  @State showSkuSheet: boolean = false;
  @State skuActionMode: string = 'both';
  @State showServiceSheet: boolean = false;
  @State showCouponSheet: boolean = false;
  @State showWriteReviewModal: boolean = false;

  @State reviewFilter: string = 'all';
  @State draftRating: number = 5;
  @State draftContent: string = '';
  @State draftTags: string[] = ['物流很快'];

  @State coupons: CouponItem[] = [];

  aboutToAppear(): void {
    const params: GoodsDetailRouteParams | undefined = router.getParams() as GoodsDetailRouteParams | undefined;
    let targetGoods: GoodsItem | undefined = undefined;
    if (params !== undefined && params !== null && params.goodsId !== undefined && params.goodsId.length > 0) {
      targetGoods = MallStore.getGoodsById(params.goodsId);
    }
    if (targetGoods === undefined) {
      const allGoods: GoodsItem[] = MallStore.getAllGoods();
      if (allGoods.length > 0) {
        targetGoods = allGoods[0];
      }
    }

    if (targetGoods !== undefined) {
      this.goods = targetGoods;
      MallStore.addFootprint(targetGoods.id);
      if (targetGoods.skus.length > 0) {
        const first: SkuOption = targetGoods.skus[0];
        this.selectedSku = {
          skuId: first.skuId,
          color: first.color,
          edition: first.edition,
          price: first.price,
          stock: first.stock
        };
      } else {
        this.selectedSku = {
          skuId: `${targetGoods.id}_default`,
          color: '默认',
          edition: '官方标配',
          price: targetGoods.price,
          stock: targetGoods.stock
        };
      }
    }

    this.coupons = MallStore.getAllCoupons();
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getGalleryNames(): string[] {
    if (this.goods.galleryNames.length > 0) {
      return this.goods.galleryNames;
    }
    return [this.goods.imageName];
  }

  private getDisplayPrice(): number {
    return this.selectedSku.price > 0 ? this.selectedSku.price : this.goods.price;
  }

  private getSavingsAmount(): number {
    const curPrice: number = this.getDisplayPrice();
    return this.goods.originalPrice > curPrice ? this.goods.originalPrice - curPrice : 0;
  }

  private isFavorited(): boolean {
    return this.favoriteIds.indexOf(this.goods.id) >= 0;
  }

  private isCouponClaimed(couponId: string): boolean {
    return this.claimedCouponIds.indexOf(couponId) >= 0;
  }

  private getGoodsReviews(): ProductReview[] {
    const matched: ProductReview[] = [];
    for (let i: number = 0; i < this.allReviews.length; i++) {
      if (this.allReviews[i].goodsId === this.goods.id) {
        matched.push(this.allReviews[i]);
      }
    }
    return matched;
  }

  private getFilteredReviews(): ProductReview[] {
    const list: ProductReview[] = this.getGoodsReviews();
    if (this.reviewFilter === 'all') {
      return list;
    }
    const filtered: ProductReview[] = [];
    for (let i: number = 0; i < list.length; i++) {
      const rv: ProductReview = list[i];
      if (this.reviewFilter === 'good' && rv.rating >= 4) {
        filtered.push(rv);
      } else if (this.reviewFilter === 'image' && rv.hasImage) {
        filtered.push(rv);
      } else if (this.reviewFilter === 'followup' && rv.isFollowUp) {
        filtered.push(rv);
      }
    }
    return filtered;
  }

  private openSkuSheet(mode: string): void {
    this.skuActionMode = mode;
    this.showSkuSheet = true;
  }

  private handleToggleFavorite(): void {
    const nowFav: boolean = MallStore.toggleFavorite(this.goods.id);
    promptAction.showToast({
      message: nowFav ? '已加入我的收藏' : '已取消收藏',
      duration: 1500
    });
  }

  private handleClaimCoupon(coupon: CouponItem): void {
    if (this.isCouponClaimed(coupon.id)) {
      promptAction.showToast({ message: '您已领取过该优惠券', duration: 1500 });
      return;
    }
    if (coupon.pointsCost > 0) {
      const redeemed: boolean = MallStore.redeemCouponWithPoints(coupon.id);
      if (redeemed) {
        promptAction.showToast({
          message: `已使用 ${coupon.pointsCost} 积分兑换【${coupon.title}】`,
          duration: 1800
        });
      } else {
        promptAction.showToast({ message: '积分不足，无法兑换该优惠券', duration: 1800 });
      }
      return;
    }

    const ok: boolean = MallStore.claimCoupon(coupon.id);
    if (ok) {
      promptAction.showToast({ message: `领取成功：${coupon.title}`, duration: 1600 });
    } else {
      promptAction.showToast({ message: '该优惠券已领取', duration: 1500 });
    }
  }

  private handleAddCart(sku: SkuOption, quantity: number): void {
    this.selectedSku = {
      skuId: sku.skuId,
      color: sku.color,
      edition: sku.edition,
      price: sku.price,
      stock: sku.stock
    };
    this.selectedQuantity = quantity;
    const added: boolean = MallStore.addToCart(this.goods, sku, quantity);
    this.showSkuSheet = false;
    if (added) {
      promptAction.showToast({
        message: `已加入购物车（${sku.color} / ${sku.edition} ×${quantity}）`,
        duration: 1800
      });
    } else {
      promptAction.showToast({ message: '该规格已售罄，暂时无法加入购物车', duration: 1600 });
    }
  }

  private handleBuyNow(sku: SkuOption, quantity: number): void {
    this.selectedSku = {
      skuId: sku.skuId,
      color: sku.color,
      edition: sku.edition,
      price: sku.price,
      stock: sku.stock
    };
    this.selectedQuantity = quantity;
    this.showSkuSheet = false;

    const buyNowItem: CartItem = {
      cartKey: `${this.goods.id}_${sku.skuId}`,
      goodsId: this.goods.id,
      skuId: sku.skuId,
      title: this.goods.title,
      imageName: this.goods.imageName,
      skuLabel: `${sku.color} / ${sku.edition}`,
      price: sku.price,
      originalPrice: this.goods.originalPrice > sku.price ? this.goods.originalPrice : sku.price,
      quantity: quantity,
      stock: sku.stock,
      selected: true,
      shopName: this.goods.shopName,
      isSelfOperated: this.goods.isSelfOperated
    };

    const routeParams: CheckoutRouteParams = {
      mode: 'buy_now',
      buyNowItem: buyNowItem
    };
    router.pushUrl({ url: RouteUrls.CHECKOUT, params: routeParams }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open checkout: ${err.message}`);
    });
  }

  private toggleDraftTag(tag: string): void {
    const nextTags: string[] = this.draftTags.slice();
    const idx: number = nextTags.indexOf(tag);
    if (idx >= 0) {
      nextTags.splice(idx, 1);
    } else {
      nextTags.push(tag);
    }
    this.draftTags = nextTags;
  }

  private isDraftTagSelected(tag: string): boolean {
    return this.draftTags.indexOf(tag) >= 0;
  }

  private openWriteReview(): void {
    this.draftRating = 5;
    this.draftContent = '';
    this.draftTags = ['物流很快'];
    this.showWriteReviewModal = true;
  }

  private submitReview(): void {
    const cleanText: string = this.draftContent.trim();
    if (cleanText.length < 4) {
      promptAction.showToast({ message: '请输入至少 4 个字的评价内容', duration: 1600 });
      return;
    }
    const skuLabel: string = `${this.selectedSku.color} / ${this.selectedSku.edition}`;
    const added: boolean = MallStore.addReview(this.goods.id, this.draftRating, skuLabel, cleanText, this.draftTags);
    if (!added) {
      promptAction.showToast({ message: '您已经评价过该商品了，每个商品仅可评价一次', duration: 2000 });
      return;
    }
    this.showWriteReviewModal = false;
    this.reviewFilter = 'all';
    promptAction.showToast({ message: '评价发布成功！已奖励 +15 会员积分', duration: 2000 });
  }

  @Builder
  buildReviewCard(review: ProductReview) {
    Column({ space: 8 }) {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Circle()
            .width(30)
            .height(30)
            .fill(this.getTheme().primaryLightColor)
          Text(review.userName.length > 0 ? review.userName.substring(0, 1) : '用')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTheme().primaryColor)
        }

        Column({ space: 2 }) {
          Row({ space: 6 }) {
            Text(review.userName)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            if (review.isFollowUp) {
              Text('追评')
                .fontSize(10)
                .fontColor('#B45309')
                .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                .backgroundColor('#FEF3C7')
                .borderRadius(4)
            }
            if (review.hasImage) {
              Text('有图')
                .fontSize(10)
                .fontColor(this.getTheme().primaryColor)
                .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                .backgroundColor(this.getTheme().primaryLightColor)
                .borderRadius(4)
            }
          }

          Row({ space: 3 }) {
            ForEach(STAR_NUMBERS, (starNum: number) => {
              Image(resolveMedia('ic_star'))
                .width(12)
                .height(12)
                .fillColor(starNum <= review.rating ? '#F59E0B' : '#D0D5DD')
            }, (starNum: number): string => `${review.reviewId}_s_${starNum}`)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 8 })

        Blank()

        Text(review.createTime)
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_MUTED)
      }
      .width(CommonConstants.FULL_PERCENT)

      Text(`已购规格：${review.skuLabel}`)
        .fontSize(11)
        .fontColor(CommonConstants.TEXT_MUTED)

      Text(review.content)
        .fontSize(13)
        .fontColor(CommonConstants.TEXT_PRIMARY)
        .lineHeight(20)

      if (review.tags.length > 0) {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(review.tags, (tag: string, tIdx: number) => {
            Text(tag)
              .fontSize(10)
              .fontColor(CommonConstants.TEXT_SECONDARY)
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .backgroundColor(CommonConstants.PAGE_BG_COLOR)
              .borderRadius(10)
              .margin({ right: 6, bottom: 4 })
          }, (tag: string, tIdx: number): string => `${review.reviewId}_t_${tIdx}_${tag}`)
        }
        .width(CommonConstants.FULL_PERCENT)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .alignItems(HorizontalAlign.Start)
    .padding(12)
    .backgroundColor('#FAFAFC')
    .borderRadius(10)
  }

  @Builder
  buildCouponOverlay() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#88000000')
        .onClick((): void => {
          this.showCouponSheet = false;
        })

      Column() {
        Row() {
          Row({ space: 6 }) {
            Image(resolveMedia('ic_coupon'))
              .width(18)
              .height(18)
              .fillColor(this.getTheme().primaryColor)
            Text('领取专属优惠券')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
          }

          Blank()

          Text('✕')
            .fontSize(18)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .width(32)
            .height(32)
            .textAlign(TextAlign.Center)
            .borderRadius(16)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .onClick((): void => {
              this.showCouponSheet = false;
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)
          .strokeWidth(1)

        List({ space: 10 }) {
          ForEach(this.coupons, (cp: CouponItem) => {
            ListItem() {
              Row() {
                Column({ space: 4 }) {
                  Row({ space: 2 }) {
                    Text('¥')
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FFFFFF')
                    Text(`${cp.discountAmount}`)
                      .fontSize(26)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FFFFFF')
                  }
                  .alignItems(VerticalAlign.Bottom)

                  Text(cp.minSpend > 0 ? `满¥${cp.minSpend}可用` : '无门槛使用')
                    .fontSize(10)
                    .fontColor('#FFE6E6')
                }
                .width(96)
                .height(84)
                .justifyContent(FlexAlign.Center)
                .backgroundColor(this.getTheme().primaryColor)
                .borderRadius({ topLeft: 10, bottomLeft: 10 })

                Column({ space: 4 }) {
                  Text(cp.title)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(CommonConstants.TEXT_PRIMARY)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })

                  Text(cp.subtitle)
                    .fontSize(11)
                    .fontColor(CommonConstants.TEXT_SECONDARY)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })

                  Text(`适用：${cp.categoryLimit} · 有效期至 ${cp.expireDate}`)
                    .fontSize(10)
                    .fontColor(CommonConstants.TEXT_MUTED)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .padding({ left: 10, right: 8 })

                Text(
                  this.isCouponClaimed(cp.id)
                    ? '已领取'
                    : (cp.pointsCost > 0 ? `${cp.pointsCost}分兑` : '立即领取')
                )
                  .fontSize(11)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.isCouponClaimed(cp.id) ? CommonConstants.TEXT_MUTED : '#FFFFFF')
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor(
                    this.isCouponClaimed(cp.id) ? CommonConstants.PAGE_BG_COLOR : this.getTheme().primaryColor
                  )
                  .borderRadius(14)
                  .margin({ right: 10 })
                  .onClick((): void => {
                    this.handleClaimCoupon(cp);
                  })
              }
              .width(CommonConstants.FULL_PERCENT)
              .backgroundColor(CommonConstants.CARD_BG_COLOR)
              .borderRadius(10)
              .border({ width: 1, color: CommonConstants.DIVIDER_COLOR })
            }
          }, (cp: CouponItem): string => `det_cp_${cp.id}`)
        }
        .width(CommonConstants.FULL_PERCENT)
        .constraintSize({ maxHeight: 380 })
        .padding({ left: 14, right: 14, top: 12, bottom: 18 })
        .scrollBar(BarState.Auto)
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
      .shadow({ radius: 16, color: '#26000000', offsetX: 0, offsetY: -4 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildWriteReviewOverlay() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#88000000')
        .onClick((): void => {
          this.showWriteReviewModal = false;
        })

      Column({ space: 14 }) {
        Row() {
          Text('发表商品评价')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Blank()
          Text('✕')
            .fontSize(16)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick((): void => {
              this.showWriteReviewModal = false;
            })
        }
        .width(CommonConstants.FULL_PERCENT)

        // Star Rating Picker
        Row({ space: 8 }) {
          Text('综合评分')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)

          Row({ space: 6 }) {
            ForEach(STAR_NUMBERS, (starNum: number) => {
              Image(resolveMedia('ic_star'))
                .width(26)
                .height(26)
                .fillColor(starNum <= this.draftRating ? '#F59E0B' : '#D0D5DD')
                .onClick((): void => {
                  this.draftRating = starNum;
                })
            }, (starNum: number): string => `pick_star_${starNum}`)
          }

          Text(`${this.draftRating}.0 分`)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#F59E0B')
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Center)

        // Review Preset Tags
        Column({ space: 8 }) {
          Text('选择印象标签')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)

          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(REVIEW_PRESET_TAGS, (tag: string, idx: number) => {
              Text(tag)
                .fontSize(12)
                .fontColor(this.isDraftTagSelected(tag) ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .backgroundColor(
                  this.isDraftTagSelected(tag) ? this.getTheme().primaryLightColor : CommonConstants.PAGE_BG_COLOR
                )
                .borderRadius(14)
                .border({
                  width: 1,
                  color: this.isDraftTagSelected(tag) ? this.getTheme().primaryColor : '#00000000'
                })
                .margin({ right: 8, bottom: 8 })
                .onClick((): void => {
                  this.toggleDraftTag(tag);
                })
            }, (tag: string, idx: number): string => `rv_ptag_${idx}_${tag}`)
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(HorizontalAlign.Start)

        // Review TextArea
        TextArea({ text: this.draftContent, placeholder: '分享您的使用感受、物流体验与推荐理由（发布即奖 +15 积分）...' })
          .width(CommonConstants.FULL_PERCENT)
          .height(104)
          .fontSize(13)
          .backgroundColor(CommonConstants.PAGE_BG_COLOR)
          .borderRadius(10)
          .padding(10)
          .onChange((val: string): void => {
            this.draftContent = val;
          })

        Row({ space: 10 }) {
          Text('取消')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(40)
            .borderRadius(20)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .onClick((): void => {
              this.showWriteReviewModal = false;
            })

          Text('提交评价')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(40)
            .borderRadius(20)
            .backgroundColor(this.getTheme().primaryColor)
            .onClick((): void => {
              this.submitReview();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width('90%')
      .padding(18)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
      .shadow({ radius: 20, color: '#33000000', offsetX: 0, offsetY: 6 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        // Scrollable Product Content
        Scroll() {
          Column({ space: 10 }) {
            // Hero Gallery Swiper
            Stack({ alignContent: Alignment.BottomEnd }) {
              Swiper() {
                ForEach(this.getGalleryNames(), (imgName: string, idx: number) => {
                  Image(resolveMedia(imgName))
                    .width(CommonConstants.FULL_PERCENT)
                    .height(340)
                    .objectFit(ImageFit.Cover)
                    .backgroundColor('#FFFFFF')
                }, (imgName: string, idx: number): string => `gal_${idx}_${imgName}`)
              }
              .width(CommonConstants.FULL_PERCENT)
              .height(340)
              .indicator(false)
              .loop(true)
              .onChange((index: number): void => {
                this.currentImageIndex = index;
              })

              // Index Pill e.g. 1/3
              Text(`${this.currentImageIndex + 1}/${this.getGalleryNames().length}`)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
                .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                .backgroundColor('#80000000')
                .borderRadius(12)
                .margin({ right: 14, bottom: 14 })
            }
            .width(CommonConstants.FULL_PERCENT)

            // Padded Cards Container (prevents 100% + horizontal margin overflow)
            Column({ space: 10 }) {
            // Price & Promo Card
            Column({ space: 10 }) {
              Row() {
                Row({ space: 6 }) {
                  Text('¥')
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.getTheme().priceColor)
                    .margin({ bottom: 3 })

                  Text(`${formatPrice(this.getDisplayPrice())}`)
                    .fontSize(28)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.getTheme().priceColor)

                  if (this.goods.originalPrice > this.getDisplayPrice()) {
                    Text(`¥${formatPrice(this.goods.originalPrice)}`)
                      .fontSize(13)
                      .fontColor(CommonConstants.TEXT_MUTED)
                      .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
                      .margin({ bottom: 3 })
                  }

                  if (this.getSavingsAmount() > 0) {
                    Text(`直降¥${formatPrice(this.getSavingsAmount())}`)
                      .fontSize(11)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FFFFFF')
                      .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                      .backgroundColor(this.getTheme().badgeBgColor)
                      .borderRadius(10)
                      .margin({ bottom: 4 })
                  }
                }
                .alignItems(VerticalAlign.Bottom)

                Blank()

                Text(`已售 ${this.goods.salesCount}+`)
                  .fontSize(12)
                  .fontColor(CommonConstants.TEXT_MUTED)
              }
              .width(CommonConstants.FULL_PERCENT)
              .alignItems(VerticalAlign.Bottom)

              // Flash Sale / Group Buy Badges + Positive Rate
              Row({ space: 8 }) {
                if (this.goods.isFlashSale) {
                  Row({ space: 3 }) {
                    Image(resolveMedia('ic_flash'))
                      .width(12)
                      .height(12)
                      .fillColor('#FFFFFF')
                    Text('限时秒杀')
                      .fontSize(11)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FFFFFF')
                  }
                  .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                  .backgroundColor(this.getTheme().primaryColor)
                  .borderRadius(6)
                }

                if (this.goods.groupBuyPrice > 0 && this.goods.groupBuyPrice < this.goods.price) {
                  Text(`2人拼团价 ¥${formatPrice(this.goods.groupBuyPrice)}`)
                    .fontSize(11)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#E11D48')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .backgroundColor('#FFE4E6')
                    .borderRadius(6)
                }

                Blank()

                Text(`${this.goods.positiveRate}%好评`)
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.SUCCESS_COLOR)
              }
              .width(CommonConstants.FULL_PERCENT)

              // Coupon Claim Strip
              Row() {
                Row({ space: 6 }) {
                  Image(resolveMedia('ic_coupon'))
                    .width(16)
                    .height(16)
                    .fillColor(this.getTheme().primaryColor)

                  Text('满减神券 · 新人立减¥20 / 满500减50')
                    .fontSize(12)
                    .fontColor(this.getTheme().primaryColor)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .layoutWeight(1)

                Text('领券 ›')
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .backgroundColor(this.getTheme().primaryColor)
                  .borderRadius(12)
              }
              .width(CommonConstants.FULL_PERCENT)
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(8)
              .onClick((): void => {
                this.showCouponSheet = true;
              })

              // Title & Subtitle
              Row({ space: 6 }) {
                if (this.goods.isSelfOperated) {
                  Text('自营')
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .backgroundColor(this.getTheme().primaryColor)
                    .borderRadius(4)
                    .margin({ top: 3 })
                }

                Text(this.goods.title)
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(CommonConstants.TEXT_PRIMARY)
                  .lineHeight(24)
                  .layoutWeight(1)
              }
              .width(CommonConstants.FULL_PERCENT)
              .alignItems(VerticalAlign.Top)

              Text(this.goods.subtitle)
                .fontSize(13)
                .fontColor(CommonConstants.TEXT_SECONDARY)
                .lineHeight(19)

              if (this.goods.tags.length > 0) {
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.goods.tags, (tag: string, idx: number) => {
                    Text(tag)
                      .fontSize(11)
                      .fontColor(this.getTheme().primaryColor)
                      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .backgroundColor(this.getTheme().primaryLightColor)
                      .borderRadius(6)
                      .margin({ right: 8, bottom: 4 })
                  }, (tag: string, idx: number): string => `det_tag_${idx}_${tag}`)
                }
                .width(CommonConstants.FULL_PERCENT)
              }

              Divider()
                .color(CommonConstants.DIVIDER_COLOR)
                .strokeWidth(1)

              // Service Guarantees Strip
              Row({ space: 6 }) {
                Image(resolveMedia('ic_shield'))
                  .width(15)
                  .height(15)
                  .fillColor(CommonConstants.SUCCESS_COLOR)
                Text('7天无理由 · 正品保障 · 极速退款 · 满99包邮')
                  .fontSize(12)
                  .fontColor(CommonConstants.TEXT_SECONDARY)
                  .layoutWeight(1)
              }
              .width(CommonConstants.FULL_PERCENT)
            }
            .width(CommonConstants.FULL_PERCENT)
            .alignItems(HorizontalAlign.Start)
            .padding(14)
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .borderRadius(CommonConstants.CARD_RADIUS)

            // Selected SKU & Shipping Card
            Column({ space: 12 }) {
              Row() {
                Text('已选')
                  .fontSize(13)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .width(42)

                Text(`${this.selectedSku.color} / ${this.selectedSku.edition}，${this.selectedQuantity}件`)
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)
                  .layoutWeight(1)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })

                Text('›')
                  .fontSize(18)
                  .fontColor(CommonConstants.TEXT_MUTED)
              }
              .width(CommonConstants.FULL_PERCENT)
              .onClick((): void => {
                this.openSkuSheet('both');
              })

              Divider()
                .color(CommonConstants.DIVIDER_COLOR)
                .strokeWidth(1)

              Row() {
                Text('配送')
                  .fontSize(13)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .width(42)

                Row({ space: 5 }) {
                  Image(resolveMedia('ic_truck'))
                    .width(14)
                    .height(14)
                    .fillColor(this.getTheme().primaryColor)

                  Text(`送至 ${this.currentCity} · 顺丰直发预计明日达`)
                    .fontSize(13)
                    .fontColor(CommonConstants.TEXT_PRIMARY)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                }
                .layoutWeight(1)
              }
              .width(CommonConstants.FULL_PERCENT)
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(14)
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .borderRadius(CommonConstants.CARD_RADIUS)

            // Reviews Section Card
            Column({ space: 12 }) {
              Row() {
                Text(`商品评价 (${this.getGoodsReviews().length})`)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(CommonConstants.TEXT_PRIMARY)

                Text(`好评率 ${this.goods.positiveRate}%`)
                  .fontSize(12)
                  .fontColor(this.getTheme().primaryColor)
                  .margin({ left: 8 })

                Blank()

                Text('写评价')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.getTheme().primaryColor)
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                  .backgroundColor(this.getTheme().primaryLightColor)
                  .borderRadius(14)
                  .onClick((): void => {
                    this.openWriteReview();
                  })
              }
              .width(CommonConstants.FULL_PERCENT)

              // Review Filter Pills
              Row({ space: 8 }) {
                ForEach(REVIEW_FILTERS, (rf: ReviewFilterOption) => {
                  Text(rf.label)
                    .fontSize(12)
                    .fontColor(
                      this.reviewFilter === rf.key ? '#FFFFFF' : CommonConstants.TEXT_SECONDARY
                    )
                    .padding({ left: 12, right: 12, top: 5, bottom: 5 })
                    .backgroundColor(
                      this.reviewFilter === rf.key ? this.getTheme().primaryColor : CommonConstants.PAGE_BG_COLOR
                    )
                    .borderRadius(14)
                    .onClick((): void => {
                      this.reviewFilter = rf.key;
                    })
                }, (rf: ReviewFilterOption): string => `rf_${rf.key}`)
              }
              .width(CommonConstants.FULL_PERCENT)

              // Review Cards
              if (this.getFilteredReviews().length > 0) {
                Column({ space: 10 }) {
                  ForEach(this.getFilteredReviews(), (rv: ProductReview) => {
                    this.buildReviewCard(rv)
                  }, (rv: ProductReview): string => rv.reviewId)
                }
                .width(CommonConstants.FULL_PERCENT)
              } else {
                Column({ space: 8 }) {
                  Text('该筛选条件下暂无评价')
                    .fontSize(13)
                    .fontColor(CommonConstants.TEXT_MUTED)

                  Text('来做第一个评价的人（奖 +15 积分）')
                    .fontSize(12)
                    .fontColor(this.getTheme().primaryColor)
                    .onClick((): void => {
                      this.openWriteReview();
                    })
                }
                .width(CommonConstants.FULL_PERCENT)
                .padding({ top: 14, bottom: 14 })
                .backgroundColor('#FAFAFC')
                .borderRadius(10)
              }
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(14)
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .borderRadius(CommonConstants.CARD_RADIUS)

            // Store Card
            Row({ space: 12 }) {
              Stack({ alignContent: Alignment.Center }) {
                Column()
                  .width(46)
                  .height(46)
                  .borderRadius(10)
                  .backgroundColor(this.getTheme().primaryLightColor)
                Text(this.goods.brand.length > 0 ? this.goods.brand.substring(0, 1) : '鸿')
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.getTheme().primaryColor)
              }

              Column({ space: 4 }) {
                Row({ space: 6 }) {
                  Text(this.goods.shopName)
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(CommonConstants.TEXT_PRIMARY)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                }
                .width(CommonConstants.FULL_PERCENT)

                Row({ space: 6 }) {
                  Text('官方认证')
                    .fontSize(10)
                    .fontColor(this.getTheme().primaryColor)
                    .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                    .backgroundColor(this.getTheme().primaryLightColor)
                    .borderRadius(4)

                  Text('店铺综合评分 4.9 · 高于同行98%')
                    .fontSize(11)
                    .fontColor(CommonConstants.TEXT_SECONDARY)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Text('联系客服')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.getTheme().primaryColor)
                .padding({ left: 12, right: 12, top: 7, bottom: 7 })
                .border({ width: 1, color: this.getTheme().primaryColor })
                .borderRadius(16)
                .onClick((): void => {
                  this.showServiceSheet = true;
                })
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(14)
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .borderRadius(CommonConstants.CARD_RADIUS)

            // Product Specs Table Card
            if (this.goods.specs.length > 0) {
              Column({ space: 10 }) {
                Text('规格参数')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(CommonConstants.TEXT_PRIMARY)

                Column() {
                  ForEach(this.goods.specs, (spec: ProductSpecItem, idx: number) => {
                    Row() {
                      Text(spec.label)
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_SECONDARY)
                        .width(96)
                        .padding({ left: 10, right: 10, top: 10, bottom: 10 })
                        .backgroundColor('#F8FAFC')

                      Text(spec.value)
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_PRIMARY)
                        .layoutWeight(1)
                        .padding({ left: 12, right: 10, top: 10, bottom: 10 })
                        .backgroundColor(idx % 2 === 0 ? '#FFFFFF' : '#FCFCFD')
                    }
                    .width(CommonConstants.FULL_PERCENT)
                    .border({ width: { bottom: 1 }, color: CommonConstants.DIVIDER_COLOR })
                  }, (spec: ProductSpecItem, idx: number): string => `spec_${idx}_${spec.label}`)
                }
                .width(CommonConstants.FULL_PERCENT)
                .border({ width: 1, color: CommonConstants.DIVIDER_COLOR })
                .borderRadius(8)
                .clip(true)
              }
              .width(CommonConstants.FULL_PERCENT)
              .alignItems(HorizontalAlign.Start)
              .padding(14)
              .backgroundColor(CommonConstants.CARD_BG_COLOR)
              .borderRadius(CommonConstants.CARD_RADIUS)
            }

            // Detailed Description Card
            Column({ space: 10 }) {
              Text('商品详情介绍')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(CommonConstants.TEXT_PRIMARY)

              Text(this.goods.description)
                .fontSize(13)
                .fontColor(CommonConstants.TEXT_SECONDARY)
                .lineHeight(22)

              ForEach(this.getGalleryNames(), (imgName: string, idx: number) => {
                Image(resolveMedia(imgName))
                  .width(CommonConstants.FULL_PERCENT)
                  .height(220)
                  .borderRadius(10)
                  .objectFit(ImageFit.Cover)
              }, (imgName: string, idx: number): string => `desc_img_${idx}_${imgName}`)
            }
            .width(CommonConstants.FULL_PERCENT)
            .alignItems(HorizontalAlign.Start)
            .padding(14)
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .borderRadius(CommonConstants.CARD_RADIUS)
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding({ left: 12, right: 12, bottom: 20 })
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .layoutWeight(1)
        .width(CommonConstants.FULL_PERCENT)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        // Fixed Bottom Action Bar
        Row({ space: 8 }) {
          // 客服
          Column({ space: 2 }) {
            Image(resolveMedia('ic_service'))
              .width(20)
              .height(20)
              .fillColor(CommonConstants.TEXT_PRIMARY)
            Text('客服')
              .fontSize(10)
              .fontColor(CommonConstants.TEXT_SECONDARY)
          }
          .width(44)
          .onClick((): void => {
            this.showServiceSheet = true;
          })

          // 收藏
          Column({ space: 2 }) {
            Image(resolveMedia(this.isFavorited() ? 'ic_heart_fill' : 'ic_heart'))
              .width(20)
              .height(20)
              .fillColor(this.isFavorited() ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY)
            Text(this.isFavorited() ? '已收藏' : '收藏')
              .fontSize(10)
              .fontColor(this.isFavorited() ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
          }
          .width(44)
          .onClick((): void => {
            this.handleToggleFavorite();
          })

          // 购物车 with Badge
          Column({ space: 2 }) {
            Stack({ alignContent: Alignment.TopEnd }) {
              Image(resolveMedia('ic_cart'))
                .width(21)
                .height(21)
                .fillColor(CommonConstants.TEXT_PRIMARY)
                .margin({ top: 2, right: 4 })

              if (this.cartTotalCount > 0) {
                Text(this.cartTotalCount > 99 ? '99+' : `${this.cartTotalCount}`)
                  .fontSize(9)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                  .backgroundColor(this.getTheme().badgeBgColor)
                  .borderRadius(8)
              }
            }
            Text('购物车')
              .fontSize(10)
              .fontColor(CommonConstants.TEXT_SECONDARY)
          }
          .width(48)
          .onClick((): void => {
            router.pushUrl({ url: RouteUrls.CART }).catch((err: BusinessError): void => {
              Logger.error(TAG, `Failed to open cart: ${err.message}`);
            });
          })

          // 加入购物车
          Text('加入购物车')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(40)
            .borderRadius(20)
            .backgroundColor(this.getTheme().accentColor)
            .onClick((): void => {
              this.openSkuSheet('cart');
            })

          // 立即购买
          Text('立即购买')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(40)
            .borderRadius(20)
            .backgroundColor(this.getTheme().primaryColor)
            .onClick((): void => {
              this.openSkuSheet('buy');
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .height(62)
        .padding({ left: 8, right: 12, top: 6, bottom: 8 })
        .backgroundColor(CommonConstants.CARD_BG_COLOR)
        .border({ width: { top: 1 }, color: CommonConstants.DIVIDER_COLOR })
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      // Floating Translucent Top Bar
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Circle()
            .width(36)
            .height(36)
            .fill('#73000000')
          Image(resolveMedia('ic_back'))
            .width(20)
            .height(20)
            .fillColor('#FFFFFF')
        }
        .onClick((): void => {
          router.back();
        })

        Blank()

        Row({ space: 10 }) {
          Stack({ alignContent: Alignment.Center }) {
            Circle()
              .width(36)
              .height(36)
              .fill('#73000000')
            Image(resolveMedia('ic_search'))
              .width(18)
              .height(18)
              .fillColor('#FFFFFF')
          }
          .onClick((): void => {
            router.pushUrl({ url: RouteUrls.SEARCH }).catch((err: BusinessError): void => {
              Logger.error(TAG, `Failed to open search: ${err.message}`);
            });
          })

          Stack({ alignContent: Alignment.TopEnd }) {
            Stack({ alignContent: Alignment.Center }) {
              Circle()
                .width(36)
                .height(36)
                .fill('#73000000')
              Image(resolveMedia('ic_cart'))
                .width(18)
                .height(18)
                .fillColor('#FFFFFF')
            }

            if (this.cartTotalCount > 0) {
              Text(this.cartTotalCount > 99 ? '99+' : `${this.cartTotalCount}`)
                .fontSize(9)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                .backgroundColor(this.getTheme().badgeBgColor)
                .borderRadius(8)
            }
          }
          .onClick((): void => {
            router.pushUrl({ url: RouteUrls.CART }).catch((err: BusinessError): void => {
              Logger.error(TAG, `Failed to open cart: ${err.message}`);
            });
          })
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 14, right: 14, top: 12 })

      // SKU Selector Bottom Sheet Overlay
      if (this.showSkuSheet) {
        SkuSelectorSheet({
          goods: this.goods,
          actionMode: this.skuActionMode,
          onClose: (): void => {
            this.showSkuSheet = false;
          },
          onAddCart: (sku: SkuOption, quantity: number): void => {
            this.handleAddCart(sku, quantity);
          },
          onBuyNow: (sku: SkuOption, quantity: number): void => {
            this.handleBuyNow(sku, quantity);
          }
        })
      }

      // Customer Service Chat Bottom Sheet Overlay
      if (this.showServiceSheet) {
        ServiceChatSheet({
          goodsTitle: this.goods.title,
          shopName: this.goods.shopName,
          onClose: (): void => {
            this.showServiceSheet = false;
          }
        })
      }

      // Coupon Claim Bottom Sheet Overlay
      if (this.showCouponSheet) {
        this.buildCouponOverlay()
      }

      // Write Review Modal Overlay
      if (this.showWriteReviewModal) {
        this.buildWriteReviewOverlay()
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
