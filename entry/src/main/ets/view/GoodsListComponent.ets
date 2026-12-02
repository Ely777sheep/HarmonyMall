import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  ActivityMode,
  ActivityRouteParams,
  BannerItem,
  CategoryMeta,
  GoodsCategory,
  GoodsDetailRouteParams,
  GoodsItem,
  QuickActionItem,
  SearchRouteParams,
  SkuOption,
  SortType,
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, formatPrice, getSecondsToDayEnd, padTwo, resolveMedia, RouteUrls, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { PROMO_BANNERS, QUICK_ACTIONS } from '../viewmodel/InitialData';
import { ListDataSource } from '../viewmodel/ListDataSource';
import { MallStore } from '../viewmodel/MallStore';
import { PutDownRefreshLayout } from './PutDownRefreshLayout';

const INITIAL_PAGE_SIZE: number = 6;
const BACK_TO_TOP_SHOW_OFFSET: number = 300;

@Component
export struct GoodsListComponent {
  @Prop category: GoodsCategory = GoodsCategory.FEATURED;
  @Prop @Watch('onQueryChanged') sortType: SortType = SortType.DEFAULT;
  @Prop @Watch('onQueryChanged') onlySelfOperated: boolean = false;
  @Prop isTwoColumn: boolean = false;
  @Prop showFeaturedHeader: boolean = false;
  @Prop categoryMeta: CategoryMeta | undefined = undefined;

  onQuickAction?: (item: QuickActionItem) => void = undefined;
  onBannerClick?: (banner: BannerItem) => void = undefined;
  onToggleSort?: (sort: SortType) => void = undefined;
  onToggleSelfOperated?: () => void = undefined;
  onToggleLayout?: () => void = undefined;

  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @State loadedCount: number = 0;
  @State totalGoodsCount: number = 0;
  @State isRefreshing: boolean = false;
  @State showRefreshHeader: boolean = false;
  @State refreshText: string = CommonConstants.PULL_DOWN_TEXT;
  @State isLoadingMore: boolean = false;
  @State hasMore: boolean = true;
  @State scrollOffsetY: number = 0;
  @State flashSaleSecondsLeft: number = 7185;
  @State flashSaleItems: GoodsItem[] = [];

  private scroller: Scroller = new Scroller();
  private dataSource: ListDataSource = new ListDataSource();
  private allFilteredGoods: GoodsItem[] = [];
  private touchStartY: number = 0;
  private pullOffsetY: number = 0;
  private isPullingDown: boolean = false;
  private refreshTimerId: number = -1;
  private loadMoreTimerId: number = -1;
  private countdownTimerId: number = -1;

  aboutToAppear(): void {
    this.loadInitialData();
    if (this.showFeaturedHeader) {
      this.flashSaleItems = MallStore.getGoodsByActivity(ActivityMode.FLASH_SALE).slice(0, 4);
      this.startFlashCountdown();
    }
  }

  aboutToDisappear(): void {
    if (this.refreshTimerId !== -1) {
      clearTimeout(this.refreshTimerId);
      this.refreshTimerId = -1;
    }
    if (this.loadMoreTimerId !== -1) {
      clearTimeout(this.loadMoreTimerId);
      this.loadMoreTimerId = -1;
    }
    if (this.countdownTimerId !== -1) {
      clearInterval(this.countdownTimerId);
      this.countdownTimerId = -1;
    }
  }

  onQueryChanged(): void {
    this.loadInitialData();
  }

  private startFlashCountdown(): void {
    if (this.countdownTimerId !== -1) {
      clearInterval(this.countdownTimerId);
    }
    // 秒杀场次每日 24:00 结束，进入列表时先对齐真实剩余时间，而不是从硬编码值自循环
    this.flashSaleSecondsLeft = getSecondsToDayEnd();
    this.countdownTimerId = setInterval((): void => {
      if (this.flashSaleSecondsLeft > 0) {
        this.flashSaleSecondsLeft -= 1;
      } else {
        this.flashSaleSecondsLeft = getSecondsToDayEnd();
      }
    }, 1000);
  }

  private getFlashHours(): string {
    return padTwo(Math.floor(this.flashSaleSecondsLeft / 3600));
  }

  private getFlashMinutes(): string {
    return padTwo(Math.floor((this.flashSaleSecondsLeft % 3600) / 60));
  }

  private getFlashSeconds(): string {
    return padTwo(this.flashSaleSecondsLeft % 60);
  }

