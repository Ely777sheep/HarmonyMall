import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  FootprintItem,
  GoodsDetailRouteParams,
  GoodsItem,
  SkuOption,
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, formatPrice, RouteUrls, StorageKeys, resolveMedia } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';
import { Logger } from '../utils/Logger';

const TAG: string = 'FootprintsPage';

interface ResolvedFootprint {
  goods: GoodsItem;
  viewedAt: string;
}

@Entry
@Component
struct FootprintsPage {
  @StorageProp(StorageKeys.FOOTPRINTS) footprints: FootprintItem[] = [];
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;

  @State showClearConfirm: boolean = false;

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getResolvedFootprints(): ResolvedFootprint[] {
    const list: ResolvedFootprint[] = [];
    for (let i: number = 0; i < this.footprints.length; i++) {
      const fp: FootprintItem = this.footprints[i];
      const goods: GoodsItem | undefined = MallStore.getGoodsById(fp.goodsId);
      if (goods !== undefined) {
        const entry: ResolvedFootprint = {
          goods: goods,
          viewedAt: fp.viewedAt
        };
        list.push(entry);
      }
    }
    return list;
  }

  private openGoodsDetail(goodsId: string): void {
    const params: GoodsDetailRouteParams = { goodsId: goodsId };
    router.pushUrl({ url: RouteUrls.GOODS_DETAIL, params: params }).catch((err: BusinessError): void => {
      Logger.error(TAG, `Failed to open GoodsDetailPage: ${err.message}`);
    });
  }

  private addToCartDefaultSku(goods: GoodsItem): void {
    let targetSku: SkuOption;
    if (goods.skus.length > 0) {
      targetSku = goods.skus[0];
    } else {
      targetSku = {
        skuId: `${goods.id}_default`,
        color: '默认颜色',
        edition: '标准版',
        price: goods.price,
        stock: goods.stock > 0 ? goods.stock : 99
      };
    }
    const added: boolean = MallStore.addToCart(goods, targetSku, 1);
    if (added) {
      promptAction.showToast({ message: `已将「${goods.title}」加入购物车`, duration: 1800 });
    } else {
      promptAction.showToast({ message: '该商品已售罄，暂时无法加入购物车', duration: 1600 });
    }
  }

  private handleConfirmClear(): void {
    MallStore.clearFootprints();
    this.showClearConfirm = false;
    promptAction.showToast({ message: '浏览足迹已全部清空', duration: 1600 });
  }

  private goShopping(): void {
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

      Text('浏览足迹')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 8 })

      Blank()

      if (this.getResolvedFootprints().length > 0) {
        Row({ space: 4 }) {
          Image(resolveMedia('ic_delete'))
            .width(15)
            .height(15)
            .fillColor(this.getTheme().headerTextColor)
          Text('清空足迹')
            .fontSize(12)
            .fontColor(this.getTheme().headerTextColor)
        }
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor('#24FFFFFF')
        .borderRadius(14)
        .onClick((): void => {
          this.showClearConfirm = true;
        })
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 10, right: 14 })
    .backgroundColor(this.getTheme().headerBgColor)
  }

  @Builder
  buildEmptyState() {
    Column({ space: 14 }) {
      Image(resolveMedia('empty_order'))
        .width(156)
        .height(156)
        .objectFit(ImageFit.Contain)

      Text('暂无浏览足迹')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(CommonConstants.TEXT_PRIMARY)

      Text('您浏览过的精选商品将自动记录在此，方便随时回看对比')
        .fontSize(13)
        .fontColor(CommonConstants.TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .padding({ left: 32, right: 32 })

      Button('去逛逛')
        .width(148)
        .height(42)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .backgroundColor(this.getTheme().primaryColor)
        .borderRadius(21)
        .margin({ top: 6 })
        .onClick((): void => {
          this.goShopping();
        })
    }
    .width(CommonConstants.FULL_PERCENT)
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildFootprintCard(entry: ResolvedFootprint) {
    Column({ space: 8 }) {
      Row() {
        Text(`浏览于 ${entry.viewedAt}`)
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_MUTED)
        Blank()
        Text(entry.goods.category)
          .fontSize(10)
          .fontColor(this.getTheme().primaryColor)
          .backgroundColor(this.getTheme().primaryLightColor)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(6)
      }
      .width(CommonConstants.FULL_PERCENT)

      Row({ space: 12 }) {
        Image(resolveMedia(entry.goods.imageName))
          .width(96)
          .height(96)
          .borderRadius(10)
          .objectFit(ImageFit.Cover)
          .onClick((): void => {
            this.openGoodsDetail(entry.goods.id);
          })

        Column({ space: 6 }) {
          Text(entry.goods.title)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .onClick((): void => {
              this.openGoodsDetail(entry.goods.id);
            })

          Text(entry.goods.subtitle)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_MUTED)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Row() {
            Row({ space: 4 }) {
              Text(`¥${formatPrice(entry.goods.price)}`)
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)
              Text(`${entry.goods.positiveRate}%好评`)
                .fontSize(10)
                .fontColor(CommonConstants.TEXT_MUTED)
            }
            .alignItems(VerticalAlign.Bottom)

            Blank()

            Button('加购')
              .height(30)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getTheme().primaryColor)
              .borderRadius(15)
              .padding({ left: 14, right: 14 })
              .onClick((): void => {
                this.addToCartDefaultSku(entry.goods);
              })
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(12)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .onClick((): void => {
      this.openGoodsDetail(entry.goods.id);
    })
  }

  @Builder
  buildClearConfirmModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showClearConfirm = false;
        })

      Column({ space: 14 }) {
        Text('清空全部浏览足迹？')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text('清空后将无法恢复历史浏览记录，是否继续？')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .textAlign(TextAlign.Center)

        Row({ space: 10 }) {
          Button('取消')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.showClearConfirm = false;
            })

          Button('确认清空')
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(CommonConstants.DANGER_COLOR)
            .borderRadius(20)
            .onClick((): void => {
              this.handleConfirmClear();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width('82%')
      .padding(20)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        this.buildHeader()

        if (this.getResolvedFootprints().length === 0) {
          this.buildEmptyState()
        } else {
          List({ space: 10 }) {
            ForEach(this.getResolvedFootprints(), (entry: ResolvedFootprint) => {
              ListItem() {
                this.buildFootprintCard(entry)
              }
            }, (entry: ResolvedFootprint): string => `${entry.goods.id}_${entry.viewedAt}`)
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

      if (this.showClearConfirm) {
        this.buildClearConfirmModal()
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
