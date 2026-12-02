import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { CityGroup, ThemeId, ThemePalette } from '../model/MallModels';
import { CommonConstants, resolveMedia, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { CITY_GROUPS } from '../viewmodel/InitialData';
import { MallStore } from '../viewmodel/MallStore';

const SIMULATED_LOCATED_CITIES: string[] = ['北京市', '深圳市', '杭州市', '上海市'];

function buildLetterIndexArray(): string[] {
  const letters: string[] = [];
  for (let i: number = 0; i < CITY_GROUPS.length; i++) {
    letters.push(CITY_GROUPS[i].letter);
  }
  return letters;
}

const CITY_LETTERS: string[] = buildLetterIndexArray();

@Entry
@Component
struct CitySearchPage {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.CURRENT_CITY) currentCity: string = CommonConstants.DEFAULT_CITY;

  @State searchKeyword: string = '';
  @State filteredCities: string[] = [];
  @State selectedLetterIndex: number = 0;
  @State isLocating: boolean = false;
  @State locationStatusText: string = 'GPS定位 / 配送区域自动匹配';

  private cityListScroller: Scroller = new Scroller();
  private locateAttemptIndex: number = 0;

  private computeFilteredCities(keyword: string): string[] {
    const clean: string = keyword.trim().toLowerCase();
    if (clean.length === 0) {
      return [];
    }
    const matched: string[] = [];
    for (let g: number = 0; g < CITY_GROUPS.length; g++) {
      const group: CityGroup = CITY_GROUPS[g];
      const letterMatch: boolean = group.letter.toLowerCase() === clean;
      for (let c: number = 0; c < group.cities.length; c++) {
        const city: string = group.cities[c];
        if (letterMatch || city.toLowerCase().indexOf(clean) >= 0) {
          if (matched.indexOf(city) < 0) {
            matched.push(city);
          }
        }
      }
    }
    return matched;
  }

  private updateSearchKeyword(val: string): void {
    this.searchKeyword = val;
    this.filteredCities = this.computeFilteredCities(val);
  }

  private selectCityAndBack(city: string): void {
    MallStore.setCurrentCity(city);
    promptAction.showToast({
      message: `已切换配送城市为 ${city}`,
      duration: 1500
    });
    router.back();
  }

  private async handleRelocate(): Promise<void> {
    if (this.isLocating) {
      return;
    }
    this.isLocating = true;
    this.locationStatusText = '正在申请定位权限并获取当前位置...';

    const nextCityIndex: number = (this.locateAttemptIndex + 1) % SIMULATED_LOCATED_CITIES.length;
    this.locateAttemptIndex = nextCityIndex;
    const simulatedCity: string = SIMULATED_LOCATED_CITIES[nextCityIndex];

    try {
      const context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
      const atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
      const permissions: Permissions[] = ['ohos.permission.APPROXIMATELY_LOCATION'];
      const grantResult = await atManager.requestPermissionsFromUser(context, permissions);
      const authResults: number[] = grantResult.authResults;
      const isGranted: boolean = authResults.length > 0 && authResults[0] === 0;

      if (isGranted) {
        MallStore.setCurrentCity(simulatedCity);
        this.locationStatusText = `定位成功：当前所在城市 ${simulatedCity}`;
        promptAction.showToast({
          message: `定位成功，已更新为 ${simulatedCity}`,
          duration: 1800
        });
      } else {
        MallStore.setCurrentCity(CommonConstants.DEFAULT_CITY);
        this.locationStatusText = `未授予位置权限，已使用默认城市 ${CommonConstants.DEFAULT_CITY}`;
        promptAction.showToast({
          message: `未授权定位，已保留默认城市 ${CommonConstants.DEFAULT_CITY}`,
          duration: 1800
        });
      }
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      MallStore.setCurrentCity(simulatedCity);
      this.locationStatusText = `模拟器环境定位回退：已匹配 ${simulatedCity}`;
      promptAction.showToast({
        message: `定位回退成功：${simulatedCity} (${error.code ?? 0})`,
        duration: 1800
      });
    } finally {
      this.isLocating = false;
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  @Builder
  buildHeader() {
    Row({ space: 10 }) {
      Stack({ alignContent: Alignment.Center }) {
        Image(resolveMedia('ic_back'))
          .width(20)
          .height(20)
          .fillColor(this.getTheme().headerTextColor)
      }
      .width(36)
      .height(36)
      .borderRadius(18)
      .backgroundColor('#22FFFFFF')
      .onClick((): void => {
        router.back();
      })

      Text('选择配送城市')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .layoutWeight(1)

      Row({ space: 4 }) {
        Image(resolveMedia('ic_location'))
          .width(14)
          .height(14)
          .fillColor(this.getTheme().headerTextColor)
        Text(this.currentCity)
          .fontSize(12)
          .fontColor(this.getTheme().headerTextColor)
      }
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .backgroundColor('#26FFFFFF')
      .borderRadius(14)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING })
    .backgroundColor(this.getTheme().headerBgColor)
  }

  @Builder
  buildSearchBar() {
    Row({ space: 8 }) {
      Row({ space: 6 }) {
        Image(resolveMedia('ic_search'))
          .width(16)
          .height(16)
          .fillColor(CommonConstants.TEXT_MUTED)

        TextInput({
          text: this.searchKeyword,
          placeholder: '输入城市名或首字母搜索，如 北京 / H / 深圳'
        })
          .layoutWeight(1)
          .height(38)
          .fontSize(14)
          .fontColor(CommonConstants.TEXT_PRIMARY)
          .placeholderColor(CommonConstants.TEXT_MUTED)
          .backgroundColor('#00000000')
          .padding({ left: 0, right: 0 })
          .onChange((val: string): void => {
            this.updateSearchKeyword(val);
          })

        if (this.searchKeyword.length > 0) {
          Text('✕')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_MUTED)
            .padding({ left: 6, right: 6 })
            .onClick((): void => {
              this.updateSearchKeyword('');
            })
        }
      }
      .layoutWeight(1)
      .height(38)
      .padding({ left: 12, right: 10 })
      .backgroundColor('#F2F4F7')
      .borderRadius(19)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: CommonConstants.PAGE_PADDING, top: 10, bottom: 10 })
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
  }

  @Builder
  buildLocationAndHotSection() {
    Column({ space: 14 }) {
      // Current Located City Card
      Column({ space: 8 }) {
        Row() {
          Text('当前定位城市')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text(this.locationStatusText)
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_MUTED)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width(CommonConstants.FULL_PERCENT)

        Row() {
          Row({ space: 6 }) {
            Image(resolveMedia('ic_location'))
              .width(18)
              .height(18)
              .fillColor(this.getTheme().primaryColor)
            Text(this.currentCity)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)
          }
          .padding({ left: 12, right: 14, top: 8, bottom: 8 })
          .backgroundColor(this.getTheme().primaryLightColor)
          .borderRadius(10)
          .onClick((): void => {
            this.selectCityAndBack(this.currentCity);
          })

          Blank()

          Row({ space: 6 }) {
            if (this.isLocating) {
              LoadingProgress()
                .width(16)
                .height(16)
                .color(this.getTheme().primaryColor)
            } else {
              Image(resolveMedia('ic_refresh'))
                .width(15)
                .height(15)
                .fillColor(this.getTheme().primaryColor)
            }
            Text(this.isLocating ? '定位中...' : '重新定位')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.getTheme().primaryColor)
          }
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor('#FFFFFF')
          .borderRadius(18)
          .border({ width: 1, color: this.getTheme().primaryColor })
          .onClick((): void => {
            this.handleRelocate();
          })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Center)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding(12)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)

      // Hot Cities Chips
      Column({ space: 10 }) {
        Row() {
          Text('热门城市')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_SECONDARY)
          Blank()
          Text('全国次日达覆盖')
            .fontSize(11)
            .fontColor(CommonConstants.TEXT_MUTED)
        }
        .width(CommonConstants.FULL_PERCENT)

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(CommonConstants.HOT_CITIES, (city: string) => {
            Text(city)
              .fontSize(13)
              .fontWeight(this.currentCity === city ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.currentCity === city ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY)
              .textAlign(TextAlign.Center)
              .padding({ left: 14, right: 14, top: 7, bottom: 7 })
              .margin({ right: 8, bottom: 8 })
              .backgroundColor(this.currentCity === city ? this.getTheme().primaryLightColor : '#F4F5F7')
              .borderRadius(8)
              .border({
                width: 1,
                color: this.currentCity === city ? this.getTheme().primaryColor : '#00000000'
              })
              .onClick((): void => {
                this.selectCityAndBack(city);
              })
          }, (city: string): string => `hot_${city}`)
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width(CommonConstants.FULL_PERCENT)
      .padding(12)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(CommonConstants.CARD_RADIUS)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding({ left: CommonConstants.PAGE_PADDING, right: 32, top: 10, bottom: 10 })
  }

  @Builder
  buildLetterGroupHeader(letter: string) {
    Row() {
      Text(letter)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().primaryColor)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(30)
    .padding({ left: 14, right: 32 })
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }

  @Builder
  buildSearchResultsList() {
    if (this.filteredCities.length === 0) {
      Column({ space: 10 }) {
        Image(resolveMedia('empty_order'))
          .width(88)
          .height(88)
          .objectFit(ImageFit.Contain)
        Text(`未找到包含「${this.searchKeyword}」的城市`)
          .fontSize(14)
          .fontColor(CommonConstants.TEXT_SECONDARY)
        Button('清空搜索')
          .fontSize(13)
          .fontColor('#FFFFFF')
          .backgroundColor(this.getTheme().primaryColor)
          .borderRadius(16)
          .height(34)
          .onClick((): void => {
            this.updateSearchKeyword('');
          })
      }
      .width(CommonConstants.FULL_PERCENT)
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else {
      List() {
        ForEach(this.filteredCities, (city: string, idx: number) => {
          ListItem() {
            Row() {
              Row({ space: 8 }) {
                Image(resolveMedia('ic_location'))
                  .width(15)
                  .height(15)
                  .fillColor(this.currentCity === city ? this.getTheme().primaryColor : CommonConstants.TEXT_MUTED)
                Text(city)
                  .fontSize(15)
                  .fontWeight(this.currentCity === city ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.currentCity === city ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY)
              }

              Blank()

              if (this.currentCity === city) {
                Text('当前城市')
                  .fontSize(11)
                  .fontColor(this.getTheme().primaryColor)
                  .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                  .backgroundColor(this.getTheme().primaryLightColor)
                  .borderRadius(10)
              }
            }
            .width(CommonConstants.FULL_PERCENT)
            .height(48)
            .padding({ left: 16, right: 16 })
            .backgroundColor(CommonConstants.CARD_BG_COLOR)
            .onClick((): void => {
              this.selectCityAndBack(city);
            })
          }
        }, (city: string, idx: number): string => `search_${idx}_${city}`)
      }
      .divider({ strokeWidth: 1, color: CommonConstants.DIVIDER_COLOR, startMargin: 16, endMargin: 16 })
      .width(CommonConstants.FULL_PERCENT)
      .layoutWeight(1)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
    }
  }

  build() {
    Column() {
      this.buildHeader()
      this.buildSearchBar()

      if (this.searchKeyword.trim().length > 0) {
        this.buildSearchResultsList()
      } else {
        Stack({ alignContent: Alignment.End }) {
          List({ scroller: this.cityListScroller }) {
            // Index 0: Current location + Hot cities
            ListItem() {
              this.buildLocationAndHotSection()
            }

            // Indices 1..N: A-Z grouped cities
            ForEach(CITY_GROUPS, (group: CityGroup) => {
              ListItemGroup({
                header: this.buildLetterGroupHeader(group.letter)
              }) {
                ForEach(group.cities, (city: string) => {
                  ListItem() {
                    Row() {
                      Text(city)
                        .fontSize(15)
                        .fontWeight(this.currentCity === city ? FontWeight.Bold : FontWeight.Normal)
                        .fontColor(
                          this.currentCity === city
                            ? this.getTheme().primaryColor
                            : CommonConstants.TEXT_PRIMARY
                        )
                      Blank()
                      if (this.currentCity === city) {
                        Image(resolveMedia('ic_check'))
                          .width(16)
                          .height(16)
                          .fillColor(this.getTheme().primaryColor)
                      }
                    }
                    .width(CommonConstants.FULL_PERCENT)
                    .height(46)
                    .padding({ left: 16, right: 36 })
                    .backgroundColor(CommonConstants.CARD_BG_COLOR)
                    .onClick((): void => {
                      this.selectCityAndBack(city);
                    })
                  }
                }, (city: string): string => `${group.letter}_${city}`)
              }
              .divider({
                strokeWidth: 1,
                color: CommonConstants.DIVIDER_COLOR,
                startMargin: 16,
                endMargin: 36
              })
            }, (group: CityGroup): string => group.letter)
          }
          .sticky(StickyStyle.Header)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .width(CommonConstants.FULL_PERCENT)
          .height(CommonConstants.FULL_PERCENT)
          .onScrollIndex((start: number): void => {
            const mappedIdx: number = Math.max(0, Math.min(CITY_LETTERS.length - 1, start - 1));
            this.selectedLetterIndex = mappedIdx;
          })

          // Right-edge A-Z AlphabetIndexer synced with List
          AlphabetIndexer({ arrayValue: CITY_LETTERS, selected: this.selectedLetterIndex })
            .selectedColor('#FFFFFF')
            .color(CommonConstants.TEXT_SECONDARY)
            .selectedBackgroundColor(this.getTheme().primaryColor)
            .popupColor(this.getTheme().primaryColor)
            .popupBackground('#F5FFFFFF')
            .usingPopup(true)
            .font({ size: 11, weight: FontWeight.Medium })
            .selectedFont({ size: 11, weight: FontWeight.Bold })
            .itemSize(18)
            .alignStyle(IndexerAlign.Right)
            .margin({ right: 4 })
            .onSelect((index: number): void => {
              this.selectedLetterIndex = index;
              this.cityListScroller.scrollToIndex(index + 1, true);
            })
        }
        .layoutWeight(1)
        .width(CommonConstants.FULL_PERCENT)
        .backgroundColor(CommonConstants.PAGE_BG_COLOR)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
    .backgroundColor(CommonConstants.PAGE_BG_COLOR)
  }
}