  private loadInitialData(): void {
    this.allFilteredGoods = MallStore.queryGoods(
      this.category,
      '',
      this.sortType,
      this.onlySelfOperated,
      0,
      0
    );
    this.totalGoodsCount = this.allFilteredGoods.length;
    const firstBatch: GoodsItem[] = this.allFilteredGoods.slice(0, INITIAL_PAGE_SIZE);
    this.dataSource.reloadData(firstBatch);
    this.loadedCount = firstBatch.length;
    this.hasMore = this.loadedCount < this.totalGoodsCount;
    this.isLoadingMore = false;
  }

  private loadMoreData(): void {
    if (this.isLoadingMore || !this.hasMore || this.isRefreshing) {
      return;
    }
    this.isLoadingMore = true;
    if (this.loadMoreTimerId !== -1) {
      clearTimeout(this.loadMoreTimerId);
    }
    this.loadMoreTimerId = setTimeout((): void => {
      const nextStart: number = this.loadedCount;
      const nextEnd: number = Math.min(this.totalGoodsCount, nextStart + INITIAL_PAGE_SIZE);
      if (nextEnd > nextStart) {
        const nextBatch: GoodsItem[] = this.allFilteredGoods.slice(nextStart, nextEnd);
        this.dataSource.pushData(nextBatch);
        this.loadedCount = nextEnd;
      }
      this.hasMore = this.loadedCount < this.totalGoodsCount;
      this.isLoadingMore = false;
      this.loadMoreTimerId = -1;
    }, 350);
  }

  private executeRefresh(): void {
    if (this.isRefreshing) {
      return;
    }
    this.isRefreshing = true;
    this.showRefreshHeader = true;
    this.refreshText = CommonConstants.REFRESHING_TEXT;
    if (this.refreshTimerId !== -1) {
      clearTimeout(this.refreshTimerId);
    }
    this.refreshTimerId = setTimeout((): void => {
      this.loadInitialData();
      if (this.showFeaturedHeader) {
        this.flashSaleItems = MallStore.getGoodsByActivity(ActivityMode.FLASH_SALE).slice(0, 4);
      }
      this.isRefreshing = false;
      this.showRefreshHeader = false;
      this.refreshText = CommonConstants.PULL_DOWN_TEXT;
      this.refreshTimerId = -1;
      promptAction.showToast({
        message: CommonConstants.REFRESH_SUCCESS_TEXT,
        duration: 1500
      });
    }, CommonConstants.REFRESH_DURATION_MS);
  }

  private handleScrollTouch(event: TouchEvent): void {
    if (event.touches.length === 0) {
      return;
    }
    const currentTouchY: number = event.touches[0].y;
    if (event.type === TouchType.Down) {
      this.touchStartY = currentTouchY;
      this.pullOffsetY = 0;
      this.isPullingDown = false;
      return;
    }

    if (event.type === TouchType.Move) {
      const deltaY: number = currentTouchY - this.touchStartY;
      if (this.isRefreshing) {
        return;
      }
      if (this.isPullingDown) {
        // 已进入下拉态：偏移量必须跟随手指实时变化，用户把手指拖回去就等于取消本次刷新
        if (deltaY > 0) {
          this.pullOffsetY = Math.min(CommonConstants.REFRESH_MAX_OFFSET, deltaY);
          this.refreshText = this.pullOffsetY >= CommonConstants.REFRESH_THRESHOLD ?
            CommonConstants.RELEASE_REFRESH_TEXT : CommonConstants.PULL_DOWN_TEXT;
          return;
        }
        // 拖回到起点以上 → 退出下拉态，本次不刷新
        this.isPullingDown = false;
        this.pullOffsetY = 0;
        this.showRefreshHeader = false;
        this.refreshText = CommonConstants.PULL_DOWN_TEXT;
        return;
      }
      const currentScrollY: number = this.scroller.currentOffset().yOffset;
      if (currentScrollY <= 2 && deltaY > 12) {
        this.isPullingDown = true;
        this.showRefreshHeader = true;
        this.pullOffsetY = Math.min(CommonConstants.REFRESH_MAX_OFFSET, deltaY);
        if (this.pullOffsetY >= CommonConstants.REFRESH_THRESHOLD) {
          this.refreshText = CommonConstants.RELEASE_REFRESH_TEXT;
        } else {
          this.refreshText = CommonConstants.PULL_DOWN_TEXT;
        }
      }
      return;
    }

    if (event.type === TouchType.Cancel) {
      // 手势被系统打断（斜切 Tab、下拉通知栏、来电等）时必须撤销本次下拉，不能当作松手刷新
      this.isPullingDown = false;
      this.pullOffsetY = 0;
      if (!this.isRefreshing) {
        this.showRefreshHeader = false;
        this.refreshText = CommonConstants.PULL_DOWN_TEXT;
      }
      return;
    }

    if (event.type === TouchType.Up) {
      const deltaY: number = currentTouchY - this.touchStartY;
      if (this.isPullingDown) {
        this.isPullingDown = false;
        if (this.pullOffsetY >= CommonConstants.REFRESH_THRESHOLD && !this.isRefreshing) {
          this.executeRefresh();
        } else if (!this.isRefreshing) {
          this.showRefreshHeader = false;
          this.refreshText = CommonConstants.PULL_DOWN_TEXT;
        }
      } else if (deltaY < -50 && this.hasMore && !this.isLoadingMore) {
        // Assist upward swipe near bottom for responsive lazy loading
        if (this.scroller.isAtEnd()) {
          this.loadMoreData();
        }
      }
      this.pullOffsetY = 0;
    }
  }

