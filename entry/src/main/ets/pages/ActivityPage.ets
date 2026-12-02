import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  ActivityMode,
  ActivityRouteParams,
  GoodsDetailRouteParams,
  GoodsItem,
  SkuOption,
  ThemeId,
  ThemePalette,
  UserProfile
} from '../model/MallModels';
import { CommonConstants, formatPrice, getSecondsToDayEnd, padTwo, resolveMedia, RouteUrls, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { Logger } from '../utils/Logger';

const TAG: string = 'ActivityPage';

@Entry
@Component
struct ActivityPage {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.USER_PROFILE) userProfile: UserProfile = MallStore.getUserProfile();

  @State activityMode: ActivityMode = ActivityMode.FLASH_SALE;
  @State pageTitle: string = '限时秒杀';
  @State goodsList: GoodsItem[] = [];
  @State remainSeconds: number = 7185;
  @State pendingRedeemItem: GoodsItem | undefined = undefined;

  private timerId: number = -1;

  aboutToAppear(): void {
    const params: ActivityRouteParams | undefined = router.getParams() as ActivityRouteParams | undefined;
    if (params !== undefined && params !== null && params.mode !== undefined) {
      this.activityMode = params.mode;
      if (params.title !== undefined && params.title.trim().length > 0) {
        this.pageTitle = params.title.trim();
      } else {
        this.pageTitle = this.getDefaultTitle(params.mode);
      }
    } else {
      this.activityMode = ActivityMode.FLASH_SALE;
      this.pageTitle = this.getDefaultTitle(ActivityMode.FLASH_SALE);
    }

    this.goodsList = MallStore.getGoodsByActivity(this.activityMode);

    if (this.activityMode === ActivityMode.FLASH_SALE) {
      this.startCountdownTimer();
    }
  }

  aboutToDisappear(): void {
    this.stopCountdownTimer();
  }

  private startCountdownTimer(): void {
    this.stopCountdownTimer();
    // 秒杀场次按「每日 24:00 结束」计算，进入页面时先对齐真实剩余时间
    this.remainSeconds = getSecondsToDayEnd();
    this.timerId = setInterval((): void => {
      if (this.remainSeconds > 0) {
        this.remainSeconds -= 1;
      } else {
        // 跨过 0 点即进入新一天的场次，重新按当日剩余时间计
        this.remainSeconds = getSecondsToDayEnd();
      }
    }, 1000);
  }

  private stopCountdownTimer(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getDefaultTitle(mode: ActivityMode): string {
    switch (mode) {
      case ActivityMode.FLASH_SALE:
        return '限时秒杀';
      case ActivityMode.NEW_ARRIVALS:
        return '新品首发';
      case ActivityMode.HOT_RANKING:
        return '爆款销量榜';
      case ActivityMode.GROUP_BUY:
        return '拼团特惠';
      case ActivityMode.POINTS_MALL:
        return '积分商城';
      default:
        return '每日好物精选';
    }
  }

  private getBannerHeadline(): string {
    switch (this.activityMode) {
      case ActivityMode.FLASH_SALE:
        return '限时秒杀 · 爆款直降';
      case ActivityMode.NEW_ARRIVALS:
        return '新品首发 · 抢先体验';
      case ActivityMode.HOT_RANKING:
        return '爆款销量榜 · 实时热卖';
      case ActivityMode.GROUP_BUY:
        return '拼团特惠 · 2人成团立省';
      case ActivityMode.POINTS_MALL:
        return '会员积分商城 · 好礼免费兑';
      default:
        return '每日好物精选 · 口碑严选';
    }
  }

  private getBannerSubtitle(): string {
    switch (this.activityMode) {
      case ActivityMode.FLASH_SALE:
        return '官方自营直降补贴，手慢无，全场满99顺丰包邮';
      case ActivityMode.NEW_ARRIVALS:
        return '精选当季全新上市旗舰与品质单品，享首发礼遇';
      case ActivityMode.HOT_RANKING:
        return '依据真实销量与用户好评实时排序，闭眼入不踩雷';
      case ActivityMode.GROUP_BUY:
        return '邀请好友拼单立享专属拼团价，未成团自动全额退';
      case ActivityMode.POINTS_MALL:
        return '签到、下单、评价均可赚取积分，积分可全额兑换精选礼品';
      default:
        return '买手每日严选99%高好评爆品，兼顾颜值与实用体验';
    }
  }

  private getBannerBgColor(): string {
    switch (this.activityMode) {
      case ActivityMode.FLASH_SALE:
        return this.getTheme().primaryColor;
      case ActivityMode.NEW_ARRIVALS:
        return '#1A56DB';
      case ActivityMode.HOT_RANKING:
        return '#D97706';
      case ActivityMode.GROUP_BUY:
        return '#E11D48';
      case ActivityMode.POINTS_MALL:
        return '#1E293B';
      default:
        return '#0F766E';
    }
  }

  private pad2(n: number): string {
    return padTwo(n);
  }

  private getCountdownHours(): string {
    const h: number = Math.floor(this.remainSeconds / 3600);
    return this.pad2(h);
  }

  private getCountdownMinutes(): string {
    const m: number = Math.floor((this.remainSeconds % 3600) / 60);
    return this.pad2(m);
  }

  private getCountdownSeconds(): string {
    const s: number = this.remainSeconds % 60;
    return this.pad2(s);
  }

  private getDiscountTag(item: GoodsItem): string {
    if (item.originalPrice > item.price && item.originalPrice > 0) {
      const ratio: number = Math.round((item.price / item.originalPrice) * 100) / 10;
      if (ratio < 9.8) {
        return `${ratio}折`;
      }
      const saved: number = item.originalPrice - item.price;
      return `省¥${formatPrice(saved)}`;
    }
    return '限时特惠';
  }

  /** 已抢百分比：按「已售 / (已售 + 剩余库存)」真实计算，并钳到 0~100。 */
  private getFlashProgress(item: GoodsItem): number {
    const sold: number = item.salesCount > 0 ? item.salesCount : 0;
    const remain: number = item.stock > 0 ? item.stock : 0;
    const total: number = sold + remain;
    if (total <= 0) {
      return 0;
    }
    const percent: number = Math.round((sold / total) * 100);
    return Math.max(0, Math.min(100, percent));
  }

  private getRankBadgeColor(index: number): string {
    if (index === 0) {
      return '#F59E0B'; // Gold
    }
    if (index === 1) {
      return '#94A3B8'; // Silver
    }
    if (index === 2) {
      return '#CD7F32'; // Bronze
    }
    return '#64748B';
  }

  private openGoodsDetail(goodsId: string): void {
    const routeParams: GoodsDetailRouteParams = { goodsId: goodsId };
    router.pushUrl({ url: RouteUrls.GOODS_DETAIL, params: routeParams }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open goods detail: ${err.message}`);
    });
  }

  private quickAddCart(item: GoodsItem): void {
    let sku: SkuOption;
    if (item.skus.length > 0) {
      sku = item.skus[0];
    } else {
      sku = {
        skuId: `${item.id}_default`,
        color: '默认',
        edition: '官方标配',
        price: item.price,
        stock: item.stock
      };
    }
    const added: boolean = MallStore.addToCart(item, sku, 1);
    if (added) {
      promptAction.showToast({ message: '已加入购物车', duration: 1500 });
    } else {
      promptAction.showToast({ message: '该商品已售罄', duration: 1500 });
    }
  }

  private handleDailyCheckIn(): void {
    const ok: boolean = MallStore.performDailyCheckIn();
    if (ok) {
      promptAction.showToast({
        message: `签到成功！获得 +${CommonConstants.DAILY_CHECKIN_POINTS} 积分`,
        duration: 1800
      });
    } else {
      promptAction.showToast({ message: '今日已完成签到，明天再来领取积分吧', duration: 1800 });
    }
  }

  private requestRedeemPointsItem(item: GoodsItem): void {
    if (this.userProfile.points < item.pointsCost) {
      promptAction.showToast({
        message: `积分不足，还差 ${item.pointsCost - this.userProfile.points} 积分`,
        duration: 1800
      });
      return;
    }
    this.pendingRedeemItem = item;
  }

  private confirmRedeemPointsItem(): void {
    if (this.pendingRedeemItem === undefined) {
      return;
    }
    const target: GoodsItem = this.pendingRedeemItem;
    this.pendingRedeemItem = undefined;
    const ok: boolean = MallStore.redeemPointsItem(target);
    if (ok) {
      promptAction.showToast({
        message: `兑换成功！已消耗 ${target.pointsCost} 积分并生成礼品订单`,
        duration: 2200
      });
    } else {
      promptAction.showToast({ message: '兑换失败，请确认当前积分是否充足', duration: 1800 });
    }
  }

  @Builder
  buildActivityBanner() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Image(resolveMedia(this.activityMode === ActivityMode.POINTS_MALL ? 'ic_gift' : 'ic_flash'))
          .width(22)
          .height(22)
          .fillColor('#FFFFFF')

        Text(this.getBannerHeadline())
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .layoutWeight(1)

        Text(`${this.goodsList.length}款好物`)
          .fontSize(11)
          .fontColor('#FFFFFF')
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor('#33FFFFFF')
          .borderRadius(12)
      }
      .width(CommonConstants.FULL_PERCENT)

      Text(this.getBannerSubtitle())
        .fontSize(12)
        .fontColor('#E6FFFFFF')
        .lineHeight(18)

      // Flash Sale Live Countdown Timer
      if (this.activityMode === ActivityMode.FLASH_SALE) {
        Row({ space: 8 }) {
          Text('距本场结束')
            .fontSize(12)
            .fontColor('#FFFFFF')

          Row({ space: 4 }) {
            Text(this.getCountdownHours())
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().primaryColor)
              .width(26)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor('#FFFFFF')
              .borderRadius(6)

            Text(':')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')

            Text(this.getCountdownMinutes())
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().primaryColor)
              .width(26)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor('#FFFFFF')
              .borderRadius(6)

            Text(':')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')

            Text(this.getCountdownSeconds())
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().primaryColor)
              .width(26)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor('#FFFFFF')
              .borderRadius(6)
          }

          Blank()

          Text('整点限量抢购')
            .fontSize(11)
            .fontColor('#FFE082')
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor('#26000000')
        .borderRadius(10)
      }

      // Points Mall Live User Points Bar
      if (this.activityMode === ActivityMode.POINTS_MALL) {
        Row() {
          Column({ space: 2 }) {
            Text('当前可用积分')
              .fontSize(11)
              .fontColor('#CBD5E1')
            Row({ space: 4 }) {
              Text(`${this.userProfile.points}`)
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FCD34D')
              Text('分')
                .fontSize(12)
                .fontColor('#FCD34D')
                .margin({ bottom: 3 })
            }
            .alignItems(VerticalAlign.Bottom)
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Text('每日签到 +20分')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1E293B')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .backgroundColor('#FCD34D')
            .borderRadius(18)
            .onClick((): void => {
              this.handleDailyCheckIn();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 14, right: 14, top: 10, bottom: 10 })
        .backgroundColor('#33FFFFFF')
        .borderRadius(12)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 16, right: 16, top: 16, bottom: 18 })
    .backgroundColor(this.getBannerBgColor())
    .borderRadius(14)
  }

  @Builder
  buildActivityCard(item: GoodsItem, index: number) {
    Row({ space: 12 }) {
      // Product Image with Mode-Specific Overlay Badge
      Stack({ alignContent: Alignment.TopStart }) {
        Image(resolveMedia(item.imageName))
          .width(108)
          .height(108)
          .borderRadius(10)
          .objectFit(ImageFit.Cover)
          .backgroundColor(CommonConstants.PAGE_BG_COLOR)

        if (this.activityMode === ActivityMode.HOT_RANKING) {
          Text(`TOP ${index + 1}`)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor(this.getRankBadgeColor(index))
            .borderRadius({ topLeft: 10, bottomRight: 10 })
        } else if (this.activityMode === ActivityMode.FLASH_SALE) {
          Text(this.getDiscountTag(item))
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor(this.getTheme().badgeBgColor)
            .borderRadius({ topLeft: 10, bottomRight: 10 })
        } else if (this.activityMode === ActivityMode.NEW_ARRIVALS) {
          Text('新品首发')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor('#1A56DB')
            .borderRadius({ topLeft: 10, bottomRight: 10 })
        } else if (this.activityMode === ActivityMode.GROUP_BUY) {
          Text('2人拼团')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor('#E11D48')
            .borderRadius({ topLeft: 10, bottomRight: 10 })
        } else if (this.activityMode === ActivityMode.POINTS_MALL) {
          Text('积分专享')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1E293B')
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor('#FCD34D')
            .borderRadius({ topLeft: 10, bottomRight: 10 })
        } else {
          Text(`${item.positiveRate}%好评`)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor('#0F766E')
            .borderRadius({ topLeft: 10, bottomRight: 10 })
        }
      }

      // Details & CTA
      Column({ space: 6 }) {
        Text(item.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Text(item.subtitle)
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        // Mode-Specific Mid-line indicator
        if (this.activityMode === ActivityMode.FLASH_SALE) {
          Row({ space: 8 }) {
            Progress({ value: this.getFlashProgress(item), total: 100, type: ProgressType.Linear })
              .width(86)
              .height(6)
              .color(this.getTheme().primaryColor)
              .backgroundColor(this.getTheme().primaryLightColor)

            Text(`已抢 ${this.getFlashProgress(item)}%`)
              .fontSize(10)
              .fontColor(this.getTheme().primaryColor)
          }
          .alignItems(VerticalAlign.Center)
        } else if (this.activityMode === ActivityMode.HOT_RANKING) {
          Text(`累计热销 ${item.salesCount}+ 件 · ${item.positiveRate}%好评`)
            .fontSize(11)
            .fontColor('#B45309')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor('#FEF3C7')
            .borderRadius(4)
        } else if (this.activityMode === ActivityMode.GROUP_BUY) {
          Text(`拼团立省 ¥${formatPrice(Math.max(0, item.price - item.groupBuyPrice))} · 已有 ${item.salesCount % 800 + 120} 人成团`)
            .fontSize(11)
            .fontColor('#BE123C')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor('#FFE4E6')
            .borderRadius(4)
        } else if (this.activityMode === ActivityMode.POINTS_MALL) {
          Text(`市场参考价 ¥${formatPrice(item.price)} · 顺丰免邮寄送`)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        } else {
          Row({ space: 6 }) {
            ForEach(item.tags.slice(0, 2), (tag: string, tIdx: number) => {
              Text(tag)
                .fontSize(10)
                .fontColor(this.getTheme().primaryColor)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .backgroundColor(this.getTheme().primaryLightColor)
                .borderRadius(4)
            }, (tag: string, tIdx: number): string => `${item.id}_atag_${tIdx}_${tag}`)
          }
        }

        // Price & Action CTA Row
        Row() {
          if (this.activityMode === ActivityMode.POINTS_MALL) {
            Row({ space: 4 }) {
              Text(`${item.pointsCost}`)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#D97706')
              Text('积分')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor('#D97706')
                .margin({ bottom: 2 })
            }
            .alignItems(VerticalAlign.Bottom)
          } else if (this.activityMode === ActivityMode.GROUP_BUY) {
            Column({ space: 1 }) {
              Row({ space: 4 }) {
                Text('拼团价')
                  .fontSize(10)
                  .fontColor('#E11D48')
                Text(`¥${formatPrice(item.groupBuyPrice)}`)
                  .fontSize(19)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#E11D48')
              }
              .alignItems(VerticalAlign.Bottom)

              Text(`单买价 ¥${formatPrice(item.price)}`)
                .fontSize(11)
                .fontColor(CommonConstants.TEXT_MUTED)
                .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
            }
            .alignItems(HorizontalAlign.Start)
          } else {
            Row({ space: 6 }) {
              Text(`¥${formatPrice(item.price)}`)
                .fontSize(19)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)

              if (item.originalPrice > item.price) {
                Text(`¥${formatPrice(item.originalPrice)}`)
                  .fontSize(11)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
              }
            }
            .alignItems(VerticalAlign.Bottom)
          }

          Blank()

          if (this.activityMode === ActivityMode.FLASH_SALE) {
            Text('马上抢')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .padding({ left: 14, right: 14, top: 7, bottom: 7 })
              .backgroundColor(this.getTheme().primaryColor)
              .borderRadius(16)
              .onClick((): void => {
                this.openGoodsDetail(item.id);
              })
          } else if (this.activityMode === ActivityMode.GROUP_BUY) {
            Text('一键开团')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .padding({ left: 12, right: 12, top: 7, bottom: 7 })
              .backgroundColor('#E11D48')
              .borderRadius(16)
              .onClick((): void => {
                this.openGoodsDetail(item.id);
              })
          } else if (this.activityMode === ActivityMode.POINTS_MALL) {
            Text(this.userProfile.points >= item.pointsCost ? '立即兑换' : '积分不足')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.userProfile.points >= item.pointsCost ? '#1E293B' : '#FFFFFF')
              .padding({ left: 12, right: 12, top: 7, bottom: 7 })
              .backgroundColor(this.userProfile.points >= item.pointsCost ? '#FCD34D' : CommonConstants.TEXT_MUTED)
              .borderRadius(16)
              .onClick((): void => {
                this.requestRedeemPointsItem(item);
              })
          } else {
            Row({ space: 6 }) {
              Text('+')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().primaryColor)
                .width(28)
                .height(28)
                .textAlign(TextAlign.Center)
                .backgroundColor(this.getTheme().primaryLightColor)
                .borderRadius(14)
                .onClick((): void => {
                  this.quickAddCart(item);
                })

              Text('去看看')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor(this.getTheme().primaryColor)
                .borderRadius(14)
                .onClick((): void => {
                  this.openGoodsDetail(item.id);
                })
            }
          }
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Bottom)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(12)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .shadow({ radius: 6, color: '#0D000000', offsetX: 0, offsetY: 2 })
    .onClick((): void => {
      this.openGoodsDetail(item.id);
    })
  }

  @Builder
  buildRedeemConfirmModal(item: GoodsItem) {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#88000000')
        .onClick((): void => {
          this.pendingRedeemItem = undefined;
        })

      Column({ space: 14 }) {
        Text('确认积分兑换')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Row({ space: 10 }) {
          Image(resolveMedia(item.imageName))
            .width(56)
            .height(56)
            .borderRadius(8)
            .objectFit(ImageFit.Cover)

          Column({ space: 4 }) {
            Text(item.title)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(CommonConstants.TEXT_PRIMARY)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(`消耗 ${item.pointsCost} 积分（剩余 ${this.userProfile.points - item.pointsCost} 分）`)
              .fontSize(12)
              .fontColor('#D97706')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding(10)
        .backgroundColor(CommonConstants.PAGE_BG_COLOR)
        .borderRadius(10)

        Text('兑换成功后将自动生成待发货礼品订单，使用您的默认收货地址免费配送。')
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .lineHeight(18)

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
              this.pendingRedeemItem = undefined;
            })

          Text('确认兑换')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(40)
            .borderRadius(20)
            .backgroundColor(this.getTheme().primaryColor)
            .onClick((): void => {
              this.confirmRedeemPointsItem();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width('86%')
      .padding(18)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
      .shadow({ radius: 20, color: '#33000000', offsetX: 0, offsetY: 6 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        // Header Bar
        Row() {
          Stack({ alignContent: Alignment.Center }) {
            Image(resolveMedia('ic_back'))
              .width(22)
              .height(22)
              .fillColor(this.getTheme().headerTextColor)
          }
          .width(36)
          .height(36)
          .borderRadius(18)
          .onClick((): void => {
            router.back();
          })

          Text(this.pageTitle)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTheme().headerTextColor)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          Stack({ alignContent: Alignment.Center }) {
            Image(resolveMedia('ic_search'))
              .width(20)
              .height(20)
              .fillColor(this.getTheme().headerTextColor)
          }
          .width(36)
          .height(36)
          .borderRadius(18)
          .onClick((): void => {
            router.pushUrl({ url: RouteUrls.SEARCH }).catch((err: BusinessError): void => {
              Logger.error(TAG, `Failed to open search: ${err.message}`);
            });
          })
        }
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.HEADER_HEIGHT)
        .padding({ left: 8, right: 8 })
        .backgroundColor(this.getTheme().headerBgColor)

        // Activity List Content
        List({ space: 10 }) {
          ListItem() {
            this.buildActivityBanner()
          }

          ForEach(this.goodsList, (item: GoodsItem, index: number) => {
            ListItem() {
              this.buildActivityCard(item, index)
            }
          }, (item: GoodsItem, index: number): string => `act_${this.activityMode}_${index}_${item.id}`)

          ListItem() {
            Text(CommonConstants.REACH_BOTTOM_TEXT)
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_MUTED)
              .width(CommonConstants.FULL_PERCENT)
              .textAlign(TextAlign.Center)
              .padding({ top: 10, bottom: 24 })
          }
        }
        .width(CommonConstants.FULL_PERCENT)
        .layoutWeight(1)
        .padding({ left: 12, right: 12, top: 12 })
        .edgeEffect(EdgeEffect.Spring)
        .scrollBar(BarState.Off)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      // Points Mall Confirmation Dialog Overlay
      if (this.pendingRedeemItem !== undefined) {
        this.buildRedeemConfirmModal(this.pendingRedeemItem)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
