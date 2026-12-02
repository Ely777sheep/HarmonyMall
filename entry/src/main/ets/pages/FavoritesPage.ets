import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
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

const TAG: string = 'FavoritesPage';

@Entry
@Component
struct FavoritesPage {
  @StorageProp(StorageKeys.FAVORITE_IDS) favoriteIds: string[] = [];
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getFavoriteGoods(): GoodsItem[] {
    const list: GoodsItem[] = [];
    for (let i: number = 0; i < this.favoriteIds.length; i++) {
      const goods: GoodsItem | undefined = MallStore.getGoodsById(this.favoriteIds[i]);
      if (goods !== undefined) {
        list.push(goods);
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

  private removeFavorite(goods: GoodsItem): void {
    MallStore.toggleFavorite(goods.id);
    promptAction.showToast({ message: '已取消收藏', duration: 1500 });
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

      Text('我的收藏')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 8 })

      Blank()

      Text(`共 ${this.getFavoriteGoods().length} 件`)
        .fontSize(12)
        .fontColor(this.getTheme().headerTextColor)
        .backgroundColor('#24FFFFFF')
        .padding({ left: 10, right: 10, top: 4, bottom: 4 })
        .borderRadius(12)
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

      Text('暂无收藏商品')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(CommonConstants.TEXT_PRIMARY)

      Text('在商品详情页点击收藏，心仪好物降价优惠不错过')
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
  buildFavoriteCard(goods: GoodsItem) {
    Row({ space: 12 }) {
      Image(resolveMedia(goods.imageName))
        .width(104)
        .height(104)
        .borderRadius(10)
        .objectFit(ImageFit.Cover)
        .onClick((): void => {
          this.openGoodsDetail(goods.id);
        })

      Column({ space: 6 }) {
        Text(goods.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .onClick((): void => {
            this.openGoodsDetail(goods.id);
          })

        Row({ space: 6 }) {
          if (goods.isSelfOperated) {
            Text('自营')
              .fontSize(10)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getTheme().primaryColor)
              .padding({ left: 5, right: 5, top: 1, bottom: 1 })
              .borderRadius(4)
          }
          Text(`${goods.positiveRate}%好评`)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Text(`已售 ${goods.salesCount}`)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_MUTED)
        }

        Row({ space: 6 }) {
          Text(`¥${formatPrice(goods.price)}`)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getTheme().priceColor)
          if (goods.originalPrice > goods.price) {
            Text(`¥${formatPrice(goods.originalPrice)}`)
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_MUTED)
              .decoration({ type: TextDecorationType.LineThrough })
          }
        }
        .alignItems(VerticalAlign.Bottom)

        Row({ space: 8 }) {
          Blank()

          Button('取消收藏')
            .height(30)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(15)
            .padding({ left: 12, right: 12 })
            .onClick((): void => {
              this.removeFavorite(goods);
            })

          Button('加购')
            .height(30)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .borderRadius(15)
            .padding({ left: 14, right: 14 })
            .onClick((): void => {
              this.addToCartDefaultSku(goods);
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(12)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
  }

  build() {
    Column() {
      this.buildHeader()

      if (this.getFavoriteGoods().length === 0) {
        this.buildEmptyState()
      } else {
        List({ space: 10 }) {
          ForEach(this.getFavoriteGoods(), (goods: GoodsItem) => {
            ListItem() {
              this.buildFavoriteCard(goods)
            }
          }, (goods: GoodsItem): string => goods.id)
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