  private navigateToGoodsDetail(goodsId: string): void {
    const routeParams: GoodsDetailRouteParams = { goodsId: goodsId };
    router.pushUrl({
      url: RouteUrls.GOODS_DETAIL,
      params: routeParams
    }).catch((err: BusinessError): void => {
      promptAction.showToast({ message: `页面跳转失败: ${err.message}`, duration: 1500 });
    });
  }

  private handleBannerTap(banner: BannerItem): void {
    if (this.onBannerClick !== undefined) {
      this.onBannerClick(banner);
      return;
    }
    if (banner.targetRoute === RouteUrls.GOODS_DETAIL && banner.goodsId !== undefined) {
      this.navigateToGoodsDetail(banner.goodsId);
      return;
    }
    if (banner.targetRoute === RouteUrls.ACTIVITY && banner.activityMode !== undefined) {
      const params: ActivityRouteParams = {
        mode: banner.activityMode,
        title: banner.title
      };
      router.pushUrl({
        url: RouteUrls.ACTIVITY,
        params: params
      }).catch((err: BusinessError): void => {
        promptAction.showToast({ message: `打开活动页失败: ${err.message}`, duration: 1500 });
      });
    }
  }

  private handleQuickActionTap(action: QuickActionItem): void {
    if (action.targetRoute === 'ACTION_CHECKIN') {
      const success: boolean = MallStore.performDailyCheckIn();
      if (success) {
        const streak: number = MallStore.getUserProfile().checkInStreak;
        promptAction.showToast({
          message: `签到成功！获得 +${CommonConstants.DAILY_CHECKIN_POINTS} 积分，已连续签到 ${streak} 天`,
          duration: 2000
        });
      } else {
        promptAction.showToast({
          message: '今日已签到，明天再来领取积分吧',
          duration: 1800
        });
      }
      return;
    }
    if (this.onQuickAction !== undefined) {
      this.onQuickAction(action);
      return;
    }
    if (action.targetRoute === RouteUrls.COUPON_CENTER) {
      router.pushUrl({ url: RouteUrls.COUPON_CENTER }).catch((err: BusinessError): void => {
        promptAction.showToast({ message: `打开领券中心失败: ${err.message}`, duration: 1500 });
      });
      return;
    }
    if (action.targetRoute === RouteUrls.ACTIVITY && action.activityMode !== undefined) {
      const params: ActivityRouteParams = {
        mode: action.activityMode,
        title: action.title
      };
      router.pushUrl({
        url: RouteUrls.ACTIVITY,
        params: params
      }).catch((err: BusinessError): void => {
        promptAction.showToast({ message: `打开专场失败: ${err.message}`, duration: 1500 });
      });
    }
  }

  private navigateToSubCategorySearch(subCategory: string): void {
    const params: SearchRouteParams = {
      initialKeyword: subCategory,
      initialCategory: this.category === GoodsCategory.FEATURED ? undefined : this.category
    };
    router.pushUrl({
      url: RouteUrls.SEARCH,
      params: params
    }).catch((err: BusinessError): void => {
      promptAction.showToast({ message: `打开搜索失败: ${err.message}`, duration: 1500 });
    });
  }

