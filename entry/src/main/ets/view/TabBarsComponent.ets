import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  ActivityRouteParams,
  BannerItem,
  GoodsCategory,
  GoodsDetailRouteParams,
  QuickActionItem,
  SearchRouteParams,
  SortType,
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, resolveMedia, RouteUrls, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { getCategoryMeta } from '../viewmodel/InitialData';
import { MallStore } from '../viewmodel/MallStore';
import { GoodsListComponent } from './GoodsListComponent';

@Component
export struct TabBarsComponent {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.CURRENT_CITY) currentCity: string = CommonConstants.DEFAULT_CITY;

  @State currentTabIndex: number = 0;
  @State hotKeywordIndex: number = 0;
  @State tabSortTypes: SortType[] = [
    SortType.DEFAULT,
    SortType.DEFAULT,
    SortType.DEFAULT,
    SortType.DEFAULT,
    SortType.DEFAULT,
    SortType.DEFAULT,
    SortType.DEFAULT,
    SortType.DEFAULT
  ];
  @State tabSelfOperated: boolean[] = [false, false, false, false, false, false, false, false];
  @State tabTwoColumn: boolean[] = [false, false, false, false, false, false, false, false];

  private tabsController: TabsController = new TabsController();
  private hotSearchTimerId: number = -1;

  aboutToAppear(): void {
    this.startHotSearchRotation();
  }

  aboutToDisappear(): void {
    if (this.hotSearchTimerId !== -1) {
      clearInterval(this.hotSearchTimerId);
      this.hotSearchTimerId = -1;
    }
  }

  private startHotSearchRotation(): void {
    if (this.hotSearchTimerId !== -1) {
      clearInterval(this.hotSearchTimerId);
    }
    this.hotSearchTimerId = setInterval((): void => {
      if (CommonConstants.HOT_SEARCH_KEYWORDS.length > 0) {
        this.hotKeywordIndex = (this.hotKeywordIndex + 1) % CommonConstants.HOT_SEARCH_KEYWORDS.length;
      }
    }, 3200);
  }

  private getCurrentHotKeyword(): string {
    if (CommonConstants.HOT_SEARCH_KEYWORDS.length === 0) {
      return '搜索鸿蒙好物';
    }
    return CommonConstants.HOT_SEARCH_KEYWORDS[this.hotKeywordIndex];
  }

  private getShortCityName(): string {
    if (this.currentCity.length > 4) {
      return `${this.currentCity.slice(0, 3)}…`;
    }
    return this.currentCity;
  }

  private updateTabSort(tabIndex: number, sort: SortType): void {
    const next: SortType[] = this.tabSortTypes.slice();
    if (tabIndex >= 0 && tabIndex < next.length) {
      next[tabIndex] = sort;
      this.tabSortTypes = next;
    }
  }

  private toggleTabSelfOperated(tabIndex: number): void {
    const next: boolean[] = this.tabSelfOperated.slice();
    if (tabIndex >= 0 && tabIndex < next.length) {
      next[tabIndex] = !next[tabIndex];
      this.tabSelfOperated = next;
    }
  }

  private toggleTabLayout(tabIndex: number): void {
    const next: boolean[] = this.tabTwoColumn.slice();
    if (tabIndex >= 0 && tabIndex < next.length) {
      next[tabIndex] = !next[tabIndex];
      this.tabTwoColumn = next;
    }
  }

  private navigateToCitySearch(): void {
    router.pushUrl({ url: RouteUrls.CITY_SEARCH }).catch((err: BusinessError): void => {
      promptAction.showToast({ message: `打开城市选择失败: ${err.message}`, duration: 1500 });
    });
  }

  private navigateToSearch(presetKeyword?: string): void {
    const params: SearchRouteParams = {
      initialKeyword: presetKeyword
    };
    router.pushUrl({
      url: RouteUrls.SEARCH,
      params: params
    }).catch((err: BusinessError): void => {
      promptAction.showToast({ message: `打开搜索页失败: ${err.message}`, duration: 1500 });
    });
  }

  private navigateToCouponCenter(): void {
    router.pushUrl({ url: RouteUrls.COUPON_CENTER }).catch((err: BusinessError): void => {
      promptAction.showToast({ message: `打开领券中心失败: ${err.message}`, duration: 1500 });
    });
  }

  private handleBannerClick(banner: BannerItem): void {
    if (banner.targetRoute === RouteUrls.GOODS_DETAIL && banner.goodsId !== undefined) {
      const detailParams: GoodsDetailRouteParams = { goodsId: banner.goodsId };
      router.pushUrl({
        url: RouteUrls.GOODS_DETAIL,
        params: detailParams
      }).catch((err: BusinessError): void => {
        promptAction.showToast({ message: `打开商品详情失败: ${err.message}`, duration: 1500 });
      });
      return;
    }
    if (banner.targetRoute === RouteUrls.ACTIVITY && banner.activityMode !== undefined) {
      const actParams: ActivityRouteParams = {
        mode: banner.activityMode,
        title: banner.title
      };
      router.pushUrl({
        url: RouteUrls.ACTIVITY,
        params: actParams
      }).catch((err: BusinessError): void => {
        promptAction.showToast({ message: `打开活动专场失败: ${err.message}`, duration: 1500 });
      });
    }
  }

  private handleQuickAction(action: QuickActionItem): void {
    if (action.targetRoute === 'ACTION_CHECKIN') {
      const ok: boolean = MallStore.performDailyCheckIn();
      if (ok) {
        const streak: number = MallStore.getUserProfile().checkInStreak;
        promptAction.showToast({
          message: `签到成功！获得 +${CommonConstants.DAILY_CHECKIN_POINTS} 积分，连续签到 ${streak} 天`,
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
    if (action.targetRoute === RouteUrls.COUPON_CENTER) {
      this.navigateToCouponCenter();
      return;
    }
    if (action.targetRoute === RouteUrls.ACTIVITY && action.activityMode !== undefined) {
      const actParams: ActivityRouteParams = {
        mode: action.activityMode,
        title: action.title
      };
      router.pushUrl({
        url: RouteUrls.ACTIVITY,
        params: actParams
      }).catch((err: BusinessError): void => {
        promptAction.showToast({ message: `打开活动页失败: ${err.message}`, duration: 1500 });
      });
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  @Builder
  buildTopHeaderStrip() {
    Row({ space: 8 }) {
      // City Selector Button
      Row({ space: 3 }) {
        Image(resolveMedia('ic_location'))
          .width(15)
          .height(15)
          .fillColor(this.getTheme().headerTextColor)
        Text(this.getShortCityName())
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getTheme().headerTextColor)
          .maxLines(1)
        Text('▾')
          .fontSize(10)
          .fontColor(this.getTheme().headerTextColor)
      }
      .padding({ left: 8, right: 8, top: 6, bottom: 6 })
      .backgroundColor('#26FFFFFF')
      .borderRadius(16)
      .onClick((): void => {
        this.navigateToCitySearch();
      })

      // Rotating Hot-Search Bar
      Row({ space: 6 }) {
        Image(resolveMedia('ic_search'))
          .width(16)
          .height(16)
          .fillColor(CommonConstants.TEXT_MUTED)
        Text(`热搜：${this.getCurrentHotKeyword()}`)
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .animation({ duration: 220, curve: Curve.EaseInOut })
        Text('搜索')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor(this.getTheme().primaryColor)
          .borderRadius(12)
      }
      .layoutWeight(1)
      .height(36)
      .padding({ left: 10, right: 4 })
      .backgroundColor('#FFFFFF')
      .borderRadius(18)
      .onClick((): void => {
        this.navigateToSearch(this.getCurrentHotKeyword());
      })

      // Quick Coupon Center Icon
      Column({ space: 1 }) {
        Image(resolveMedia('ic_coupon'))
          .width(20)
          .height(20)
          .fillColor(this.getTheme().headerTextColor)
        Text('领券')
          .fontSize(9)
          .fontColor(this.getTheme().headerTextColor)
      }
      .width(34)
      .alignItems(HorizontalAlign.Center)
      .onClick((): void => {
        this.navigateToCouponCenter();
      })
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING, top: 6, bottom: 10 })
    .backgroundColor(this.getTheme().headerBgColor)
  }

  @Builder
  buildCategoryTabBar(title: string, index: number) {
    Column({ space: 4 }) {
      Text(title)
        .fontSize(this.currentTabIndex === index ? 16 : 14)
        .fontWeight(this.currentTabIndex === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentTabIndex === index ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
        .animation({ duration: 180, curve: Curve.EaseOut })

      Row()
        .width(this.currentTabIndex === index ? 20 : 0)
        .height(3)
        .borderRadius(2)
        .backgroundColor(this.getTheme().primaryColor)
        .animation({ duration: 200, curve: Curve.EaseOut })
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .padding({ left: 12, right: 12, top: 8, bottom: 6 })
    .height(44)
  }

  build() {
    Navigation() {
      Column() {
        this.buildTopHeaderStrip()

        Tabs({ barPosition: BarPosition.Start, index: this.currentTabIndex, controller: this.tabsController }) {
          // Dedicated TabContent for 精选 (PDF §2.4.1)
          TabContent() {
            GoodsListComponent({
              category: GoodsCategory.FEATURED,
              sortType: this.tabSortTypes[0],
              onlySelfOperated: this.tabSelfOperated[0],
              isTwoColumn: this.tabTwoColumn[0],
              showFeaturedHeader: true,
              categoryMeta: getCategoryMeta(GoodsCategory.FEATURED),
              onBannerClick: (banner: BannerItem): void => {
                this.handleBannerClick(banner);
              },
              onQuickAction: (action: QuickActionItem): void => {
                this.handleQuickAction(action);
              },
              onToggleSort: (sort: SortType): void => {
                this.updateTabSort(0, sort);
              },
              onToggleSelfOperated: (): void => {
                this.toggleTabSelfOperated(0);
              },
              onToggleLayout: (): void => {
                this.toggleTabLayout(0);
              }
            })
          }
          .tabBar(this.buildCategoryTabBar(GoodsCategory.FEATURED, 0))

          // ForEach generating the remaining 7 categories (PDF §2.4.1)
          ForEach(CommonConstants.SUB_CATEGORY_LIST, (category: GoodsCategory, idx: number) => {
            TabContent() {
              GoodsListComponent({
                category: category,
                sortType: this.tabSortTypes[idx + 1],
                onlySelfOperated: this.tabSelfOperated[idx + 1],
                isTwoColumn: this.tabTwoColumn[idx + 1],
                showFeaturedHeader: false,
                categoryMeta: getCategoryMeta(category),
                onToggleSort: (sort: SortType): void => {
                  this.updateTabSort(idx + 1, sort);
                },
                onToggleSelfOperated: (): void => {
                  this.toggleTabSelfOperated(idx + 1);
                },
                onToggleLayout: (): void => {
                  this.toggleTabLayout(idx + 1);
                }
              })
            }
            .tabBar(this.buildCategoryTabBar(category, idx + 1))
          }, (category: GoodsCategory): string => category)
        }
        .barMode(BarMode.Scrollable)
        .barHeight(44)
        .barBackgroundColor(CommonConstants.CARD_BG_COLOR)
        .animationDuration(260)
        .onAnimationStart((index: number, targetIndex: number, _event: TabsAnimationEvent): void => {
          if (index !== targetIndex) {
            this.currentTabIndex = targetIndex;
          }
        })
        .onChange((index: number): void => {
          this.currentTabIndex = index;
        })
        .layoutWeight(1)
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)
    }
    // 顶部标题由自绘的 buildTopHeaderStrip（城市 / 热搜 / 领券）承担，
    // 关掉 Navigation 自带标题栏，避免「商城」标题与自绘头部叠成两层占屏
    .hideTitleBar(true)
    .hideToolBar(true)
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(this.getTheme().headerBgColor)
  }
}
