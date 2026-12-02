import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import {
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
import { MallStore } from '../viewmodel/MallStore';

interface PriceRangeOption {
  label: string;
  minPrice: number;
  maxPrice: number;
}

interface SortOptionItem {
  label: string;
  sortType: SortType;
}

const PRICE_RANGES: PriceRangeOption[] = [
  { label: '全部价格', minPrice: 0, maxPrice: 0 },
  { label: '¥0-200', minPrice: 0, maxPrice: 200 },
  { label: '¥200-1000', minPrice: 200, maxPrice: 1000 },
  { label: '¥1000-5000', minPrice: 1000, maxPrice: 5000 },
  { label: '¥5000+', minPrice: 5000, maxPrice: 0 }
];

const SORT_OPTIONS: SortOptionItem[] = [
  { label: '综合', sortType: SortType.DEFAULT },
  { label: '销量', sortType: SortType.SALES_DESC },
  { label: '价格↑', sortType: SortType.PRICE_ASC },
  { label: '价格↓', sortType: SortType.PRICE_DESC },
  { label: '好评', sortType: SortType.RATING_DESC }
];

const FILTER_CATEGORIES: string[] = [
  '全部',
  GoodsCategory.FEATURED,
  GoodsCategory.PHONE,
  GoodsCategory.CLOTHES,
  GoodsCategory.OUTFIT,
  GoodsCategory.HOME,
  GoodsCategory.DIGITAL,
  GoodsCategory.BEAUTY,
  GoodsCategory.FRESH
];

@Entry
@Component
struct SearchPage {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.SEARCH_HISTORY) searchHistory: string[] = [];

  @State keyword: string = '';
  @State hasSearched: boolean = false;
  @State selectedCategory: string = '全部';
  @State selectedSort: SortType = SortType.DEFAULT;
  @State onlySelfOperated: boolean = false;
  @State selectedPriceIndex: number = 0;
  @State results: GoodsItem[] = [];
  @State hotRecommendations: GoodsItem[] = [];

  private resultListScroller: Scroller = new Scroller();
  private queryDebounceTimer: number = -1;

  aboutToAppear(): void {
    this.hotRecommendations = MallStore.queryGoods('全部', '', SortType.SALES_DESC, false, 0, 0).slice(0, 6);

    const params: SearchRouteParams | undefined = router.getParams() as SearchRouteParams | undefined;
    if (params !== undefined && params !== null) {
      let shouldQuery: boolean = false;
      if (params.initialKeyword !== undefined && params.initialKeyword.trim().length > 0) {
        this.keyword = params.initialKeyword.trim();
        MallStore.addSearchHistory(this.keyword);
        shouldQuery = true;
      }
      if (params.initialCategory !== undefined && params.initialCategory.trim().length > 0) {
        this.selectedCategory = params.initialCategory.trim();
        shouldQuery = true;
      }
      if (shouldQuery) {
        this.hasSearched = true;
        this.runQuery();
      }
    }
  }

  aboutToDisappear(): void {
    if (this.queryDebounceTimer !== -1) {
      clearTimeout(this.queryDebounceTimer);
      this.queryDebounceTimer = -1;
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private isInResultMode(): boolean {
    return this.hasSearched || this.keyword.trim().length > 0 || this.selectedCategory !== '全部';
  }

  private hasExtraFilters(): boolean {
    return this.selectedCategory !== '全部' || this.onlySelfOperated || this.selectedPriceIndex !== 0 ||
      this.selectedSort !== SortType.DEFAULT;
  }

  private runQuery(scrollToTop: boolean = false): void {
    const range: PriceRangeOption = PRICE_RANGES[this.selectedPriceIndex];
    this.results = MallStore.queryGoods(
      this.selectedCategory,
      this.keyword,
      this.selectedSort,
      this.onlySelfOperated,
      range.minPrice,
      range.maxPrice
    );
    if (scrollToTop && this.results.length > 0) {
      this.resultListScroller.scrollEdge(Edge.Top);
    }
  }

  private scheduleQuery(): void {
    if (this.queryDebounceTimer !== -1) {
      clearTimeout(this.queryDebounceTimer);
      this.queryDebounceTimer = -1;
    }
    this.queryDebounceTimer = setTimeout((): void => {
      this.queryDebounceTimer = -1;
      this.runQuery();
    }, 220);
  }

  private executeSearch(): void {
    const clean: string = this.keyword.trim();
    if (clean.length > 0) {
      MallStore.addSearchHistory(clean);
    }
    this.hasSearched = true;
    this.runQuery();
  }

  private triggerKeywordSearch(word: string): void {
    this.keyword = word;
    MallStore.addSearchHistory(word);
    this.hasSearched = true;
    this.runQuery();
  }

  private clearKeyword(): void {
    this.keyword = '';
    if (this.selectedCategory === '全部' && !this.onlySelfOperated && this.selectedPriceIndex === 0) {
      this.hasSearched = false;
      this.results = [];
    } else {
      this.runQuery();
    }
  }

  private resetAllFilters(): void {
    this.selectedCategory = '全部';
    this.selectedSort = SortType.DEFAULT;
    this.onlySelfOperated = false;
    this.selectedPriceIndex = 0;
    this.runQuery();
  }

  private openGoodsDetail(goodsId: string): void {
    const routeParams: GoodsDetailRouteParams = { goodsId: goodsId };
    router.pushUrl({ url: RouteUrls.GOODS_DETAIL, params: routeParams }).catch((err: BusinessError): void => {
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
        color: '默认',
        edition: '标准版',
        price: item.price,
        stock: item.stock
      };
    }
    const added: boolean = MallStore.addToCart(item, targetSku, 1);
    if (added) {
      promptAction.showToast({ message: `已将 ${item.title} 加入购物车`, duration: 1500 });
    } else {
      promptAction.showToast({ message: '该商品已售罄，暂时无法加入购物车', duration: 1600 });
    }
  }

  @Builder
  buildGoodsCard(item: GoodsItem) {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Image(resolveMedia(item.imageName))
          .width(104)
          .height(104)
          .borderRadius(10)
          .objectFit(ImageFit.Cover)
          .backgroundColor(CommonConstants.PAGE_BG_COLOR)

        if (item.isFlashSale) {
          Text('秒杀')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor(this.getTheme().badgeBgColor)
            .borderRadius({ topLeft: 10, bottomRight: 8 })
        }
      }

      Column({ space: 6 }) {
        Row({ space: 5 }) {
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

        if (item.tags.length > 0) {
          Row({ space: 6 }) {
            ForEach(item.tags.slice(0, 3), (tag: string, tIdx: number) => {
              Text(tag)
                .fontSize(10)
                .fontColor(this.getTheme().primaryColor)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .backgroundColor(this.getTheme().primaryLightColor)
                .borderRadius(4)
            }, (tag: string, tIdx: number): string => `${item.id}_tag_${tIdx}_${tag}`)
          }
        }

        Row() {
          Column({ space: 2 }) {
            Row({ space: 6 }) {
              Text(`¥${formatPrice(item.price)}`)
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)

              if (item.originalPrice > item.price) {
                Text(`¥${formatPrice(item.originalPrice)}`)
                  .fontSize(11)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
              }
            }
            .alignItems(VerticalAlign.Bottom)

            Text(`已售${item.salesCount}+ · ${item.positiveRate}%好评`)
              .fontSize(11)
              .fontColor(CommonConstants.TEXT_MUTED)
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Text('+')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .width(30)
            .height(30)
            .textAlign(TextAlign.Center)
            .borderRadius(15)
            .backgroundColor(this.getTheme().primaryColor)
            .onClick((): void => {
              this.quickAddToCart(item);
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Bottom)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(10)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .shadow({ radius: 6, color: '#0D000000', offsetX: 0, offsetY: 2 })
    .onClick((): void => {
      this.openGoodsDetail(item.id);
    })
  }

  @Builder
  buildHotRecommendations() {
    Column({ space: 10 }) {
      Row({ space: 6 }) {
        Image(resolveMedia('ic_flash'))
          .width(16)
          .height(16)
          .fillColor(this.getTheme().primaryColor)
        Text('热销推荐')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)
        Blank()
        Text('精选高口碑好物')
          .fontSize(11)
          .fontColor(CommonConstants.TEXT_MUTED)
      }
      .width(CommonConstants.FULL_PERCENT)

      ForEach(this.hotRecommendations, (item: GoodsItem) => {
        this.buildGoodsCard(item)
      }, (item: GoodsItem): string => `hot_${item.id}`)
    }
    .width(CommonConstants.FULL_PERCENT)
  }

  build() {
    Column() {
      // Top Search Bar
      Row({ space: 8 }) {
        Stack({ alignContent: Alignment.Center }) {
          Image(resolveMedia('ic_back'))
            .width(22)
            .height(22)
            .fillColor(this.getTheme().headerTextColor)
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .onClick((): void => {
          router.back();
        })

        Row({ space: 6 }) {
          Image(resolveMedia('ic_search'))
            .width(16)
            .height(16)
            .fillColor(CommonConstants.TEXT_MUTED)
            .margin({ left: 10 })

          TextInput({ text: this.keyword, placeholder: '搜索鸿蒙好物、品牌或分类' })
            .layoutWeight(1)
            .height(36)
            .fontSize(14)
            .backgroundColor('#00000000')
            .padding({ left: 2, right: 4 })
            .enterKeyType(EnterKeyType.Search)
            .onChange((val: string): void => {
              this.keyword = val;
              if (this.hasSearched) {
                if (val.trim().length === 0 && !this.hasExtraFilters()) {
                  if (this.queryDebounceTimer !== -1) {
                    clearTimeout(this.queryDebounceTimer);
                    this.queryDebounceTimer = -1;
                  }
                  this.hasSearched = false;
                  this.results = [];
                } else {
                  this.scheduleQuery();
                }
              }
            })
            .onSubmit((): void => {
              this.executeSearch();
            })

          if (this.keyword.length > 0) {
            Text('✕')
              .fontSize(12)
              .fontColor('#FFFFFF')
              .width(18)
              .height(18)
              .textAlign(TextAlign.Center)
              .borderRadius(9)
              .backgroundColor('#C4C9D4')
              .margin({ right: 8 })
              .onClick((): void => {
                this.clearKeyword();
              })
          }
        }
        .layoutWeight(1)
        .height(38)
        .backgroundColor('#FFFFFF')
        .borderRadius(19)
        .alignItems(VerticalAlign.Center)

        Text('搜索')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.getTheme().headerTextColor)
          .padding({ left: 10, right: 6, top: 8, bottom: 8 })
          .onClick((): void => {
            this.executeSearch();
          })
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding({ left: 8, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.getTheme().headerBgColor)

      if (!this.isInResultMode()) {
        // Discovery Mode: History + Hot Tags + Hot Recommendations
        Scroll() {
          Column({ space: 16 }) {
            // Persistent Search History
            if (this.searchHistory.length > 0) {
              Column({ space: 10 }) {
                Row() {
                  Text('搜索历史')
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(CommonConstants.TEXT_PRIMARY)
                  Blank()
                  Row({ space: 4 }) {
                    Image(resolveMedia('ic_delete'))
                      .width(14)
                      .height(14)
                      .fillColor(CommonConstants.TEXT_MUTED)
                    Text('清空')
                      .fontSize(12)
                      .fontColor(CommonConstants.TEXT_MUTED)
                  }
                  .onClick((): void => {
                    MallStore.clearSearchHistory();
                    promptAction.showToast({ message: '已清空搜索历史', duration: 1200 });
                  })
                }
                .width(CommonConstants.FULL_PERCENT)

                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.searchHistory, (word: string, idx: number) => {
                    Row({ space: 6 }) {
                      Text(word)
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_PRIMARY)
                        .onClick((): void => {
                          this.triggerKeywordSearch(word);
                        })

                      Text('×')
                        .fontSize(13)
                        .fontColor(CommonConstants.TEXT_MUTED)
                        .padding({ left: 2, right: 2 })
                        .onClick((): void => {
                          MallStore.removeSearchHistory(word);
                        })
                    }
                    .padding({ left: 12, right: 8, top: 6, bottom: 6 })
                    .backgroundColor(CommonConstants.CARD_BG_COLOR)
                    .borderRadius(16)
                    .border({ width: 1, color: CommonConstants.DIVIDER_COLOR })
                    .margin({ right: 8, bottom: 8 })
                  }, (word: string, idx: number): string => `hist_${idx}_${word}`)
                }
                .width(CommonConstants.FULL_PERCENT)
              }
              .width(CommonConstants.FULL_PERCENT)
              .padding(14)
              .backgroundColor(CommonConstants.CARD_BG_COLOR)
              .borderRadius(CommonConstants.CARD_RADIUS)
            }

            // Hot Search Tags
            Column({ space: 10 }) {
              Row({ space: 6 }) {
                Image(resolveMedia('ic_flash'))
                  .width(16)
                  .height(16)
                  .fillColor(this.getTheme().primaryColor)
                Text('热门搜索')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(CommonConstants.TEXT_PRIMARY)
              }
              .width(CommonConstants.FULL_PERCENT)

              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(CommonConstants.HOT_SEARCH_KEYWORDS, (word: string, idx: number) => {
                  Row({ space: 4 }) {
                    if (idx < 3) {
                      Text('热')
                        .fontSize(10)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#FFFFFF')
                        .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                        .backgroundColor(this.getTheme().badgeBgColor)
                        .borderRadius(4)
                    }
                    Text(word)
                      .fontSize(12)
                      .fontColor(idx < 3 ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY)
                  }
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .backgroundColor(idx < 3 ? this.getTheme().primaryLightColor : CommonConstants.PAGE_BG_COLOR)
                  .borderRadius(16)
                  .margin({ right: 8, bottom: 8 })
                  .onClick((): void => {
                    this.triggerKeywordSearch(word);
                  })
                }, (word: string, idx: number): string => `hotkw_${idx}_${word}`)
              }
              .width(CommonConstants.FULL_PERCENT)
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding(14)
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .borderRadius(CommonConstants.CARD_RADIUS)

            // Hot Recommendations Preview Cards
            this.buildHotRecommendations()
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 12, right: 12, top: 12, bottom: 24 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      } else {
        // Search & Filter Results Mode
        Column() {
          // Sort Bar
          Row() {
            ForEach(SORT_OPTIONS, (opt: SortOptionItem, idx: number) => {
              Column({ space: 4 }) {
                Text(opt.label)
                  .fontSize(13)
                  .fontWeight(this.selectedSort === opt.sortType ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(
                    this.selectedSort === opt.sortType ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY
                  )

                Row()
                  .width(20)
                  .height(2)
                  .borderRadius(1)
                  .backgroundColor(
                    this.selectedSort === opt.sortType ? this.getTheme().primaryColor : '#00000000'
                  )
              }
              .layoutWeight(1)
              .padding({ top: 10, bottom: 6 })
              .onClick((): void => {
                this.selectedSort = opt.sortType;
                this.runQuery(true);
              })
            }, (opt: SortOptionItem, idx: number): string => `sort_${idx}_${opt.sortType}`)
          }
          .width(CommonConstants.FULL_PERCENT)
          .backgroundColor(CommonConstants.CARD_BG_COLOR)

          Divider()
            .color(CommonConstants.DIVIDER_COLOR)
            .strokeWidth(1)

          // Category Filter Chips
          Scroll() {
            Row({ space: 8 }) {
              ForEach(FILTER_CATEGORIES, (cat: string, idx: number) => {
                Text(cat)
                  .fontSize(12)
                  .fontColor(
                    this.selectedCategory === cat ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY
                  )
                  .fontWeight(this.selectedCategory === cat ? FontWeight.Bold : FontWeight.Normal)
                  .padding({ left: 12, right: 12, top: 5, bottom: 5 })
                  .backgroundColor(
                    this.selectedCategory === cat ? this.getTheme().primaryLightColor : CommonConstants.PAGE_BG_COLOR
                  )
                  .borderRadius(14)
                  .border({
                    width: 1,
                    color: this.selectedCategory === cat ? this.getTheme().primaryColor : '#00000000'
                  })
                  .onClick((): void => {
                    this.selectedCategory = cat;
                    this.runQuery(true);
                  })
              }, (cat: string, idx: number): string => `fcat_${idx}_${cat}`)
            }
            .padding({ left: 12, right: 12, top: 8, bottom: 6 })
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width(CommonConstants.FULL_PERCENT)
          .backgroundColor(CommonConstants.CARD_BG_COLOR)

          // Self-Operated Toggle + Price Range Chips
          Scroll() {
            Row({ space: 8 }) {
              Row({ space: 4 }) {
                if (this.onlySelfOperated) {
                  Image(resolveMedia('ic_check'))
                    .width(12)
                    .height(12)
                    .fillColor(this.getTheme().primaryColor)
                }
                Text('仅看自营')
                  .fontSize(12)
                  .fontColor(this.onlySelfOperated ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
                  .fontWeight(this.onlySelfOperated ? FontWeight.Medium : FontWeight.Normal)
              }
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor(
                this.onlySelfOperated ? this.getTheme().primaryLightColor : CommonConstants.PAGE_BG_COLOR
              )
              .borderRadius(14)
              .border({
                width: 1,
                color: this.onlySelfOperated ? this.getTheme().primaryColor : '#00000000'
              })
              .onClick((): void => {
                this.onlySelfOperated = !this.onlySelfOperated;
                this.runQuery(true);
              })

              ForEach(PRICE_RANGES, (range: PriceRangeOption, idx: number) => {
                Text(range.label)
                  .fontSize(12)
                  .fontColor(
                    this.selectedPriceIndex === idx ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY
                  )
                  .fontWeight(this.selectedPriceIndex === idx ? FontWeight.Medium : FontWeight.Normal)
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                  .backgroundColor(
                    this.selectedPriceIndex === idx ? this.getTheme().primaryLightColor : CommonConstants.PAGE_BG_COLOR
                  )
                  .borderRadius(14)
                  .border({
                    width: 1,
                    color: this.selectedPriceIndex === idx ? this.getTheme().primaryColor : '#00000000'
                  })
                  .onClick((): void => {
                    this.selectedPriceIndex = idx;
                    this.runQuery(true);
                  })
              }, (range: PriceRangeOption, idx: number): string => `price_${idx}_${range.label}`)
            }
            .padding({ left: 12, right: 12, top: 4, bottom: 10 })
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width(CommonConstants.FULL_PERCENT)
          .backgroundColor(CommonConstants.CARD_BG_COLOR)

          // Result Count Strip
          Row() {
            Text(
              this.selectedCategory !== '全部'
                ? `「${this.selectedCategory}」共找到 ${this.results.length} 件相关商品`
                : `共找到 ${this.results.length} 件相关商品`
            )
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_SECONDARY)

            Blank()

            if (this.hasExtraFilters()) {
              Text('重置筛选')
                .fontSize(12)
                .fontColor(this.getTheme().primaryColor)
                .onClick((): void => {
                  this.resetAllFilters();
                })
            }
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 14, right: 14, top: 8, bottom: 6 })

          // Results or Empty State
          if (this.results.length > 0) {
            List({ space: 10, scroller: this.resultListScroller }) {
              ForEach(this.results, (item: GoodsItem, idx: number) => {
                ListItem() {
                  this.buildGoodsCard(item)
                }
              }, (item: GoodsItem, idx: number): string => `res_${this.selectedCategory}_${this.selectedSort}_${idx}_${item.id}`)

              ListItem() {
                Text(CommonConstants.REACH_BOTTOM_TEXT)
                  .fontSize(12)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .width(CommonConstants.FULL_PERCENT)
                  .textAlign(TextAlign.Center)
                  .padding({ top: 10, bottom: 20 })
              }
            }
            .layoutWeight(1)
            .width(CommonConstants.FULL_PERCENT)
            .padding({ left: 12, right: 12, top: 4 })
            .edgeEffect(EdgeEffect.Spring)
            .scrollBar(BarState.Off)
          } else {
            Scroll() {
              Column({ space: 16 }) {
                Column({ space: 10 }) {
                  Image(resolveMedia('empty_order'))
                    .width(120)
                    .height(120)
                    .objectFit(ImageFit.Contain)

                  Text('未找到符合条件的商品')
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(CommonConstants.TEXT_PRIMARY)

                  Text('试试更换搜索词或放宽价格与分类筛选条件')
                    .fontSize(12)
                    .fontColor(CommonConstants.TEXT_MUTED)

                  Text('重置筛选')
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#FFFFFF')
                    .padding({ left: 24, right: 24, top: 9, bottom: 9 })
                    .backgroundColor(this.getTheme().primaryColor)
                    .borderRadius(20)
                    .margin({ top: 4 })
                    .onClick((): void => {
                      this.keyword = '';
                      this.resetAllFilters();
                    })
                }
                .width(CommonConstants.FULL_PERCENT)
                .padding({ top: 24, bottom: 24, left: 16, right: 16 })
                .backgroundColor(CommonConstants.CARD_BG_COLOR)
                .borderRadius(CommonConstants.CARD_RADIUS)

                this.buildHotRecommendations()
              }
              .width(CommonConstants.FULL_PERCENT)
              .padding({ left: 12, right: 12, top: 8, bottom: 24 })
            }
            .layoutWeight(1)
            .scrollBar(BarState.Off)
          }
        }
        .layoutWeight(1)
        .width(CommonConstants.FULL_PERCENT)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }
}