  private handleQuickAddToCart(item: GoodsItem): void {
    let targetSku: SkuOption | undefined = undefined;
    if (item.skus.length > 0) {
      targetSku = item.skus[0];
    } else {
      targetSku = {
        skuId: `${item.id}_default`,
        color: item.colors.length > 0 ? item.colors[0] : '标准款',
        edition: item.editions.length > 0 ? item.editions[0] : '官方标配',
        price: item.price,
        stock: item.stock
      };
    }
    const added: boolean = MallStore.addToCart(item, targetSku, 1);
    if (added) {
      promptAction.showToast({
        message: `已加入购物车：${item.title.slice(0, 14)}...`,
        duration: 1400
      });
    } else {
      promptAction.showToast({ message: '该商品已售罄，暂时无法加入购物车', duration: 1600 });
    }
  }

  private handlePriceSortClick(): void {
    const nextSort: SortType = this.sortType === SortType.PRICE_ASC
      ? SortType.PRICE_DESC
      : SortType.PRICE_ASC;
    if (this.onToggleSort !== undefined) {
      this.onToggleSort(nextSort);
    }
  }

  private formatReviewSummary(item: GoodsItem): string {
    const countText: string = item.reviewCount >= 10000
      ? `${(item.reviewCount / 10000).toFixed(1)}万+条评价`
      : `${item.reviewCount}条评价`;
    return `${countText}  ${item.positiveRate}%好评`;
  }

