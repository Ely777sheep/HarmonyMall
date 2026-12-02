import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  AccountRouteParams,
  ActivityMode,
  ActivityRouteParams,
  AddressRouteParams,
  FootprintItem,
  GoodsCategory,
  GoodsDetailRouteParams,
  GoodsItem,
  OrderItem,
  OrderListRouteParams,
  OrderStatus,
  SortType,
  ThemeId,
  ThemePalette,
  UserProfile
} from '../model/MallModels';
import { CommonConstants, formatPrice, RouteUrls, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { createDefaultUserProfile } from '../viewmodel/InitialData';
import { Logger } from '../utils/Logger';

const TAG: string = 'MineComponent';

interface OrderShortcutItem {
  label: string;
  iconName: string;
  status: OrderStatus;
  tabIndex: number;
}

interface ServiceGridItem {
  id: string;
  title: string;
  iconName: string;
  tintColor: string;
  bgColor: string;
  routeUrl: string;
}

const ORDER_SHORTCUTS: OrderShortcutItem[] = [
  { label: '待付款', iconName: 'ic_coupon', status: OrderStatus.PENDING_PAY, tabIndex: 1 },
  { label: '待发货', iconName: 'ic_gift', status: OrderStatus.PENDING_SHIP, tabIndex: 2 },
  { label: '待收货', iconName: 'ic_truck', status: OrderStatus.PENDING_RECEIVE, tabIndex: 3 },
  { label: '待评价', iconName: 'ic_star', status: OrderStatus.PENDING_REVIEW, tabIndex: 4 },
  { label: '售后', iconName: 'ic_service', status: OrderStatus.AFTER_SALE, tabIndex: 5 }
];

const SERVICE_ROW_ONE: ServiceGridItem[] = [
  {
    id: 'srv_address',
    title: '收货地址',
    iconName: 'ic_location',
    tintColor: '#0A59F7',
    bgColor: '#EBF3FF',
    routeUrl: RouteUrls.ADDRESS_MANAGE
  },
  {
    id: 'srv_coupon',
    title: '领券中心',
    iconName: 'ic_coupon',
    tintColor: '#E53935',
    bgColor: '#FFEBEE',
    routeUrl: RouteUrls.COUPON_CENTER
  },
  {
    id: 'srv_fav',
    title: '我的收藏',
    iconName: 'ic_heart_fill',
    tintColor: '#EC4899',
    bgColor: '#FDF2F8',
    routeUrl: RouteUrls.FAVORITES
  },
  {
    id: 'srv_footprint',
    title: '浏览足迹',
    iconName: 'ic_list',
    tintColor: '#F79009',
    bgColor: '#FEF6E7',
    routeUrl: RouteUrls.FOOTPRINTS
  }
];

const SERVICE_ROW_TWO: ServiceGridItem[] = [
  {
    id: 'srv_points',
    title: '积分商城',
    iconName: 'ic_gift',
    tintColor: '#9333EA',
    bgColor: '#F5EEFF',
    routeUrl: RouteUrls.ACTIVITY
  },
  {
    id: 'srv_theme',
    title: '主题换肤',
    iconName: 'ic_theme',
    tintColor: '#0F8B5F',
    bgColor: '#E6F6EF',
    routeUrl: RouteUrls.SETTINGS
  },
  {
    id: 'srv_security',
    title: '安全设置',
    iconName: 'ic_shield',
    tintColor: '#2563EB',
    bgColor: '#EFF6FF',
    routeUrl: RouteUrls.SETTINGS
  },
  {
    id: 'srv_account',
    title: '切换账号',
    iconName: 'ic_mine',
    tintColor: '#C99A49',
    bgColor: '#FAF3E4',
    routeUrl: RouteUrls.ACCOUNT
  }
];

const RECHARGE_AMOUNTS: number[] = [100, 500, 1000, 5000];

@Component
export struct MineComponent {
  onSwitchHomeTab: () => void = () => {};

  @StorageProp(StorageKeys.USER_PROFILE) userProfile: UserProfile = createDefaultUserProfile();
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.ORDERS) orders: OrderItem[] = [];
  @StorageProp(StorageKeys.FAVORITE_IDS) favoriteIds: string[] = [];
  @StorageProp(StorageKeys.CLAIMED_COUPON_IDS) claimedCouponIds: string[] = [];
  @StorageProp(StorageKeys.USED_COUPON_IDS) usedCouponIds: string[] = [];
  @StorageProp(StorageKeys.FOOTPRINTS) footprints: FootprintItem[] = [];

  @State showRechargeModal: boolean = false;
  @State selectedRechargeAmount: number = 500;
  @State recommendedGoods: GoodsItem[] = [];

  aboutToAppear(): void {
    const featured: GoodsItem[] = MallStore.queryGoods(
      GoodsCategory.FEATURED,
      '',
      SortType.DEFAULT,
      false,
      0,
      0
    );
    this.recommendedGoods = featured.slice(0, 4);
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getTodayDateString(): string {
    const now: Date = new Date();
    const y: number = now.getFullYear();
    const m: number = now.getMonth() + 1;
    const d: number = now.getDate();
    const mm: string = m < 10 ? `0${m}` : `${m}`;
    const dd: string = d < 10 ? `0${d}` : `${d}`;
    return `${y}-${mm}-${dd}`;
  }

  private hasCheckedInToday(): boolean {
    return this.userProfile.lastCheckInDate === this.getTodayDateString();
  }

  private getUnusedCouponCount(): number {
    let count: number = 0;
    for (let i: number = 0; i < this.claimedCouponIds.length; i++) {
      const id: string = this.claimedCouponIds[i];
      if (this.usedCouponIds.indexOf(id) < 0) {
        count += 1;
      }
    }
    return count;
  }

  private countOrdersByStatus(status: OrderStatus): number {
    let count: number = 0;
    for (let i: number = 0; i < this.orders.length; i++) {
      if (this.orders[i].status === status) {
        count += 1;
      }
    }
    return count;
  }

  private pushRoute(url: string): void {
    router.pushUrl({ url: url }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to push route ${url}: ${err.message}`);
    });
  }

  private openAccountPage(mode: string): void {
    const params: AccountRouteParams = { initialMode: mode };
    router.pushUrl({ url: RouteUrls.ACCOUNT, params: params }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open AccountPage: ${err.message}`);
    });
  }

  private openPointsMall(): void {
    const params: ActivityRouteParams = {
      mode: ActivityMode.POINTS_MALL,
      title: '积分商城'
    };
    router.pushUrl({ url: RouteUrls.ACTIVITY, params: params }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open Points Mall: ${err.message}`);
    });
  }

  private openOrderList(tabIndex: number): void {
    const params: OrderListRouteParams = { initialTabIndex: tabIndex };
    router.pushUrl({ url: RouteUrls.ORDER_LIST, params: params }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open OrderListPage: ${err.message}`);
    });
  }

  private openGoodsDetail(goodsId: string): void {
    const params: GoodsDetailRouteParams = { goodsId: goodsId };
    router.pushUrl({ url: RouteUrls.GOODS_DETAIL, params: params }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open GoodsDetailPage: ${err.message}`);
    });
  }

  private handleServiceClick(item: ServiceGridItem): void {
    if (item.id === 'srv_address') {
      const params: AddressRouteParams = { selectMode: false };
      router.pushUrl({ url: RouteUrls.ADDRESS_MANAGE, params: params }).catch((err: BusinessError): void => {
        Logger.error(TAG, `Failed to open AddressManagePage: ${err.message}`);
      });
      return;
    }
    if (item.id === 'srv_points') {
      this.openPointsMall();
      return;
    }
    if (item.id === 'srv_account') {
      this.openAccountPage(this.userProfile.isLoggedIn ? 'profile' : 'login');
      return;
    }
    this.pushRoute(item.routeUrl);
  }

  private handleDailyCheckIn(): void {
    if (!this.userProfile.isLoggedIn) {
      promptAction.showToast({ message: '请先登录后参与每日签到', duration: 1800 });
      this.openAccountPage('login');
      return;
    }
    const success: boolean = MallStore.performDailyCheckIn();
    if (success) {
      promptAction.showToast({
        message: `签到成功！获得 +${CommonConstants.DAILY_CHECKIN_POINTS} 会员积分`,
        duration: 2000
      });
    } else {
      promptAction.showToast({
        message: `今日已完成签到，已连续签到 ${this.userProfile.checkInStreak} 天`,
        duration: 1800
      });
    }
  }

  private handleRechargeConfirm(): void {
    MallStore.rechargeBalance(this.selectedRechargeAmount);
    this.showRechargeModal = false;
    promptAction.showToast({
      message: `充值成功，账户余额 +¥${this.selectedRechargeAmount}`,
      duration: 2000
    });
  }

  @Builder
  buildVipHeader() {
    Column() {
      // Top toolbar row
      Row() {
        Text('个人中心')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getTheme().headerTextColor)

        Blank()

        Row() {
          Image(resolveMedia('ic_settings'))
            .width(20)
            .height(20)
            .fillColor(this.getTheme().headerTextColor)
          Text('设置')
            .fontSize(12)
            .fontColor(this.getTheme().headerTextColor)
            .margin({ left: 4 })
        }
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor('#24FFFFFF')
        .borderRadius(16)
        .onClick((): void => {
          this.pushRoute(RouteUrls.SETTINGS);
        })
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ bottom: 16 })

      // User identity row
      Row() {
        Image(resolveMedia('avatar_default'))
          .width(62)
          .height(62)
          .borderRadius(31)
          .border({ width: 2, color: '#80FFFFFF' })
          .objectFit(ImageFit.Cover)

        Column({ space: 4 }) {
          Row({ space: 8 }) {
            Text(this.userProfile.isLoggedIn ? this.userProfile.nickname : '点击登录 / 注册')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getTheme().headerTextColor)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })

            if (this.userProfile.isLoggedIn) {
              Text(this.userProfile.vipLevel)
                .fontSize(10)
                .fontWeight(FontWeight.Medium)
                .fontColor('#3D2600')
                .backgroundColor('#F8DCA0')
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .borderRadius(10)
            }
          }

          if (this.userProfile.isLoggedIn) {
            Text(`@${this.userProfile.username}`)
              .fontSize(12)
              .fontColor(this.getTheme().headerTextColor)
              .opacity(0.85)
          }

          Text(this.userProfile.isLoggedIn ? this.userProfile.signature : '登录同步购物车、优惠券与会员积分')
            .fontSize(12)
            .fontColor(this.getTheme().headerTextColor)
            .opacity(0.9)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 12 })

        Text('›')
          .fontSize(22)
          .fontColor(this.getTheme().headerTextColor)
          .opacity(0.8)
      }
      .width(CommonConstants.FULL_PERCENT)
      .onClick((): void => {
        this.openAccountPage(this.userProfile.isLoggedIn ? 'profile' : 'login');
      })

      // VIP Check-in bar
      Row() {
        Row({ space: 6 }) {
          Image(resolveMedia('ic_star'))
            .width(16)
            .height(16)
            .fillColor('#F8DCA0')
          Text(this.userProfile.isLoggedIn ? `${this.userProfile.vipLevel} · 尊享全场包邮与积分礼遇` : '开通会员享专属优惠与签到积分')
            .fontSize(12)
            .fontColor('#F8DCA0')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .layoutWeight(1)

        Text(this.hasCheckedInToday()
          ? `已签到 · 连续${this.userProfile.checkInStreak}天`
          : `每日签到 +${CommonConstants.DAILY_CHECKIN_POINTS}积分`)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.hasCheckedInToday() ? '#FFFFFF' : '#3D2600')
          .backgroundColor(this.hasCheckedInToday() ? '#33FFFFFF' : '#F8DCA0')
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .borderRadius(14)
          .onClick((): void => {
            this.handleDailyCheckIn();
          })
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ top: 16 })
      .padding({ left: 12, right: 10, top: 8, bottom: 8 })
      .backgroundColor('#2B000000')
      .borderRadius(10)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: 16, right: 16, top: 16, bottom: 26 })
    .linearGradient({
      direction: GradientDirection.RightBottom,
      colors: [[this.getTheme().headerBgColor, 0.0], [this.getTheme().primaryDarkColor, 1.0]]
    })
  }

  @Builder
  buildAssetDashboard() {
    Row() {
      // 积分
      Column({ space: 4 }) {
        Text(`${this.userProfile.points}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Text('积分')
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
      }
      .layoutWeight(1)
      .onClick((): void => {
        this.openPointsMall();
      })

      // 余额
      Column({ space: 4 }) {
        Text(`¥${formatPrice(this.userProfile.balance)}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getTheme().priceColor)
        Row({ space: 2 }) {
          Text('余额')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Text('充值')
            .fontSize(9)
            .fontColor(this.getTheme().primaryColor)
            .backgroundColor(this.getTheme().primaryLightColor)
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .borderRadius(6)
        }
      }
      .layoutWeight(1)
      .onClick((): void => {
        this.showRechargeModal = true;
      })

      // 优惠券
      Column({ space: 4 }) {
        Text(`${this.getUnusedCouponCount()}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Text('优惠券')
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
      }
      .layoutWeight(1)
      .onClick((): void => {
        this.pushRoute(RouteUrls.COUPON_CENTER);
      })

      // 收藏
      Column({ space: 4 }) {
        Text(`${this.favoriteIds.length}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Text('收藏')
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
      }
      .layoutWeight(1)
      .onClick((): void => {
        this.pushRoute(RouteUrls.FAVORITES);
      })
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ top: 14, bottom: 14, left: 8, right: 8 })
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .shadow({ radius: 10, color: '#12000000', offsetX: 0, offsetY: 3 })
  }

  @Builder
  buildOrdersCard() {
    Column() {
      Row() {
        Text('我的订单')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Blank()
        Row({ space: 2 }) {
          Text('全部订单')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Text('›')
            .fontSize(15)
            .fontColor(CommonConstants.TEXT_MUTED)
        }
        .onClick((): void => {
          this.openOrderList(0);
        })
      }
      .width(CommonConstants.FULL_PERCENT)
      .margin({ bottom: 14 })

      Row() {
        ForEach(ORDER_SHORTCUTS, (shortcut: OrderShortcutItem) => {
          Column({ space: 6 }) {
            Stack({ alignContent: Alignment.TopEnd }) {
              Column() {
                Image(resolveMedia(shortcut.iconName))
                  .width(24)
                  .height(24)
                  .fillColor(this.getTheme().primaryColor)
              }
              .width(38)
              .height(38)
              .justifyContent(FlexAlign.Center)
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(19)

              if (this.countOrdersByStatus(shortcut.status) > 0) {
                Text(`${this.countOrdersByStatus(shortcut.status)}`)
                  .fontSize(10)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .backgroundColor(this.getTheme().badgeBgColor)
                  .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                  .borderRadius(8)
                  .constraintSize({ minWidth: 16 })
                  .textAlign(TextAlign.Center)
                  .offset({ x: 5, y: -4 })
              }
            }

            Text(shortcut.label)
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_PRIMARY)
          }
          .layoutWeight(1)
          .onClick((): void => {
            this.openOrderList(shortcut.tabIndex);
          })
        }, (shortcut: OrderShortcutItem): string => `${shortcut.label}_${this.countOrdersByStatus(shortcut.status)}`)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildServiceItem(item: ServiceGridItem) {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column() {
          Image(resolveMedia(item.iconName))
            .width(22)
            .height(22)
            .fillColor(item.tintColor)
        }
        .width(42)
        .height(42)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(item.bgColor)
        .borderRadius(12)

        if (item.id === 'srv_footprint' && this.footprints.length > 0) {
          Text(`${this.footprints.length}`)
            .fontSize(9)
            .fontColor('#FFFFFF')
            .backgroundColor('#F79009')
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .borderRadius(8)
            .offset({ x: 4, y: -4 })
        }
      }

      Text(item.title)
        .fontSize(12)
        .fontColor(CommonConstants.TEXT_PRIMARY)
        .maxLines(1)
    }
    .layoutWeight(1)
    .onClick((): void => {
      this.handleServiceClick(item);
    })
  }

  @Builder
  buildServicesCard() {
    Column({ space: 14 }) {
      Row() {
        Text('常用服务')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Blank()
        Text('一站式会员工具')
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_MUTED)
      }
      .width(CommonConstants.FULL_PERCENT)

      Row() {
        ForEach(SERVICE_ROW_ONE, (item: ServiceGridItem) => {
          this.buildServiceItem(item)
        }, (item: ServiceGridItem): string => item.id)
      }
      .width(CommonConstants.FULL_PERCENT)

      Row() {
        ForEach(SERVICE_ROW_TWO, (item: ServiceGridItem) => {
          this.buildServiceItem(item)
        }, (item: ServiceGridItem): string => item.id)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  @Builder
  buildRecommendedSection() {
    Column({ space: 10 }) {
      Row() {
        Row({ space: 6 }) {
          Image(resolveMedia('ic_flash'))
            .width(16)
            .height(16)
            .fillColor(this.getTheme().primaryColor)
          Text('为你推荐')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
        }

        Blank()

        Text('去首页逛逛 ›')
          .fontSize(12)
          .fontColor(this.getTheme().primaryColor)
          .onClick((): void => {
            this.onSwitchHomeTab();
          })
      }
      .width(CommonConstants.FULL_PERCENT)

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(this.recommendedGoods, (goods: GoodsItem) => {
          Column() {
            Image(resolveMedia(goods.imageName))
              .width(CommonConstants.FULL_PERCENT)
              .height(136)
              .objectFit(ImageFit.Cover)
              .borderRadius({ topLeft: 10, topRight: 10 })

            Column({ space: 6 }) {
              Text(goods.title)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .height(36)

              Row({ space: 4 }) {
                if (goods.isSelfOperated) {
                  Text('自营')
                    .fontSize(10)
                    .fontColor('#FFFFFF')
                    .backgroundColor(this.getTheme().primaryColor)
                    .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                    .borderRadius(4)
                }
                Text(`${goods.positiveRate}%好评`)
                  .fontSize(10)
                  .fontColor(CommonConstants.TEXT_MUTED)
              }

              Row() {
                Text(`¥${formatPrice(goods.price)}`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.getTheme().priceColor)
                Blank()
                Text(`已售${goods.salesCount > 9999 ? '1万+' : goods.salesCount.toString()}`)
                  .fontSize(10)
                  .fontColor(CommonConstants.TEXT_MUTED)
              }
              .width(CommonConstants.FULL_PERCENT)
            }
            .padding(10)
            .alignItems(HorizontalAlign.Start)
            .width(CommonConstants.FULL_PERCENT)
          }
          .width('48.5%')
          .margin({ bottom: 10 })
          .backgroundColor(CommonConstants.CARD_BG_COLOR)
          .borderRadius(10)
          .onClick((): void => {
            this.openGoodsDetail(goods.id);
          })
        }, (goods: GoodsItem): string => goods.id)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildRechargeModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showRechargeModal = false;
        })

      Column({ space: 16 }) {
        Row() {
          Text('账户余额快捷充值')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
          Blank()
          Text('✕')
            .fontSize(16)
            .fontColor(CommonConstants.TEXT_MUTED)
            .padding(4)
            .onClick((): void => {
              this.showRechargeModal = false;
            })
        }
        .width(CommonConstants.FULL_PERCENT)

        Row() {
          Text('当前可用余额')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(`¥${this.userProfile.balance.toFixed(2)}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTheme().priceColor)
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding(12)
        .backgroundColor(CommonConstants.PAGE_BG_COLOR)
        .borderRadius(8)

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(RECHARGE_AMOUNTS, (amount: number) => {
            Column({ space: 2 }) {
              Text(`+¥${amount}`)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.selectedRechargeAmount === amount ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY)
              Text('即时到账')
                .fontSize(10)
                .fontColor(this.selectedRechargeAmount === amount ? this.getTheme().primaryColor : CommonConstants.TEXT_MUTED)
            }
            .width('48%')
            .padding({ top: 12, bottom: 12 })
            .margin({ bottom: 10 })
            .backgroundColor(this.selectedRechargeAmount === amount ? this.getTheme().primaryLightColor : CommonConstants.PAGE_BG_COLOR)
            .border({
              width: 1.5,
              color: this.selectedRechargeAmount === amount ? this.getTheme().primaryColor : CommonConstants.DIVIDER_COLOR
            })
            .borderRadius(10)
            .onClick((): void => {
              this.selectedRechargeAmount = amount;
            })
          }, (amount: number): string => amount.toString())
        }
        .width(CommonConstants.FULL_PERCENT)

        Row({ space: 10 }) {
          Button('取消')
            .layoutWeight(1)
            .height(42)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(21)
            .onClick((): void => {
              this.showRechargeModal = false;
            })

          Button(`立即充值 ¥${this.selectedRechargeAmount}`)
            .layoutWeight(2)
            .height(42)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius(21)
            .onClick((): void => {
              this.handleRechargeConfirm();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width('88%')
      .padding(18)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Scroll() {
        Column() {
          this.buildVipHeader()

          Column({ space: 12 }) {
            this.buildAssetDashboard()
            this.buildOrdersCard()
            this.buildServicesCard()
            this.buildRecommendedSection()
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 12, right: 12, bottom: 20 })
          .margin({ top: -14 })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      if (this.showRechargeModal) {
        this.buildRechargeModal()
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
