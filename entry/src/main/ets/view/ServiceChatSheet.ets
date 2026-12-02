import { ChatMessage, ThemeId, ThemePalette } from '../model/MallModels';
import { CommonConstants, resolveMedia, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';

const FAQ_QUESTIONS: string[] = [
  '发货时间',
  '运费标准',
  '退换货政策',
  '优惠券使用',
  '正品保障'
];

@Component
export struct ServiceChatSheet {
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @Prop goodsTitle: string = '';
  @Prop shopName: string = '鸿蒙官方自营旗舰店';
  onClose: () => void = (): void => {};

  @State messages: ChatMessage[] = [];
  @State inputText: string = '';

  private listScroller: Scroller = new Scroller();
  private msgCounter: number = 1;
  private scrollTimerId: number = -1;

  aboutToDisappear(): void {
    if (this.scrollTimerId !== -1) {
      clearTimeout(this.scrollTimerId);
      this.scrollTimerId = -1;
    }
  }

  aboutToAppear(): void {
    const productHint: string = this.goodsTitle.length > 0
      ? `您正在咨询【${this.goodsTitle}】，`
      : '';
    const welcome: ChatMessage = {
      id: this.nextMsgId(),
      isUser: false,
      text: `您好！欢迎来到${this.shopName}。${productHint}请问有什么可以帮您？您也可以点击下方常见问题快速了解。`,
      time: this.formatNowTime()
    };
    this.messages = [welcome];
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private nextMsgId(): string {
    this.msgCounter += 1;
    return `chat_${Date.now()}_${this.msgCounter}`;
  }

  private pad2(n: number): string {
    return n < 10 ? `0${n}` : `${n}`;
  }

  private formatNowTime(): string {
    const now: Date = new Date();
    return `${this.pad2(now.getHours())}:${this.pad2(now.getMinutes())}`;
  }

  private generateReply(question: string): string {
    const q: string = question.trim();
    if (q.indexOf('发货') >= 0 || q.indexOf('物流') >= 0 || q.indexOf('快递') >= 0 || q.indexOf('多久') >= 0) {
      return '本店现货商品每日 18:00 前下单当天顺丰极速发出，核心城市支持次日达，您可以在“我的订单”中实时查看物流轨迹。';
    }
    if (q.indexOf('运费') >= 0 || q.indexOf('包邮') >= 0 || q.indexOf('邮费') >= 0) {
      return `单笔订单满 ¥${CommonConstants.FREE_SHIPPING_THRESHOLD} 全国免运费（顺丰直发）；未满 ¥${CommonConstants.FREE_SHIPPING_THRESHOLD} 仅收取 ¥${CommonConstants.STANDARD_SHIPPING_FEE} 标准运费。`;
    }
    if (q.indexOf('退') >= 0 || q.indexOf('换') >= 0 || q.indexOf('售后') >= 0 || q.indexOf('保修') >= 0) {
      return '支持 7 天无理由退换货与极速退款服务，质量问题享 1 年官方质保，退换货运费由官方运费险全额承担。';
    }
    if (q.indexOf('券') >= 0 || q.indexOf('满减') >= 0 || q.indexOf('优惠') >= 0 || q.indexOf('便宜') >= 0) {
      return '您可以在商品详情页点击“领券”或前往“领券中心”免费领取满减神券，结算时系统将自动为您匹配最大可用优惠，并享 30 天价保！';
    }
    if (q.indexOf('正品') >= 0 || q.indexOf('发票') >= 0 || q.indexOf('真伪') >= 0) {
      return `${this.shopName}郑重承诺 100% 官方正品保障，支持官网序列号查验与电子增值税发票开具。`;
    }
    if (q.indexOf('积分') >= 0 || q.indexOf('签到') >= 0) {
      return '每日签到可领取 +20 积分，下单与评价均可赚取额外积分，积分可在“积分商城”免费兑换专属好礼与无门槛神券！';
    }
    const targetName: string = this.goodsTitle.length > 0 ? `【${this.goodsTitle}】` : '该商品';
    return `已收到您的咨询！关于${targetName}目前现货充足、支持官方正品联保。如需了解发货时间、运费标准、退换货或优惠券信息，可直接点击下方快捷问题或继续留言。`;
  }

  private sendMessage(rawText: string): void {
    const clean: string = rawText.trim();
    if (clean.length === 0) {
      return;
    }

    const userMsg: ChatMessage = {
      id: this.nextMsgId(),
      isUser: true,
      text: clean,
      time: this.formatNowTime()
    };

    const botMsg: ChatMessage = {
      id: this.nextMsgId(),
      isUser: false,
      text: this.generateReply(clean),
      time: this.formatNowTime()
    };

    const nextList: ChatMessage[] = this.messages.slice();
    nextList.push(userMsg);
    nextList.push(botMsg);
    this.messages = nextList;
    this.inputText = '';

    if (this.scrollTimerId !== -1) {
      clearTimeout(this.scrollTimerId);
      this.scrollTimerId = -1;
    }
    this.scrollTimerId = setTimeout((): void => {
      this.listScroller.scrollToIndex(this.messages.length - 1, true);
      this.scrollTimerId = -1;
    }, 60);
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

      // Chat Bottom Sheet
      Column() {
        // Header
        Row() {
          Row({ space: 10 }) {
            Stack({ alignContent: Alignment.Center }) {
              Circle()
                .width(36)
                .height(36)
                .fill(this.getTheme().primaryLightColor)
              Image(resolveMedia('ic_service'))
                .width(20)
                .height(20)
                .fillColor(this.getTheme().primaryColor)
            }

            Column({ space: 2 }) {
              Text(this.shopName)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Row({ space: 6 }) {
                Circle()
                  .width(7)
                  .height(7)
                  .fill(CommonConstants.SUCCESS_COLOR)
                Text('在线客服 · 智能秒回')
                  .fontSize(11)
                  .fontColor(CommonConstants.TEXT_SECONDARY)
              }
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .layoutWeight(1)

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
        .padding({ left: 16, right: 16, top: 14, bottom: 12 })

        // Current Goods Banner
        if (this.goodsTitle.length > 0) {
          Row({ space: 8 }) {
            Text('咨询商品')
              .fontSize(11)
              .fontColor(this.getTheme().primaryColor)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor(this.getTheme().primaryLightColor)
              .borderRadius(4)
            Text(this.goodsTitle)
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_PRIMARY)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .backgroundColor('#FAFAFC')
        }

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)
          .strokeWidth(1)

        // Messages List
        List({ space: 12, scroller: this.listScroller }) {
          ForEach(this.messages, (msg: ChatMessage) => {
            ListItem() {
              if (msg.isUser) {
                Row() {
                  Blank()
                  Column({ space: 4 }) {
                    Text(msg.text)
                      .fontSize(13)
                      .fontColor('#FFFFFF')
                      .lineHeight(20)
                      .padding({ left: 12, right: 12, top: 9, bottom: 9 })
                      .backgroundColor(this.getTheme().primaryColor)
                      .borderRadius({ topLeft: 14, topRight: 4, bottomLeft: 14, bottomRight: 14 })
                      .constraintSize({ maxWidth: '78%' })

                    Text(msg.time)
                      .fontSize(10)
                      .fontColor(CommonConstants.TEXT_MUTED)
                  }
                  .alignItems(HorizontalAlign.End)
                }
                .width(CommonConstants.FULL_PERCENT)
              } else {
                Row({ space: 8 }) {
                  Stack({ alignContent: Alignment.Center }) {
                    Circle()
                      .width(30)
                      .height(30)
                      .fill(this.getTheme().primaryLightColor)
                    Image(resolveMedia('ic_service'))
                      .width(16)
                      .height(16)
                      .fillColor(this.getTheme().primaryColor)
                  }

                  Column({ space: 4 }) {
                    Text(msg.text)
                      .fontSize(13)
                      .fontColor(CommonConstants.TEXT_PRIMARY)
                      .lineHeight(20)
                      .padding({ left: 12, right: 12, top: 9, bottom: 9 })
                      .backgroundColor(CommonConstants.CARD_BG_COLOR)
                      .borderRadius({ topLeft: 4, topRight: 14, bottomLeft: 14, bottomRight: 14 })
                      .constraintSize({ maxWidth: '78%' })

                    Text(msg.time)
                      .fontSize(10)
                      .fontColor(CommonConstants.TEXT_MUTED)
                  }
                  .alignItems(HorizontalAlign.Start)
                }
                .width(CommonConstants.FULL_PERCENT)
                .alignItems(VerticalAlign.Top)
              }
            }
          }, (msg: ChatMessage): string => msg.id)
        }
        .width(CommonConstants.FULL_PERCENT)
        .layoutWeight(1)
        .backgroundColor(CommonConstants.PAGE_BG_COLOR)
        .padding({ left: 14, right: 14, top: 12, bottom: 12 })
        .scrollBar(BarState.Auto)

        // FAQ Quick Reply Chips
        Scroll() {
          Row({ space: 8 }) {
            ForEach(FAQ_QUESTIONS, (faq: string, idx: number) => {
              Text(faq)
                .fontSize(12)
                .fontColor(this.getTheme().primaryColor)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor(this.getTheme().primaryLightColor)
                .borderRadius(14)
                .onClick((): void => {
                  this.sendMessage(faq);
                })
            }, (faq: string, idx: number): string => `faq_${idx}_${faq}`)
          }
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width(CommonConstants.FULL_PERCENT)
        .backgroundColor(CommonConstants.CARD_BG_COLOR)

        // Input Composer
        Row({ space: 10 }) {
          TextInput({ text: this.inputText, placeholder: '请输入您想咨询的问题...' })
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .backgroundColor(CommonConstants.PAGE_BG_COLOR)
            .borderRadius(20)
            .padding({ left: 14, right: 14 })
            .enterKeyType(EnterKeyType.Send)
            .onChange((val: string): void => {
              this.inputText = val;
            })
            .onSubmit((): void => {
              this.sendMessage(this.inputText);
            })

          Text('发送')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .width(64)
            .height(40)
            .textAlign(TextAlign.Center)
            .borderRadius(20)
            .backgroundColor(
              this.inputText.trim().length > 0 ? this.getTheme().primaryColor : CommonConstants.TEXT_MUTED
            )
            .onClick((): void => {
              this.sendMessage(this.inputText);
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 14, right: 14, top: 6, bottom: 16 })
        .backgroundColor(CommonConstants.CARD_BG_COLOR)
      }
      .width(CommonConstants.FULL_PERCENT)
      .height('78%')
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
      .shadow({ radius: 16, color: '#26000000', offsetX: 0, offsetY: -4 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