  private formatSalesCount(salesCount: number): string {
    if (salesCount >= 10000) {
      return `月销 ${(salesCount / 10000).toFixed(1)}万+`;
    }
    return `月销 ${salesCount}`;
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  @Builder
  buildPromoSwiper() {
    Column() {
      Swiper() {
        ForEach(PROMO_BANNERS, (banner: BannerItem) => {
          Stack({ alignContent: Alignment.BottomStart }) {
            Image(resolveMedia(banner.imageName))
              .width(CommonConstants.FULL_PERCENT)
              .height(CommonConstants.BANNER_HEIGHT)
              .objectFit(ImageFit.Cover)
              .borderRadius(CommonConstants.CARD_RADIUS)

            Column({ space: 4 }) {
              Row({ space: 6 }) {
                Text('精选活动')
                  .fontSize(10)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .backgroundColor(this.getTheme().primaryColor)
                  .borderRadius(4)
                Text(banner.title)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              Text(banner.subtitle)
                .fontSize(12)
                .fontColor('#F2F4F7')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width(CommonConstants.FULL_PERCENT)
            .alignItems(HorizontalAlign.Start)
            .padding({ left: 14, right: 14, top: 12, bottom: 16 })
            .linearGradient({
              direction: GradientDirection.Top,
              colors: [['#CC000000', 0.0], ['#00000000', 1.0]]
            })
            .borderRadius({ bottomLeft: CommonConstants.CARD_RADIUS, bottomRight: CommonConstants.CARD_RADIUS })
          }
          .width(CommonConstants.FULL_PERCENT)
          .height(CommonConstants.BANNER_HEIGHT)
          .onClick((): void => {
            this.handleBannerTap(banner);
          })
        }, (banner: BannerItem): string => banner.id)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.BANNER_HEIGHT)
      .autoPlay(true)
      .interval(4000)
      .loop(true)
      .indicator(
        Indicator.dot()
          .selectedColor(this.getTheme().primaryColor)
          .color('#AAFFFFFF')
          .itemWidth(6)
          .selectedItemWidth(16)
      )
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING, top: 8 })
  }

  @Builder
  buildQuickActionGrid() {
    Column() {
      Column({ space: 12 }) {
        Row() {
          ForEach(QUICK_ACTIONS.slice(0, 4), (item: QuickActionItem) => {
            Column({ space: 6 }) {
              Stack({ alignContent: Alignment.Center }) {
                Circle()
                  .width(44)
                  .height(44)
                  .fill(item.bgColor)
                Image(resolveMedia(item.iconName))
                  .width(22)
                  .height(22)
                  .fillColor(item.iconColor)
              }
              Text(item.title)
                .fontSize(12)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .fontWeight(FontWeight.Medium)
                .maxLines(1)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Center)
            .onClick((): void => {
              this.handleQuickActionTap(item);
            })
          }, (item: QuickActionItem): string => item.id)
        }
        .width(CommonConstants.FULL_PERCENT)

        Row() {
          ForEach(QUICK_ACTIONS.slice(4, 8), (item: QuickActionItem) => {
            Column({ space: 6 }) {
              Stack({ alignContent: Alignment.Center }) {
                Circle()
                  .width(44)
                  .height(44)
                  .fill(item.bgColor)
                Image(resolveMedia(item.iconName))
                  .width(22)
                  .height(22)
                  .fillColor(item.iconColor)
              }
              Text(item.title)
                .fontSize(12)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .fontWeight(FontWeight.Medium)
                .maxLines(1)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Center)
            .onClick((): void => {
              this.handleQuickActionTap(item);
            })
          }, (item: QuickActionItem): string => item.id)
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 8, right: 8, top: 14, bottom: 14 })
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING, top: 10 })
  }

  @Builder
  buildFlashSaleStrip() {
    Column() {
      Column({ space: 10 }) {
        Row() {
          Row({ space: 6 }) {
            Image(resolveMedia('ic_flash'))
              .width(18)
              .height(18)
              .fillColor(this.getTheme().primaryColor)
            Text('限时秒杀')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Row({ space: 3 }) {
              Text(this.getFlashHours())
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                .backgroundColor(this.getTheme().primaryColor)
                .borderRadius(4)
              Text(':')
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().primaryColor)
              Text(this.getFlashMinutes())
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                .backgroundColor(this.getTheme().primaryColor)
                .borderRadius(4)
              Text(':')
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().primaryColor)
              Text(this.getFlashSeconds())
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                .backgroundColor(this.getTheme().primaryColor)
                .borderRadius(4)
            }
            .margin({ left: 4 })
          }

          Blank()

          Row({ space: 2 }) {
            Text('全部秒杀')
              .fontSize(12)
              .fontColor(this.getTheme().primaryColor)
            Text('>')
              .fontSize(12)
              .fontColor(this.getTheme().primaryColor)
          }
          .onClick((): void => {
            const params: ActivityRouteParams = {
              mode: ActivityMode.FLASH_SALE,
              title: '限时秒杀'
            };
            router.pushUrl({
              url: RouteUrls.ACTIVITY,
              params: params
            }).catch((err: BusinessError): void => {
              promptAction.showToast({ message: `打开秒杀专场失败: ${err.message}`, duration: 1500 });
            });
          })
        }
        .width(CommonConstants.FULL_PERCENT)

        Row({ space: 8 }) {
          ForEach(this.flashSaleItems, (item: GoodsItem) => {
            Column({ space: 4 }) {
              Image(resolveMedia(item.imageName))
                .width(CommonConstants.FULL_PERCENT)
                .height(68)
                .objectFit(ImageFit.Cover)
                .borderRadius(8)
              Text(`¥${formatPrice(item.price)}`)
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)
              Text(`¥${formatPrice(item.originalPrice)}`)
                .fontSize(10)
                .fontColor(CommonConstants.TEXT_MUTED)
                .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Center)
            .onClick((): void => {
              this.navigateToGoodsDetail(item.id);
            })
          }, (item: GoodsItem): string => item.id)
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding(12)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING, top: 10 })
  }

  @Builder
  buildCategoryPromoBanner() {
    if (this.categoryMeta !== undefined) {
      Column({ space: 10 }) {
        Column({ space: 4 }) {
          Row() {
            Text(this.categoryMeta.bannerTitle)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Blank()
            Text('频道专享 >')
              .fontSize(11)
              .fontColor('#FFFFFF')
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .backgroundColor('#33FFFFFF')
              .borderRadius(10)
          }
          .width(CommonConstants.FULL_PERCENT)

          Text(this.categoryMeta.bannerSubtitle)
            .fontSize(12)
            .fontColor('#E8EEF5')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 14, right: 14, top: 14, bottom: 14 })
        .backgroundColor(this.categoryMeta.bannerColor)
        .borderRadius(CommonConstants.CARD_RADIUS)
        .onClick((): void => {
          if (this.categoryMeta === undefined) {
            return;
          }
          const params: SearchRouteParams = {
            initialCategory: this.categoryMeta.category
          };
          router.pushUrl({
            url: RouteUrls.SEARCH,
            params: params
          }).catch((err: BusinessError): void => {
            promptAction.showToast({ message: `跳转搜索失败: ${err.message}`, duration: 1500 });
          });
        })

        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.categoryMeta.subCategories, (sub: string) => {
              Text(sub)
                .fontSize(12)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor(CommonConstants.CARD_BG_COLOR)
                .borderRadius(14)
                .onClick((): void => {
                  this.navigateToSubCategorySearch(sub);
                })
            }, (sub: string): string => `${this.category}_sub_${sub}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING, top: 10 })
    }
  }

  @Builder
  buildSortFilterBar() {
    Column() {
      Row() {
        Text('综合')
          .fontSize(13)
          .fontWeight(this.sortType === SortType.DEFAULT ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.sortType === SortType.DEFAULT ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
          .padding({ left: 6, right: 6, top: 6, bottom: 6 })
          .onClick((): void => {
            if (this.onToggleSort !== undefined) {
              this.onToggleSort(SortType.DEFAULT);
            }
          })

        Text('销量')
          .fontSize(13)
          .fontWeight(this.sortType === SortType.SALES_DESC ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.sortType === SortType.SALES_DESC ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
          .padding({ left: 6, right: 6, top: 6, bottom: 6 })
          .onClick((): void => {
            if (this.onToggleSort !== undefined) {
              this.onToggleSort(SortType.SALES_DESC);
            }
          })

        Row({ space: 2 }) {
          Text('价格')
            .fontSize(13)
            .fontWeight(
              (this.sortType === SortType.PRICE_ASC || this.sortType === SortType.PRICE_DESC)
                ? FontWeight.Bold
                : FontWeight.Normal
            )
            .fontColor(
              (this.sortType === SortType.PRICE_ASC || this.sortType === SortType.PRICE_DESC)
                ? this.getTheme().primaryColor
                : CommonConstants.TEXT_SECONDARY
            )
          Text(
            this.sortType === SortType.PRICE_ASC
              ? '↑'
              : (this.sortType === SortType.PRICE_DESC ? '↓' : '⇅')
          )
            .fontSize(11)
            .fontColor(
              (this.sortType === SortType.PRICE_ASC || this.sortType === SortType.PRICE_DESC)
                ? this.getTheme().primaryColor
                : CommonConstants.TEXT_MUTED
            )
        }
        .padding({ left: 6, right: 6, top: 6, bottom: 6 })
        .onClick((): void => {
          this.handlePriceSortClick();
        })

        Text('好评')
          .fontSize(13)
          .fontWeight(this.sortType === SortType.RATING_DESC ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.sortType === SortType.RATING_DESC ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
          .padding({ left: 6, right: 6, top: 6, bottom: 6 })
          .onClick((): void => {
            if (this.onToggleSort !== undefined) {
              this.onToggleSort(SortType.RATING_DESC);
            }
          })

        Blank()

        Text('自营')
          .fontSize(12)
          .fontWeight(this.onlySelfOperated ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.onlySelfOperated ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor(this.onlySelfOperated ? this.getTheme().primaryLightColor : '#F2F4F7')
          .borderRadius(12)
          .border({
            width: 1,
            color: this.onlySelfOperated ? this.getTheme().primaryColor : '#00000000'
          })
          .onClick((): void => {
            if (this.onToggleSelfOperated !== undefined) {
              this.onToggleSelfOperated();
            }
          })

        Stack({ alignContent: Alignment.Center }) {
          Image(resolveMedia(this.isTwoColumn ? 'ic_list' : 'ic_grid'))
            .width(18)
            .height(18)
            .fillColor(CommonConstants.TEXT_PRIMARY)
        }
        .width(32)
        .height(32)
        .margin({ left: 6 })
        .backgroundColor('#F2F4F7')
        .borderRadius(8)
        .onClick((): void => {
          if (this.onToggleLayout !== undefined) {
            this.onToggleLayout();
          }
        })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 12, right: 10, top: 8, bottom: 8 })
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING, top: 10, bottom: 8 })
  }

  @Builder
  buildSingleColumnCard(item: GoodsItem) {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Image(resolveMedia(item.imageName))
          .width(114)
          .height(114)
          .objectFit(ImageFit.Cover)
          .borderRadius(10)
          .backgroundColor('#F2F4F7')

        if (item.isFlashSale) {
          Text('秒杀')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius({ topLeft: 10, bottomRight: 8 })
        }
      }
      .width(114)
      .height(114)

      Column({ space: 5 }) {
        Row({ space: 4 }) {
          if (item.isSelfOperated) {
            Text('自营')
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .padding({ left: 5, right: 5, top: 1, bottom: 1 })
              .backgroundColor(this.getTheme().primaryColor)
              .borderRadius(4)
          }
          Text(item.title)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Top)

        Text(item.subtitle)
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width(CommonConstants.FULL_PERCENT)

        Row({ space: 6 }) {
          ForEach(item.tags.slice(0, 3), (tag: string) => {
            Text(tag)
              .fontSize(10)
              .fontColor(this.getTheme().primaryColor)
              .padding({ left: 5, right: 5, top: 2, bottom: 2 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(4)
          }, (tag: string): string => `${item.id}_${tag}`)
        }
        .width(CommonConstants.FULL_PERCENT)

        Text(`${this.formatReviewSummary(item)} · ${this.formatSalesCount(item.salesCount)}`)
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_MUTED)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width(CommonConstants.FULL_PERCENT)

        Row() {
          Row({ space: 4 }) {
            Text('¥')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().priceColor)
            Text(`${formatPrice(item.price)}`)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().priceColor)
            if (item.originalPrice > item.price) {
              Text(`¥${formatPrice(item.originalPrice)}`)
                .fontSize(11)
                .fontColor(CommonConstants.TEXT_MUTED)
                .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
                .margin({ left: 2 })
            }
          }
          .alignItems(VerticalAlign.Bottom)

          Blank()

          Stack({ alignContent: Alignment.Center }) {
            Circle()
              .width(30)
              .height(30)
              .fill(this.getTheme().primaryLightColor)
            Image(resolveMedia('ic_cart'))
              .width(16)
              .height(16)
              .fillColor(this.getTheme().primaryColor)
          }
          .onClick((): void => {
            this.handleQuickAddToCart(item);
          })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Center)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(10)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .onClick((): void => {
      this.navigateToGoodsDetail(item.id);
    })
  }

  @Builder
  buildTwoColumnCard(item: GoodsItem) {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Image(resolveMedia(item.imageName))
          .width(CommonConstants.FULL_PERCENT)
          .height(148)
          .objectFit(ImageFit.Cover)
          .borderRadius({ topLeft: CommonConstants.CARD_RADIUS, topRight: CommonConstants.CARD_RADIUS })
          .backgroundColor('#F2F4F7')

        if (item.isFlashSale) {
          Text('限时秒杀')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius({ topLeft: CommonConstants.CARD_RADIUS, bottomRight: 8 })
        } else if (item.isSelfOperated) {
          Text('官方自营')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor(this.getTheme().accentColor)
            .borderRadius({ topLeft: CommonConstants.CARD_RADIUS, bottomRight: 8 })
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(148)

      Column({ space: 5 }) {
        Text(item.title)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .height(36)
          .width(CommonConstants.FULL_PERCENT)

        Row({ space: 4 }) {
          ForEach(item.tags.slice(0, 2), (tag: string) => {
            Text(tag)
              .fontSize(9)
              .fontColor(this.getTheme().primaryColor)
              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(3)
          }, (tag: string): string => `${item.id}_g_${tag}`)
        }
        .width(CommonConstants.FULL_PERCENT)

        Text(`${item.positiveRate}%好评 · ${this.formatSalesCount(item.salesCount)}`)
          .fontSize(10)
          .fontColor(CommonConstants.TEXT_MUTED)
          .maxLines(1)
          .width(CommonConstants.FULL_PERCENT)

        Row() {
          Row({ space: 2 }) {
            Text('¥')
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().priceColor)
            Text(`${formatPrice(item.price)}`)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().priceColor)
            if (item.originalPrice > item.price) {
              Text(`¥${formatPrice(item.originalPrice)}`)
                .fontSize(10)
                .fontColor(CommonConstants.TEXT_MUTED)
                .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
            }
          }
          .alignItems(VerticalAlign.Bottom)

          Blank()

          Stack({ alignContent: Alignment.Center }) {
            Circle()
              .width(26)
              .height(26)
              .fill(this.getTheme().primaryLightColor)
            Image(resolveMedia('ic_cart'))
              .width(14)
              .height(14)
              .fillColor(this.getTheme().primaryColor)
          }
          .onClick((): void => {
            this.handleQuickAddToCart(item);
          })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Center)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 8, right: 8, bottom: 10 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .onClick((): void => {
      this.navigateToGoodsDetail(item.id);
    })
  }

  @Builder
  buildFooter() {
    Column() {
      if (this.totalGoodsCount === 0) {
        Column({ space: 10 }) {
          Image(resolveMedia('empty_order'))
            .width(96)
            .height(96)
            .objectFit(ImageFit.Contain)
          Text('暂无符合当前筛选条件的商品')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          if (this.onlySelfOperated) {
            Button('查看全部商品')
              .fontSize(13)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getTheme().primaryColor)
              .borderRadius(18)
              .height(34)
              .onClick((): void => {
                if (this.onToggleSelfOperated !== undefined) {
                  this.onToggleSelfOperated();
                }
              })
          }
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ top: 36, bottom: 36 })
        .alignItems(HorizontalAlign.Center)
      } else if (this.isLoadingMore) {
        Row({ space: 8 }) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color(this.getTheme().primaryColor)
          Text(CommonConstants.LOAD_MORE_TEXT)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .height(48)
        .justifyContent(FlexAlign.Center)
        .width(CommonConstants.FULL_PERCENT)
      } else if (this.hasMore) {
        Row({ space: 6 }) {
          Text(`上拉或点击加载更多 (${this.loadedCount}/${this.totalGoodsCount})`)
            .fontSize(12)
            .fontColor(this.getTheme().primaryColor)
        }
        .height(48)
        .justifyContent(FlexAlign.Center)
        .width(CommonConstants.FULL_PERCENT)
        .onClick((): void => {
          this.loadMoreData();
        })
      } else {
        Row({ space: 10 }) {
          Divider()
            .width(42)
            .color(CommonConstants.DIVIDER_COLOR)
          Text(CommonConstants.REACH_BOTTOM_TEXT)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_MUTED)
          Divider()
            .width(42)
            .color(CommonConstants.DIVIDER_COLOR)
        }
        .height(52)
        .justifyContent(FlexAlign.Center)
        .width(CommonConstants.FULL_PERCENT)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ bottom: 16 })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Scroll(this.scroller) {
        Column() {
          if (this.showRefreshHeader) {
            PutDownRefreshLayout({
              refreshText: this.refreshText,
              isRefreshing: this.isRefreshing,
              pullOffset: this.pullOffsetY
            })
          }

          if (this.showFeaturedHeader) {
            this.buildPromoSwiper()
            this.buildQuickActionGrid()
            if (this.flashSaleItems.length > 0) {
              this.buildFlashSaleStrip()
            }
          } else if (this.categoryMeta !== undefined) {
            this.buildCategoryPromoBanner()
          }

          this.buildSortFilterBar()

          if (this.totalGoodsCount > 0) {
            List({ space: 10 }) {
              LazyForEach(this.dataSource, (item: GoodsItem) => {
                ListItem() {
                  if (this.isTwoColumn) {
                    this.buildTwoColumnCard(item)
                  } else {
                    this.buildSingleColumnCard(item)
                  }
                }
                .padding({
                  left: this.isTwoColumn ? 4 : 0,
                  right: this.isTwoColumn ? 4 : 0
                })
              }, (item: GoodsItem): string => `${item.id}_${this.isTwoColumn ? '2c' : '1c'}`)
            }
            .lanes(this.isTwoColumn ? 2 : 1)
            .width(CommonConstants.FULL_PERCENT)
            .padding({
              left: this.isTwoColumn ? 8 : CommonConstants.PAGE_PADDING,
              right: this.isTwoColumn ? 8 : CommonConstants.PAGE_PADDING
            })
            .scrollBar(BarState.Off)
            .enableScrollInteraction(false)
          }

          this.buildFooter()
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .onDidScroll((_xOffset: number, _yOffset: number, _scrollState: ScrollState): void => {
        this.scrollOffsetY = this.scroller.currentOffset().yOffset;
      })
      .onScrollEdge((side: Edge): void => {
        if (side === Edge.Bottom) {
          this.loadMoreData();
        }
      })
      .onTouch((event: TouchEvent): void => {
        this.handleScrollTouch(event);
      })

      if (this.scrollOffsetY > BACK_TO_TOP_SHOW_OFFSET) {
        Column({ space: 1 }) {
          Image(resolveMedia('ic_top'))
            .width(18)
            .height(18)
            .fillColor(this.getTheme().primaryColor)
          Text('顶部')
            .fontSize(9)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_SECONDARY)
        }
        .width(44)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#F5FFFFFF')
        .borderRadius(22)
        .border({ width: 1, color: CommonConstants.DIVIDER_COLOR })
        .shadow({
          radius: 10,
          color: '#22000000',
          offsetX: 0,
          offsetY: 3
        })
        .margin({ right: 16, bottom: 20 })
        .onClick((): void => {
          this.scroller.scrollEdge(Edge.Top);
        })
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
