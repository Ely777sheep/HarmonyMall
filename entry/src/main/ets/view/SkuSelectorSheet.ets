import { promptAction } from '@kit.ArkUI';
import { GoodsItem, SkuOption, ThemeId, ThemePalette } from '../model/MallModels';
import { CommonConstants, formatPrice, resolveMedia, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';

@Component
export struct SkuSelectorSheet {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @Prop goods: GoodsItem = new GoodsItem();
  @Prop actionMode: string = 'both';
  onClose: () => void = (): void => {};
  onAddCart: (sku: SkuOption, quantity: number) => void = (): void => {};
  onBuyNow: (sku: SkuOption, quantity: number) => void = (): void => {};

  @State selectedColor: string = '';
  @State selectedEdition: string = '';
  @State quantity: number = 1;

  aboutToAppear(): void {
    if (this.goods.colors.length > 0) {
      this.selectedColor = this.goods.colors[0];
    } else if (this.goods.skus.length > 0) {
      this.selectedColor = this.goods.skus[0].color;
    }

    if (this.goods.editions.length > 0) {
      this.selectedEdition = this.goods.editions[0];
    } else if (this.goods.skus.length > 0) {
      this.selectedEdition = this.goods.skus[0].edition;
    }
    this.quantity = 1;
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getCurrentSku(): SkuOption {
    for (let i: number = 0; i < this.goods.skus.length; i++) {
      const sku: SkuOption = this.goods.skus[i];
      if (sku.color === this.selectedColor && sku.edition === this.selectedEdition) {
        return sku;
      }
    }
    if (this.goods.skus.length > 0) {
      return this.goods.skus[0];
    }
    const fallback: SkuOption = {
      skuId: `${this.goods.id}_default`,
      color: this.selectedColor.length > 0 ? this.selectedColor : '经典款',
      edition: this.selectedEdition.length > 0 ? this.selectedEdition : '官方标配',
      price: this.goods.price,
      stock: this.goods.stock
    };
    return fallback;
  }

  private getMaxStock(): number {
    const sku: SkuOption = this.getCurrentSku();
    return sku.stock > 0 ? sku.stock : 0;
  }

  private selectColor(color: string): void {
    this.selectedColor = color;
    const maxStock: number = this.getMaxStock();
    if (maxStock > 0 && this.quantity > maxStock) {
      this.quantity = maxStock;
    }
  }

  private selectEdition(edition: string): void {
    this.selectedEdition = edition;
    const maxStock: number = this.getMaxStock();
    if (maxStock > 0 && this.quantity > maxStock) {
      this.quantity = maxStock;
    }
  }

  private decreaseQuantity(): void {
    if (this.quantity > 1) {
      this.quantity -= 1;
    }
  }

  private increaseQuantity(): void {
    const maxStock: number = this.getMaxStock();
    if (maxStock <= 0) {
      promptAction.showToast({ message: '当前规格暂时缺货', duration: 1500 });
      return;
    }
    if (this.quantity < maxStock) {
      this.quantity += 1;
    } else {
      promptAction.showToast({ message: `最多可购买 ${maxStock} 件`, duration: 1500 });
    }
  }

  private handleAddCart(): void {
    const sku: SkuOption = this.getCurrentSku();
    if (sku.stock <= 0) {
      promptAction.showToast({ message: '该规格已售罄，请选择其他规格', duration: 1500 });
      return;
    }
    this.onAddCart(sku, this.quantity);
  }

  private handleBuyNow(): void {
    const sku: SkuOption = this.getCurrentSku();
    if (sku.stock <= 0) {
      promptAction.showToast({ message: '该规格已售罄，请选择其他规格', duration: 1500 });
      return;
    }
    this.onBuyNow(sku, this.quantity);
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // Dimmed backdrop
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#88000000')
        .onClick((): void => {
          this.onClose();
        })

      // Bottom Sheet Panel
      Column() {
        // Product Header Summary
        Row() {
          Image(resolveMedia(this.goods.imageName))
            .width(88)
            .height(88)
            .borderRadius(10)
            .objectFit(ImageFit.Cover)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)

          Column({ space: 6 }) {
            Row({ space: 6 }) {
              Text(`¥${formatPrice(this.getCurrentSku().price)}`)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.getTheme().priceColor)

              if (this.goods.originalPrice > this.getCurrentSku().price) {
                Text(`¥${formatPrice(this.goods.originalPrice)}`)
                  .fontSize(12)
                  .fontColor(CommonConstants.TEXT_MUTED)
                  .decoration({ type: TextDecorationType.LineThrough, color: CommonConstants.TEXT_MUTED })
              }
            }
            .alignItems(VerticalAlign.Bottom)

            Text(`库存 ${this.getCurrentSku().stock} 件`)
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_SECONDARY)

            Text(`已选：${this.getCurrentSku().color} / ${this.getCurrentSku().edition}`)
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_PRIMARY)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 12 })

          Text('✕')
            .fontSize(18)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .width(32)
            .height(32)
            .textAlign(TextAlign.Center)
            .borderRadius(16)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .onClick((): void => {
              this.onClose();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .alignItems(VerticalAlign.Top)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)
          .strokeWidth(1)

        // Scrollable SKU Options
        Scroll() {
          Column({ space: 18 }) {
            // Color selector
            if (this.goods.colors.length > 0) {
              Column({ space: 10 }) {
                Text('颜色分类')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)

                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.goods.colors, (color: string, idx: number) => {
                    Text(color)
                      .fontSize(13)
                      .fontColor(
                        this.selectedColor === color ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY
                      )
                      .fontWeight(this.selectedColor === color ? FontWeight.Medium : FontWeight.Normal)
                      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                      .backgroundColor(
                        this.selectedColor === color ? this.getTheme().primaryLightColor : CommonConstants.PAGE_BG_COLOR
                      )
                      .borderRadius(8)
                      .border({
                        width: 1,
                        color: this.selectedColor === color ? this.getTheme().primaryColor : '#00000000'
                      })
                      .margin({ right: 10, bottom: 10 })
                      .onClick((): void => {
                        this.selectColor(color);
                      })
                  }, (color: string, idx: number): string => `color_${idx}_${color}`)
                }
                .width(CommonConstants.FULL_PERCENT)
              }
              .width(CommonConstants.FULL_PERCENT)
              .alignItems(HorizontalAlign.Start)
            }

            // Edition selector
            if (this.goods.editions.length > 0) {
              Column({ space: 10 }) {
                Text('版本规格')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)

                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.goods.editions, (edition: string, idx: number) => {
                    Text(edition)
                      .fontSize(13)
                      .fontColor(
                        this.selectedEdition === edition ? this.getTheme().primaryColor : CommonConstants.TEXT_PRIMARY
                      )
                      .fontWeight(this.selectedEdition === edition ? FontWeight.Medium : FontWeight.Normal)
                      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                      .backgroundColor(
                        this.selectedEdition === edition
                          ? this.getTheme().primaryLightColor
                          : CommonConstants.PAGE_BG_COLOR
                      )
                      .borderRadius(8)
                      .border({
                        width: 1,
                        color: this.selectedEdition === edition ? this.getTheme().primaryColor : '#00000000'
                      })
                      .margin({ right: 10, bottom: 10 })
                      .onClick((): void => {
                        this.selectEdition(edition);
                      })
                  }, (edition: string, idx: number): string => `edition_${idx}_${edition}`)
                }
                .width(CommonConstants.FULL_PERCENT)
              }
              .width(CommonConstants.FULL_PERCENT)
              .alignItems(HorizontalAlign.Start)
            }

            // Quantity stepper row
            Row() {
              Column({ space: 2 }) {
                Text('购买数量')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)
                Text(`单次最多可选 ${this.getMaxStock()} 件`)
                  .fontSize(11)
                  .fontColor(CommonConstants.TEXT_MUTED)
              }
              .alignItems(HorizontalAlign.Start)

              Blank()

              Row() {
                Text('−')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.quantity > 1 ? CommonConstants.TEXT_PRIMARY : CommonConstants.TEXT_MUTED)
                  .width(34)
                  .height(32)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(CommonConstants.PAGE_BG_COLOR)
                  .borderRadius({ topLeft: 8, bottomLeft: 8 })
                  .onClick((): void => {
                    this.decreaseQuantity();
                  })

                Text(`${this.quantity}`)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(CommonConstants.TEXT_PRIMARY)
                  .width(44)
                  .height(32)
                  .textAlign(TextAlign.Center)
                  .backgroundColor('#FAFAFB')

                Text('+')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(
                    this.quantity < this.getMaxStock() ? CommonConstants.TEXT_PRIMARY : CommonConstants.TEXT_MUTED
                  )
                  .width(34)
                  .height(32)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(CommonConstants.PAGE_BG_COLOR)
                  .borderRadius({ topRight: 8, bottomRight: 8 })
                  .onClick((): void => {
                    this.increaseQuantity();
                  })
              }
              .border({ width: 1, color: CommonConstants.DIVIDER_COLOR })
              .borderRadius(8)
            }
            .width(CommonConstants.FULL_PERCENT)
            .alignItems(VerticalAlign.Center)
            .padding({ top: 4, bottom: 8 })
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 16, right: 16, top: 14, bottom: 16 })
        }
        .constraintSize({ maxHeight: 340 })
        .scrollBar(BarState.Auto)

        // Action Buttons
        Row({ space: 10 }) {
          if (this.actionMode === 'cart') {
            Text('确认加入购物车')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(44)
              .borderRadius(22)
              .backgroundColor(this.getTheme().primaryColor)
              .onClick((): void => {
                this.handleAddCart();
              })
          } else if (this.actionMode === 'buy') {
        Text(`立即购买 ¥${formatPrice(this.getCurrentSku().price * this.quantity)}`)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(44)
              .borderRadius(22)
              .backgroundColor(this.getTheme().primaryColor)
              .onClick((): void => {
                this.handleBuyNow();
              })
          } else {
            Text('加入购物车')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(44)
              .borderRadius(22)
              .backgroundColor(this.getTheme().accentColor)
              .onClick((): void => {
                this.handleAddCart();
              })

            Text('立即购买')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .height(44)
              .borderRadius(22)
              .backgroundColor(this.getTheme().primaryColor)
              .onClick((): void => {
                this.handleBuyNow();
              })
          }
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 10, bottom: 18 })
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
      .shadow({ radius: 16, color: '#26000000', offsetX: 0, offsetY: -4 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
