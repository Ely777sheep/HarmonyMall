import { ThemeId } from '../model/MallModels';
import { CommonConstants, resolveMedia, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';

@Component
export struct PutDownRefreshLayout {
  @Prop refreshText: string = CommonConstants.REFRESHING_TEXT;
  @Prop isRefreshing: boolean = false;
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;

  private getRotationAngle(): number {
    if (this.refreshText === CommonConstants.RELEASE_REFRESH_TEXT) {
      return 180;
    }
    return 0;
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
      .height(48)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ top: 4, bottom: 4 })
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }
}
