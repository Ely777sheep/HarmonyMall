import { router, promptAction } from '@kit.ArkUI';
import {
  CouponItem,
  ThemeId,
  ThemePalette,
  UserProfile
} from '../model/MallModels';
import { CommonConstants, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { createDefaultUserProfile } from '../viewmodel/InitialData';

interface CouponTabMeta {
  index: number;
  label: string;
}

const COUPON_TABS: CouponTabMeta[] = [
  { index: 0, label: '领券中心' },
  { index: 1, label: '我的优惠券' },
  { index: 2, label: '已使用' }
];

@Entry
@Component
struct CouponCenterPage {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.USER_PROFILE) userProfile: UserProfile = createDefaultUserProfile();
  @StorageProp(StorageKeys.CLAIMED_COUPON_IDS) claimedCouponIds: string[] = [];
  @StorageProp(StorageKeys.USED_COUPON_IDS) usedCouponIds: string[] = [];

  @State currentTabIndex: number = 0;
  @State allCoupons: CouponItem[] = [];

  aboutToAppear(): void {
    this.allCoupons = MallStore.getAllCoupons();
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private isClaimed(couponId: string): boolean {
    return this.claimedCouponIds.indexOf(couponId) >= 0;
  }

  private isUsed(couponId: string): boolean {
    return this.usedCouponIds.indexOf(couponId) >= 0;
  }

  private isExpired(coupon: CouponItem): boolean {
    return MallStore.isCouponExpired(coupon);
  }

  private getDisplayedCoupons(): CouponItem[] {
    const result: CouponItem[] = [];
    for (let i: number = 0; i < this.allCoupons.length; i++) {
      const cp: CouponItem = this.allCoupons[i];
      const claimed: boolean = this.isClaimed(cp.id);
      const used: boolean = this.isUsed(cp.id);
      if (this.currentTabIndex === 0) {
        result.push(cp);
      } else if (this.currentTabIndex === 1) {
        // 已领取且未使用、且未过期才算「可用券」
        if (claimed && !used && !this.isExpired(cp)) {
          result.push(cp);
        }
      } else {
        if (used) {
          result.push(cp);
        }
      }
    }
    return result;
  }

  private getTabCount(tabIndex: number): number {
    if (tabIndex === 0) {
      return this.allCoupons.length;
    }
    let count: number = 0;
    for (let i: number = 0; i < this.allCoupons.length; i++) {
      const cp: CouponItem = this.allCoupons[i];
      const claimed: boolean = this.isClaimed(cp.id);
      const used: boolean = this.isUsed(cp.id);
      if (tabIndex === 1 && claimed && !used && !this.isExpired(cp)) {
        count += 1;
      } else if (tabIndex === 2 && used) {
        count += 1;
      }
    }
    return count;
  }

  private handleClaimCoupon(coupon: CouponItem): void {
    const ok: boolean = MallStore.claimCoupon(coupon.id);
    if (ok) {
      promptAction.showToast({
        message: `领取成功！「${coupon.title}」已放入我的优惠券`,
        duration: 1800
      });
    } else {
      promptAction.showToast({ message: '您已领取过该优惠券', duration: 1500 });
    }
  }

  private handleRedeemCoupon(coupon: CouponItem): void {
    if (this.userProfile.points < coupon.pointsCost) {
      promptAction.showToast({
        message: `积分不足（需要 ${coupon.pointsCost} 积分，当前 ${this.userProfile.points} 积分）`,
        duration: 2000
      });
      return;
    }
    const ok: boolean = MallStore.redeemCouponWithPoints(coupon.id);
    if (ok) {
      promptAction.showToast({
        message: `兑换成功！已消耗 ${coupon.pointsCost} 积分`,
        duration: 1800
      });
    } else {
      promptAction.showToast({ message: '该优惠券已兑换或暂不可用', duration: 1600 });
    }
  }

  private handleUseCoupon(): void {
    AppStorage.setOrCreate<number>(StorageKeys.MAIN_TAB_INDEX, 0);
    router.back();
  }

  @Builder
  buildHeader() {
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

      Text('领券中心')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 8 })

      Blank()

      Row({ space: 4 }) {
        Image(resolveMedia('ic_star'))
          .width(14)
          .height(14)
          .fillColor('#F8DCA0')
        Text(`当前积分 ${this.userProfile.points}`)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
      }
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .backgroundColor('#28000000')
      .borderRadius(14)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 10, right: 14 })
    .backgroundColor(this.getTheme().headerBgColor)
  }

  @Builder
  buildTabBar() {
    Row() {
      ForEach(COUPON_TABS, (tab: CouponTabMeta) => {
        Column({ space: 6 }) {
          Row({ space: 4 }) {
            Text(tab.label)
              .fontSize(14)
              .fontWeight(this.currentTabIndex === tab.index ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.currentTabIndex === tab.index ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
            Text(`(${this.getTabCount(tab.index)})`)
              .fontSize(11)
              .fontColor(this.currentTabIndex === tab.index ? this.getTheme().primaryColor : CommonConstants.TEXT_MUTED)
          }

          Row()
            .width(32)
            .height(3)
            .borderRadius(2)
            .backgroundColor(this.currentTabIndex === tab.index ? this.getTheme().primaryColor : Color.Transparent)
        }
        .layoutWeight(1)
        .padding({ top: 12, bottom: 6 })
        .onClick((): void => {
          this.currentTabIndex = tab.index;
        })
      }, (tab: CouponTabMeta): string => tab.index.toString())
    }
    .width(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .border({ width: { bottom: 1 }, color: CommonConstants.DIVIDER_COLOR })
  }

  @Builder
  buildCouponTicket(coupon: CouponItem) {
    Row() {
      // Left value block
      Column({ space: 4 }) {
        Row({ space: 2 }) {
          Text('¥')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .margin({ bottom: 2 })
          Text(`${coupon.discountAmount}`)
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
        }
        .alignItems(VerticalAlign.Bottom)

        Text(coupon.minSpend > 0 ? `满¥${coupon.minSpend}可用` : '无门槛立减')
          .fontSize(11)
          .fontColor('#FFFFFF')
          .opacity(0.92)

        if (coupon.pointsCost > 0) {
          Text(`${coupon.pointsCost}积分专享`)
            .fontSize(9)
            .fontColor('#3D2600')
            .backgroundColor('#F8DCA0')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(8)
            .margin({ top: 2 })
        }
      }
      .width(112)
      .height(114)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor(this.isUsed(coupon.id) || this.isExpired(coupon) ? '#98A2B3' : (coupon.pointsCost > 0 ? '#23262F' : this.getTheme().primaryColor))
      .borderRadius({ topLeft: 12, bottomLeft: 12 })

      // Right details block
      Column({ space: 6 }) {
        Row({ space: 6 }) {
          Text(coupon.categoryLimit)
            .fontSize(10)
            .fontColor(this.isUsed(coupon.id) ? CommonConstants.TEXT_MUTED : this.getTheme().primaryColor)
            .backgroundColor(this.isUsed(coupon.id) ? CommonConstants.PAGE_BG_COLOR : this.getTheme().primaryLightColor)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(6)

          Text(coupon.title)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.isUsed(coupon.id) ? CommonConstants.TEXT_MUTED : CommonConstants.TEXT_PRIMARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width(CommonConstants.FULL_PERCENT)

        Text(coupon.subtitle)
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width(CommonConstants.FULL_PERCENT)

        Blank()

        Row() {
          Text(`有效期至 ${coupon.expireDate}`)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_MUTED)

          Blank()

          if (this.isUsed(coupon.id)) {
            Text('已使用')
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_MUTED)
              .backgroundColor(CommonConstants.PAGE_BG_COLOR)
              .padding({ left: 12, right: 12, top: 5, bottom: 5 })
              .borderRadius(14)
          } else if (this.isExpired(coupon)) {
            Text('已过期')
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_MUTED)
              .backgroundColor(CommonConstants.PAGE_BG_COLOR)
              .padding({ left: 12, right: 12, top: 5, bottom: 5 })
              .borderRadius(14)
          } else if (this.isClaimed(coupon.id)) {
            Row({ space: 6 }) {
              if (this.currentTabIndex === 0) {
                Text('已领取')
                  .fontSize(11)
                  .fontColor(CommonConstants.SUCCESS_COLOR)
              }
              Button('去使用')
                .height(28)
                .fontSize(12)
                .fontColor(this.getTheme().primaryColor)
                .backgroundColor(this.getTheme().primaryLightColor)
                .border({ width: 1, color: this.getTheme().primaryColor })
                .borderRadius(14)
                .padding({ left: 12, right: 12 })
                .onClick((): void => {
                  this.handleUseCoupon();
                })
            }
          } else if (coupon.pointsCost === 0) {
            Button('立即领取')
              .height(28)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getTheme().primaryColor)
              .borderRadius(14)
              .padding({ left: 12, right: 12 })
              .onClick((): void => {
                this.handleClaimCoupon(coupon);
              })
          } else {
            Button(`${coupon.pointsCost}积分兑换`)
              .height(28)
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor('#F8DCA0')
              .backgroundColor('#23262F')
              .borderRadius(14)
              .padding({ left: 10, right: 10 })
              .onClick((): void => {
                this.handleRedeemCoupon(coupon);
              })
          }
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Center)
      }
      .layoutWeight(1)
      .height(114)
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(12)
    .shadow({ radius: 6, color: '#0D000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildEmptyState() {
    Column({ space: 12 }) {
      Image(resolveMedia('empty_order'))
        .width(140)
        .height(140)
        .objectFit(ImageFit.Contain)

      Text(this.currentTabIndex === 1 ? '暂无可用的优惠券' : '暂无已使用的优惠券')
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(CommonConstants.TEXT_PRIMARY)

      Text('前往领券中心免费领取满减神券或使用积分兑换')
        .fontSize(12)
        .fontColor(CommonConstants.TEXT_SECONDARY)

      Button('前往领券中心')
        .width(148)
        .height(40)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .backgroundColor(this.getTheme().primaryColor)
        .borderRadius(20)
        .margin({ top: 4 })
        .onClick((): void => {
          this.currentTabIndex = 0;
        })
    }
    .width(CommonConstants.FULL_PERCENT)
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Column() {
      this.buildHeader()
      this.buildTabBar()

      if (this.getDisplayedCoupons().length === 0) {
        this.buildEmptyState()
      } else {
        List({ space: 12 }) {
          ForEach(this.getDisplayedCoupons(), (coupon: CouponItem) => {
            ListItem() {
              this.buildCouponTicket(coupon)
            }
          }, (coupon: CouponItem): string => `${coupon.id}_${this.currentTabIndex}`)
        }
        .width(CommonConstants.FULL_PERCENT)
        .layoutWeight(1)
        .padding(12)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }
}
