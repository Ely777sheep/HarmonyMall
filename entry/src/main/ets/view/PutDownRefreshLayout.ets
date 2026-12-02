import { ThemeId } from '../model/MallModels';
import { CommonConstants, resolveMedia, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';

@Component
export struct PutDownRefreshLayout {
  @Prop refreshText: string = CommonConstants.REFRESHING_TEXT;
  @Prop isRefreshing: boolean = false;
  /** 当前下拉位移（vp）。0 表示刷新中/未下拉，此时使用固定高度 */
  @Prop pullOffset: number = 0;
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;

  private getRotationAngle(): number {
    if (this.refreshText === CommonConstants.RELEASE_REFRESH_TEXT) {
      return 180;
    }
    return 0;
  }

  /** 下拉过程中高度跟随手指（0 → REFRESH_MAX_OFFSET），松手后回到固定高度 */
  private getHeaderHeight(): number {
    if (this.isRefreshing) {
      return 48;
    }
    if (this.pullOffset <= 0) {
      return 48;
    }
    return Math.max(36, Math.min(CommonConstants.REFRESH_MAX_OFFSET, this.pullOffset));
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        if (this.isRefreshing) {
          LoadingProgress()
            .width(24)
            .height(24)
            .color(ThemeManager.getPalette(this.themeId).primaryColor)
        } else {
          Image(resolveMedia('ic_refresh'))
            .width(20)
            .height(20)
            .fillColor(ThemeManager.getPalette(this.themeId).primaryColor)
            .rotate({ angle: this.getRotationAngle() })
            .animation({ duration: 180, curve: Curve.EaseOut })
        }

        Text(this.refreshText)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.isRefreshing
            ? ThemeManager.getPalette(this.themeId).primaryColor
            : CommonConstants.TEXT_SECONDARY)
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(this.getHeaderHeight())
    .padding({ top: 4, bottom: 4 })
    .clip(true)
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }
}
