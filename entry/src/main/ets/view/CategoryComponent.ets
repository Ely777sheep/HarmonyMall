import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  CategoryMeta,
  GoodsCategory,
  GoodsDetailRouteParams,
  GoodsItem,
  SearchRouteParams,
  SkuOption,
  SortType,
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, formatPrice, resolveMedia, RouteUrls, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { getCategoryMeta } from '../viewmodel/InitialData';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct CategoryComponent {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @State selectedCategoryIndex: number = 0;
  @State selectedCategory: GoodsCategory = GoodsCategory.FEATURED;
  @State currentMeta: CategoryMeta = getCategoryMeta(GoodsCategory.FEATURED);
  @State categoryGoods: GoodsItem[] =
    MallStore.queryGoods(GoodsCategory.FEATURED, '', SortType.SALES_DESC, false, 0, 0);

  private rightScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.applyCategorySelection(this.selectedCategoryIndex, false);
  }

  private applyCategorySelection(index: number, scrollToTop: boolean): void {
    const safeIndex: number =
      (index >= 0 && index < CommonConstants.CATEGORY_LIST.length) ? index : 0;
    const nextCategory: GoodsCategory = CommonConstants.CATEGORY_LIST[safeIndex];
    this.selectedCategoryIndex = safeIndex;
    this.selectedCategory = nextCategory;
    this.currentMeta = getCategoryMeta(nextCategory);
    this.categoryGoods = MallStore.queryGoods(nextCategory, '', SortType.SALES_DESC, false, 0, 0);
    if (scrollToTop) {
      this.rightScroller.scrollEdge(Edge.Top);
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private formatSalesCount(salesCount: number): string {
    if (salesCount >= 10000) {
      return `${(salesCount / 10000).toFixed(1)}万+`;
    }
    return `${salesCount}`;
  }

  private navigateToSearch(keyword?: string, category?: string): void {
    const params: SearchRouteParams = {
      initialKeyword: keyword,
      initialCategory: category
    };
    router.pushUrl({
      url: RouteUrls.SEARCH,
      params: params
    }).catch((err: BusinessError): void => {
      promptAction.showToast({ message: `跳转搜索失败: ${err.message}`, duration: 1500 });
    });
  }

  private onCategoryViewAllClick(): void {
    this.navigateToSearch(undefined, this.selectedCategory);
  }

  private onSubCategoryClick(sub: string): void {
    const scopedMatches: GoodsItem[] =
      MallStore.queryGoods(this.selectedCategory, sub, SortType.SALES_DESC, false, 0, 0);
    if (scopedMatches.length > 0) {
      this.navigateToSearch(sub, this.selectedCategory);
    } else {
      this.navigateToSearch(sub, undefined);
    }
  }

  private onHotBrandClick(brand: string): void {
    if (this.selectedCategory !== GoodsCategory.FEATURED) {
      const scopedMatches: GoodsItem[] =
        MallStore.queryGoods(this.selectedCategory, brand, SortType.SALES_DESC, false, 0, 0);
      if (scopedMatches.length > 0) {
        this.navigateToSearch(brand, this.selectedCategory);
        return;
      }
    }
    this.navigateToSearch(brand, undefined);
  }

  private navigateToGoodsDetail(goodsId: string): void {
    const params: GoodsDetailRouteParams = { goodsId: goodsId };
    router.pushUrl({
      url: RouteUrls.GOODS_DETAIL,
      params: params
    }).catch((err: BusinessError): void => {
      promptAction.showToast({ message: `打开商品详情失败: ${err.message}`, duration: 1500 });
    });
  }

  private quickAddToCart(item: GoodsItem): void {
    let targetSku: SkuOption;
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

  @Builder
  buildTopSearchBar() {
    Column() {
      Row({ space: 10 }) {
        Text('全部分类')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Row({ space: 6 }) {
          Image(resolveMedia('ic_search'))
            .width(16)
            .height(16)
            .fillColor(CommonConstants.TEXT_MUTED)
          Text('搜索手机、服饰、家居、美妆好物...')
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_MUTED)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .layoutWeight(1)
        .height(36)
        .padding({ left: 12, right: 12 })
        .backgroundColor('#F2F4F7')
        .borderRadius(18)
        .onClick((): void => {
          this.navigateToSearch(undefined, undefined);
        })
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(52)
      .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING })
      .backgroundColor(CommonConstants.CARD_BG_COLOR)

      Divider()
        .color(CommonConstants.DIVIDER_COLOR)
        .strokeWidth(1)
    }
    .width(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildLeftCategoryRail() {
    List() {
      ForEach(CommonConstants.CATEGORY_LIST, (category: GoodsCategory, idx: number) => {
        ListItem() {
          Row() {
            Row()
              .width(3.5)
              .height(this.selectedCategoryIndex === idx ? 22 : 0)
              .borderRadius(2)
              .backgroundColor(this.getTheme().primaryColor)
              .animation({ duration: 180, curve: Curve.EaseOut })

            Text(category)
              .fontSize(this.selectedCategoryIndex === idx ? 14 : 13)
              .fontWeight(this.selectedCategoryIndex === idx ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(
                this.selectedCategoryIndex === idx ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY
              )
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
          }
          .width(CommonConstants.FULL_PERCENT)
          .height(54)
          .padding({ right: 4 })
          .backgroundColor(
            this.selectedCategoryIndex === idx ? CommonConstants.CARD_BG_COLOR : CommonConstants.PAGE_BG_COLOR
          )
          .onClick((): void => {
            this.applyCategorySelection(idx, true);
          })
        }
      }, (category: GoodsCategory, idx: number): string => `rail_${idx}_${category}`)
    }
    .width(88)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
    .scrollBar(BarState.Off)
  }

  @Builder
  buildRightCategoryDetail() {
    Scroll(this.rightScroller) {
      Column({ space: 14 }) {
        // Category Banner Card
        Column({ space: 6 }) {
          Row({ space: 8 }) {
            Text(this.currentMeta.bannerTitle)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)

            Text(`查看全部(${this.categoryGoods.length}件) >`)
              .fontSize(11)
              .fontColor('#FFFFFF')
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .backgroundColor('#33FFFFFF')
              .borderRadius(10)
          }
          .width(CommonConstants.FULL_PERCENT)

          Text(this.currentMeta.bannerSubtitle)
            .fontSize(11)
            .fontColor('#E8EEF5')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(HorizontalAlign.Start)
        .padding(14)
        .backgroundColor(this.currentMeta.bannerColor)
        .borderRadius(CommonConstants.CARD_RADIUS)
        .onClick((): void => {
          this.onCategoryViewAllClick();
        })

        // Sub-Category Grid Chips
        Column({ space: 8 }) {
          Row() {
            Text('细分品类')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
            Blank()
            Text(`查看全部(${this.categoryGoods.length}) >`)
              .fontSize(11)
              .fontColor(this.getTheme().primaryColor)
              .onClick((): void => {
                this.onCategoryViewAllClick();
              })
          }
          .width(CommonConstants.FULL_PERCENT)

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(this.currentMeta.subCategories, (sub: string, idx: number) => {
              Column({ space: 4 }) {
                Text(sub)
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              .margin({ right: 8, bottom: 8 })
              .backgroundColor('#F4F5F7')
              .borderRadius(8)
              .onClick((): void => {
                this.onSubCategoryClick(sub);
              })
            }, (sub: string, idx: number): string => `${this.selectedCategory}_sub_${idx}_${sub}`)
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .width(CommonConstants.FULL_PERCENT)

        // Hot Brands Pills
        Column({ space: 8 }) {
          Text('热门品牌')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .width(CommonConstants.FULL_PERCENT)

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(this.currentMeta.hotBrands, (brand: string, idx: number) => {
              Row({ space: 4 }) {
                Text('★')
                  .fontSize(10)
                  .fontColor(this.getTheme().primaryColor)
                Text(brand)
                  .fontSize(12)
                  .fontColor(this.getTheme().primaryColor)
                  .fontWeight(FontWeight.Medium)
              }
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .margin({ right: 8, bottom: 8 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(14)
              .onClick((): void => {
                this.onHotBrandClick(brand);
              })
            }, (brand: string, idx: number): string => `${this.selectedCategory}_brand_${idx}_${brand}`)
          }
          .width(CommonConstants.FULL_PERCENT)
        }
        .width(CommonConstants.FULL_PERCENT)

        // Full Category Goods List
        Column({ space: 10 }) {
          Row({ space: 6 }) {
            Text(`${this.selectedCategory}全部商品`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Text(`${this.categoryGoods.length}件`)
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.getTheme().primaryColor)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(10)

            Blank()

            Text('筛选排序 >')
              .fontSize(11)
              .fontColor(CommonConstants.TEXT_MUTED)
              .onClick((): void => {
                this.onCategoryViewAllClick();
              })
          }
          .width(CommonConstants.FULL_PERCENT)
          .alignItems(VerticalAlign.Center)

          ForEach(this.categoryGoods, (item: GoodsItem, rankIdx: number) => {
            Row({ space: 10 }) {
              Stack({ alignContent: Alignment.TopStart }) {
                Image(resolveMedia(item.imageName))
                  .width(76)
                  .height(76)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(8)
                  .backgroundColor('#F2F4F7')

                if (rankIdx < 3) {
                  Text(`TOP${rankIdx + 1}`)
                    .fontSize(9)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                    .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                    .backgroundColor(this.getTheme().primaryColor)
                    .borderRadius({ topLeft: 8, bottomRight: 6 })
                } else if (item.isFlashSale) {
                  Text('秒杀')
                    .fontSize(9)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                    .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                    .backgroundColor(this.getTheme().badgeBgColor)
                    .borderRadius({ topLeft: 8, bottomRight: 6 })
                }
              }
              .width(76)
              .height(76)

              Column({ space: 4 }) {
                Row({ space: 4 }) {
                  if (item.isSelfOperated) {
                    Text('自营')
                      .fontSize(9)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FFFFFF')
                      .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                      .backgroundColor(this.getTheme().primaryColor)
                      .borderRadius(3)
                  }
                  Text(item.title)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(CommonConstants.TEXT_PRIMARY)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                }
                .width(CommonConstants.FULL_PERCENT)
                .alignItems(VerticalAlign.Top)

                Text(
                  `${item.subCategory} · ${item.positiveRate}%好评 · 月销${this.formatSalesCount(item.salesCount)}`
                )
                  .fontSize(10)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width(CommonConstants.FULL_PERCENT)

                Row() {
                  Row({ space: 4 }) {
                    Row({ space: 1 }) {
                      Text('¥')
                        .fontSize(11)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(this.getTheme().priceColor)
                      Text(`${formatPrice(item.price)}`)
                        .fontSize(15)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(this.getTheme().priceColor)
                    }
                    .alignItems(VerticalAlign.Bottom)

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
                      .width(13)
                      .height(13)
                      .fillColor(this.getTheme().primaryColor)
                  }
                  .onClick((): void => {
                    this.quickAddToCart(item);
                  })
                }
                .width(CommonConstants.FULL_PERCENT)
                .alignItems(VerticalAlign.Center)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(8)
            .backgroundColor('#FAFAFC')
            .borderRadius(10)
            .border({ width: 1, color: '#F0F1F5' })
            .onClick((): void => {
              this.navigateToGoodsDetail(item.id);
            })
          }, (item: GoodsItem, rankIdx: number): string => `${this.selectedCategory}_goods_${rankIdx}_${item.id}`)

          Row({ space: 4 }) {
            Text(`去「${this.selectedCategory}」频道页筛选全部 ${this.categoryGoods.length} 件商品 >`)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.getTheme().primaryColor)
          }
          .width(CommonConstants.FULL_PERCENT)
          .justifyContent(FlexAlign.Center)
          .padding({ top: 10, bottom: 10 })
          .margin({ top: 4 })
          .backgroundColor(this.getTheme().primaryLightColor)
          .borderRadius(10)
          .onClick((): void => {
            this.onCategoryViewAllClick();
          })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ bottom: 20 })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 12, right: 12, top: 12, bottom: 16 })
    }
    .layoutWeight(1)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  build() {
    Column() {
      this.buildTopSearchBar()

      Row() {
        this.buildLeftCategoryRail()
        this.buildRightCategoryDetail()
      }
      .layoutWeight(1)
      .width(CommonConstants.FULL_PERCENT)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
  }
}
