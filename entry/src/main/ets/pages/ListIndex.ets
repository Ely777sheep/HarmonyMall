import { ThemeId, ThemePalette } from '../model/MallModels';
import { CommonConstants, resolveMedia, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { TabBarsComponent } from '../view/TabBarsComponent';
import { CategoryComponent } from '../view/CategoryComponent';
import { CartComponent } from '../view/CartComponent';
import { MineComponent } from '../view/MineComponent';

interface BottomTabMeta {
  index: number;
  label: string;
  iconName: string;
}

const BOTTOM_TABS: BottomTabMeta[] = [
  { index: 0, label: '商城首页', iconName: 'ic_home' },
  { index: 1, label: '全部分类', iconName: 'ic_category' },
  { index: 2, label: '购物车', iconName: 'ic_cart' },
  { index: 3, label: '个人中心', iconName: 'ic_mine' }
];

@Entry
@Component
struct ListIndex {
  @StorageLink(StorageKeys.MAIN_TAB_INDEX) @Watch('onMainTabChanged') mainTabIndex: number = 0;
  @StorageProp(StorageKeys.CART_TOTAL_COUNT) cartTotalCount: number = 0;
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;

  @State activeIconScale: number = 1.0;

  private tabsController: TabsController = new TabsController();
  private bounceTimerId: number = -1;
  /** true 表示本次 mainTabIndex 变化来自 Tabs 自身回调，无需再回灌 controller（防循环） */
  private tabChangeFromUi: boolean = false;

  aboutToDisappear(): void {
    if (this.bounceTimerId !== -1) {
      clearTimeout(this.bounceTimerId);
      this.bounceTimerId = -1;
    }
  }

  onMainTabChanged(): void {
    // 外部（AppStorage）改了下标时才驱动 Tabs；Tabs 自己回调引起的变更直接跳过
    if (this.tabChangeFromUi) {
      return;
    }
    const safeIndex: number = Math.max(0, Math.min(3, this.mainTabIndex));
    this.tabsController.changeIndex(safeIndex);
  }

  private switchToTab(targetIndex: number): void {
    const safeIndex: number = Math.max(0, Math.min(3, targetIndex));
    if (this.mainTabIndex !== safeIndex) {
      this.mainTabIndex = safeIndex;
    } else {
      this.tabsController.changeIndex(safeIndex);
      this.triggerIconBounce();
    }
  }

  private triggerIconBounce(): void {
    if (this.bounceTimerId !== -1) {
      clearTimeout(this.bounceTimerId);
      this.bounceTimerId = -1;
    }
    animateTo({ duration: 120, curve: Curve.EaseOut }, (): void => {
      this.activeIconScale = 1.18;
    });
    this.bounceTimerId = setTimeout((): void => {
      animateTo({ duration: 180, curve: Curve.FastOutSlowIn }, (): void => {
        this.activeIconScale = 1.0;
      });
      this.bounceTimerId = -1;
    }, 120);
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private formatBadgeCount(): string {
    if (this.cartTotalCount > 99) {
      return '99+';
    }
    return `${this.cartTotalCount}`;
  }

  @Builder
  buildBottomTabItem(tab: BottomTabMeta) {
    Column({ space: 3 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column() {
          Image(resolveMedia(tab.iconName))
            .width(23)
            .height(23)
            .fillColor(this.mainTabIndex === tab.index ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
            .scale({
              x: this.mainTabIndex === tab.index ? this.activeIconScale : 1.0,
              y: this.mainTabIndex === tab.index ? this.activeIconScale : 1.0
            })
        }
        .width(36)
        .height(26)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)

        if (tab.index === 2 && this.cartTotalCount > 0) {
          Text(this.formatBadgeCount())
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .textAlign(TextAlign.Center)
            .constraintSize({ minWidth: 16 })
            .height(16)
            .padding({ left: 4, right: 4 })
            .backgroundColor(this.getTheme().badgeBgColor)
            .borderRadius(8)
            .border({ width: 1, color: '#FFFFFF' })
            .offset({ x: 4, y: -3 })
        }
      }
      .width(38)
      .height(26)

      Text(tab.label)
        .fontSize(10)
        .fontWeight(this.mainTabIndex === tab.index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.mainTabIndex === tab.index ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.TAB_BAR_HEIGHT)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
  }

  build() {
    Column() {
      Tabs({
        barPosition: BarPosition.End,
        index: this.mainTabIndex,
        controller: this.tabsController
      }) {
        TabContent() {
          TabBarsComponent()
        }
        .tabBar(this.buildBottomTabItem(BOTTOM_TABS[0]))

        TabContent() {
          CategoryComponent()
        }
        .tabBar(this.buildBottomTabItem(BOTTOM_TABS[1]))

        TabContent() {
          CartComponent({
            showBackHeader: false,
            onGoShopping: (): void => {
              this.switchToTab(0);
            }
          })
        }
        .tabBar(this.buildBottomTabItem(BOTTOM_TABS[2]))

        TabContent() {
          MineComponent({
            onSwitchHomeTab: (): void => {
              this.switchToTab(0);
            }
          })
        }
        .tabBar(this.buildBottomTabItem(BOTTOM_TABS[3]))
      }
      .barMode(BarMode.Fixed)
      .barHeight(CommonConstants.TAB_BAR_HEIGHT)
      .barBackgroundColor(CommonConstants.CARD_BG_COLOR)
      .scrollable(false)
      .animationDuration(240)
      .divider({
        strokeWidth: 1,
        color: CommonConstants.DIVIDER_COLOR
      })
      .onAnimationStart((index: number, targetIndex: number, _event: TabsAnimationEvent): void => {
        if (index !== targetIndex) {
          this.tabChangeFromUi = true;
          this.mainTabIndex = targetIndex;
          this.tabChangeFromUi = false;
        }
      })
      .onChange((index: number): void => {
        if (this.mainTabIndex !== index) {
          this.tabChangeFromUi = true;
          this.mainTabIndex = index;
          this.tabChangeFromUi = false;
        }
        this.triggerIconBounce();
      })
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }
}
