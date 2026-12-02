import { router, promptAction } from '@kit.ArkUI';
import {
  AddressItem,
  AddressRouteParams,
  ThemeId,
  ThemePalette
} from '../model/MallModels';
import { CommonConstants, StorageKeys, resolveMedia, isValidPhone } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { MallStore } from '../viewmodel/MallStore';

interface RegionPreset {
  label: string;
  province: string;
  city: string;
  district: string;
}

@Entry
@Component
struct AddressManagePage {
  @StorageProp(StorageKeys.ADDRESSES) addresses: AddressItem[] = [];
  @StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED;
  @StorageProp(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID) selectedCheckoutAddressId: string = '';

  @State selectMode: boolean = false;
  @State currentSelectedId: string = '';

  @State showFormModal: boolean = false;
  @State editingId: string = '';
  @State formReceiverName: string = '';
  @State formPhone: string = '';
  @State formProvince: string = '';
  @State formCity: string = '';
  @State formDistrict: string = '';
  @State formDetailAddress: string = '';
  @State formTag: string = '家';
  @State formIsDefault: boolean = false;

  @State pendingDeleteId: string = '';

  private readonly tagOptions: string[] = ['家', '公司', '学校', '其他'];
  private readonly regionPresets: RegionPreset[] = [
    { label: '北京海淀', province: '北京市', city: '北京市', district: '海淀区' },
    { label: '上海浦东', province: '上海市', city: '上海市', district: '浦东新区' },
    { label: '深圳南山', province: '广东省', city: '深圳市', district: '南山区' },
    { label: '杭州西湖', province: '浙江省', city: '杭州市', district: '西湖区' }
  ];

  aboutToAppear(): void {
    const params: AddressRouteParams | undefined = router.getParams() as AddressRouteParams | undefined;
    if (params !== undefined && params !== null) {
      this.selectMode = params.selectMode === true;
      if (params.currentSelectedId !== undefined && params.currentSelectedId.length > 0) {
        this.currentSelectedId = params.currentSelectedId;
      } else {
        this.currentSelectedId = this.selectedCheckoutAddressId;
      }
    } else {
      this.currentSelectedId = this.selectedCheckoutAddressId;
    }
  }

  private getTheme(): ThemePalette {
    return ThemeManager.getPalette(this.themeId);
  }

  private getTagBgColor(tag: string): string {
    switch (tag) {
      case '家':
        return '#FFF1F0';
      case '公司':
        return '#E8F1FF';
      case '学校':
        return '#ECFDF3';
      default:
        return '#F2F4F7';
    }
  }

  private getTagTextColor(tag: string): string {
    switch (tag) {
      case '家':
        return '#E53935';
      case '公司':
        return '#0A59F7';
      case '学校':
        return '#0F8B5F';
      default:
        return '#475467';
    }
  }

  private openAddModal(): void {
    this.editingId = '';
    this.formReceiverName = '';
    this.formPhone = '';
    this.formProvince = '北京市';
    this.formCity = '北京市';
    this.formDistrict = '海淀区';
    this.formDetailAddress = '';
    this.formTag = '家';
    this.formIsDefault = this.addresses.length === 0;
    this.showFormModal = true;
  }

  private openEditModal(addr: AddressItem): void {
    this.editingId = addr.id;
    this.formReceiverName = addr.receiverName;
    this.formPhone = addr.phone;
    this.formProvince = addr.province;
    this.formCity = addr.city;
    this.formDistrict = addr.district;
    this.formDetailAddress = addr.detailAddress;
    this.formTag = addr.tag.length > 0 ? addr.tag : '家';
    this.formIsDefault = addr.isDefault;
    this.showFormModal = true;
  }

  private applyRegionPreset(preset: RegionPreset): void {
    this.formProvince = preset.province;
    this.formCity = preset.city;
    this.formDistrict = preset.district;
  }

  private handleSaveAddress(): void {
    const cleanName: string = this.formReceiverName.trim();
    const cleanPhone: string = this.formPhone.trim();
    const cleanProvince: string = this.formProvince.trim();
    const cleanCity: string = this.formCity.trim();
    const cleanDistrict: string = this.formDistrict.trim();
    const cleanDetail: string = this.formDetailAddress.trim();

    if (cleanName.length === 0) {
      promptAction.showToast({ message: '请输入收货人姓名' });
      return;
    }
    if (!isValidPhone(cleanPhone)) {
      promptAction.showToast({ message: '请输入有效的联系电话' });
      return;
    }
    if (cleanProvince.length === 0 || cleanCity.length === 0 || cleanDistrict.length === 0) {
      promptAction.showToast({ message: '请填写完整的省市区信息' });
      return;
    }
    if (cleanDetail.length < 3) {
      promptAction.showToast({ message: '请输入详细的街道门牌号' });
      return;
    }

    const toSave: AddressItem = {
      id: this.editingId,
      receiverName: cleanName,
      phone: cleanPhone,
      province: cleanProvince,
      city: cleanCity,
      district: cleanDistrict,
      detailAddress: cleanDetail,
      tag: this.formTag,
      isDefault: this.formIsDefault
    };
    MallStore.saveAddress(toSave);
    this.showFormModal = false;
    promptAction.showToast({ message: this.editingId.length > 0 ? '收货地址已更新' : '新收货地址已保存' });
  }

  private handleSelectAddress(addr: AddressItem): void {
    if (!this.selectMode) {
      return;
    }
    this.currentSelectedId = addr.id;
    AppStorage.setOrCreate<string>(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID, addr.id);
    promptAction.showToast({ message: `已选择收货人：${addr.receiverName}` });
    router.back();
  }

  private handleSetDefault(addr: AddressItem): void {
    if (addr.isDefault) {
      promptAction.showToast({ message: '当前已是默认收货地址' });
      return;
    }
    MallStore.setDefaultAddress(addr.id);
    promptAction.showToast({ message: '已设为默认收货地址' });
  }

  private confirmDeleteAddress(): void {
    if (this.pendingDeleteId.length === 0) {
      return;
    }
    MallStore.deleteAddress(this.pendingDeleteId);
    this.pendingDeleteId = '';
    promptAction.showToast({ message: '收货地址已删除' });
  }

  @Builder
  buildTopBar() {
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

      Text(this.selectMode ? '选择收货地址' : '收货地址管理')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.getTheme().headerTextColor)
        .margin({ left: 6 })

      Blank()

      if (this.selectMode) {
        Text('点击即可选中')
          .fontSize(12)
          .fontColor(this.getTheme().headerTextColor)
          .opacity(0.9)
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.HEADER_HEIGHT)
    .padding({ left: 10, right: 14 })
    .backgroundColor(this.getTheme().headerBgColor)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildAddressItemCard(addr: AddressItem) {
    Column() {
      Row() {
        Column() {
          Row({ space: 6 }) {
            Text(addr.receiverName)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Text(addr.phone)
              .fontSize(14)
              .fontColor(CommonConstants.TEXT_SECONDARY)

            if (addr.tag.length > 0) {
              Text(addr.tag)
                .fontSize(10)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.getTagTextColor(addr.tag))
                .backgroundColor(this.getTagBgColor(addr.tag))
                .borderRadius(4)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            }

            if (addr.isDefault) {
              Text('默认')
                .fontSize(10)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .backgroundColor(this.getTheme().primaryColor)
                .borderRadius(4)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            }
          }
          .alignItems(VerticalAlign.Center)

          Text(`${addr.province}${addr.city}${addr.district} ${addr.detailAddress}`)
            .fontSize(13)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .lineHeight(19)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (this.selectMode && this.currentSelectedId === addr.id) {
          Column() {
            Image(resolveMedia('ic_check'))
              .width(14)
              .height(14)
              .fillColor('#FFFFFF')
          }
          .width(24)
          .height(24)
          .borderRadius(12)
          .backgroundColor(this.getTheme().primaryColor)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .margin({ left: 10 })
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .alignItems(VerticalAlign.Center)
      .onClick((): void => {
        if (this.selectMode) {
          this.handleSelectAddress(addr);
        }
      })

      Divider()
        .color(CommonConstants.DIVIDER_COLOR)
        .margin({ top: 12, bottom: 10 })

      Row() {
        Row() {
          Column() {
            if (addr.isDefault) {
              Image(resolveMedia('ic_check'))
                .width(10)
                .height(10)
                .fillColor('#FFFFFF')
            }
          }
          .width(18)
          .height(18)
          .borderRadius(9)
          .backgroundColor(addr.isDefault ? this.getTheme().primaryColor : '#FFFFFF')
          .border({
            width: addr.isDefault ? 0 : 1.5,
            color: '#CBD5E1'
          })
          .justifyContent(FlexAlign.Center)
          .margin({ right: 6 })

          Text(addr.isDefault ? '已设默认' : '设为默认')
            .fontSize(12)
            .fontColor(addr.isDefault ? this.getTheme().primaryColor : CommonConstants.TEXT_SECONDARY)
        }
        .onClick((): void => {
          this.handleSetDefault(addr);
        })

        Blank()

        Row({ space: 16 }) {
          Row() {
            Image(resolveMedia('ic_edit'))
              .width(14)
              .height(14)
              .fillColor(CommonConstants.TEXT_SECONDARY)
              .margin({ right: 4 })
            Text('编辑')
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_SECONDARY)
          }
          .onClick((): void => {
            this.openEditModal(addr);
          })

          Row() {
            Image(resolveMedia('ic_delete'))
              .width(14)
              .height(14)
              .fillColor(CommonConstants.DANGER_COLOR)
              .margin({ right: 4 })
            Text('删除')
              .fontSize(12)
              .fontColor(CommonConstants.DANGER_COLOR)
          }
          .onClick((): void => {
            this.pendingDeleteId = addr.id;
          })
        }
      }
      .width(CommonConstants.FULL_PERCENT)
      .alignItems(VerticalAlign.Center)
    }
    .width(CommonConstants.FULL_PERCENT)
    .padding(14)
    .backgroundColor(CommonConstants.CARD_BG_COLOR)
    .borderRadius(CommonConstants.CARD_RADIUS)
    .border({
      width: this.selectMode && this.currentSelectedId === addr.id ? 1.5 : 0,
      color: this.getTheme().primaryColor
    })
  }

  @Builder
  buildFormModal() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.showFormModal = false;
        })

      Column() {
        Row() {
          Text(this.editingId.length > 0 ? '编辑收货地址' : '新增收货地址')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.TEXT_PRIMARY)

          Blank()

          Text('取消')
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_SECONDARY)
            .onClick((): void => {
              this.showFormModal = false;
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 16, bottom: 12 })

        Divider()
          .color(CommonConstants.DIVIDER_COLOR)

        Scroll() {
          Column({ space: 12 }) {
            // Receiver name
            Row() {
              Text('收货人')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .width(72)
              TextInput({ placeholder: '请输入收货人姓名', text: this.formReceiverName })
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .backgroundColor('#F8F9FB')
                .borderRadius(8)
                .padding({ left: 10, right: 10 })
                .onChange((val: string): void => {
                  this.formReceiverName = val;
                })
            }
            .width(CommonConstants.FULL_PERCENT)

            // Phone
            Row() {
              Text('手机号码')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .width(72)
              TextInput({ placeholder: '请输入11位手机号', text: this.formPhone })
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .type(InputType.PhoneNumber)
                .backgroundColor('#F8F9FB')
                .borderRadius(8)
                .padding({ left: 10, right: 10 })
                .onChange((val: string): void => {
                  this.formPhone = val;
                })
            }
            .width(CommonConstants.FULL_PERCENT)

            // Quick region presets
            Row({ space: 6 }) {
              Text('快捷填充:')
                .fontSize(12)
                .fontColor(CommonConstants.TEXT_MUTED)
              ForEach(this.regionPresets, (preset: RegionPreset): void => {
                Text(preset.label)
                  .fontSize(11)
                  .fontColor(this.getTheme().primaryColor)
                  .backgroundColor(this.getTheme().primaryLightColor)
                  .borderRadius(10)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .onClick((): void => {
                    this.applyRegionPreset(preset);
                  })
              }, (preset: RegionPreset): string => `preset_${preset.label}`)
            }
            .width(CommonConstants.FULL_PERCENT)

            // Province / City / District
            Row({ space: 8 }) {
              TextInput({ placeholder: '省/直辖市', text: this.formProvince })
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .backgroundColor('#F8F9FB')
                .borderRadius(8)
                .padding({ left: 8, right: 8 })
                .onChange((val: string): void => {
                  this.formProvince = val;
                })

              TextInput({ placeholder: '城市', text: this.formCity })
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .backgroundColor('#F8F9FB')
                .borderRadius(8)
                .padding({ left: 8, right: 8 })
                .onChange((val: string): void => {
                  this.formCity = val;
                })

              TextInput({ placeholder: '区/县', text: this.formDistrict })
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .backgroundColor('#F8F9FB')
                .borderRadius(8)
                .padding({ left: 8, right: 8 })
                .onChange((val: string): void => {
                  this.formDistrict = val;
                })
            }
            .width(CommonConstants.FULL_PERCENT)

            // Detail address
            Row() {
              Text('详细地址')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .width(72)
              TextInput({ placeholder: '街道、小区、楼栋及门牌号', text: this.formDetailAddress })
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .backgroundColor('#F8F9FB')
                .borderRadius(8)
                .padding({ left: 10, right: 10 })
                .onChange((val: string): void => {
                  this.formDetailAddress = val;
                })
            }
            .width(CommonConstants.FULL_PERCENT)

            // Tag chips
            Row() {
              Text('地址标签')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_PRIMARY)
                .width(72)

              Row({ space: 8 }) {
                ForEach(this.tagOptions, (tag: string): void => {
                  Text(tag)
                    .fontSize(12)
                    .fontWeight(this.formTag === tag ? FontWeight.Bold : FontWeight.Normal)
                    .fontColor(this.formTag === tag ? '#FFFFFF' : CommonConstants.TEXT_SECONDARY)
                    .backgroundColor(this.formTag === tag ? this.getTheme().primaryColor : '#F2F4F7')
                    .borderRadius(14)
                    .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                    .onClick((): void => {
                      this.formTag = tag;
                    })
                }, (tag: string): string => `addr_tag_${tag}`)
              }
            }
            .width(CommonConstants.FULL_PERCENT)
            .alignItems(VerticalAlign.Center)

            // Default toggle
            Row() {
              Text('设为默认收货地址')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_PRIMARY)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.formIsDefault })
                .selectedColor(this.getTheme().primaryColor)
                .onChange((isOn: boolean): void => {
                  this.formIsDefault = isOn;
                })
            }
            .width(CommonConstants.FULL_PERCENT)
            .padding({ top: 4, bottom: 4 })

            Button('保存收货地址')
              .width(CommonConstants.FULL_PERCENT)
              .height(44)
              .borderRadius(22)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getTheme().primaryColor)
              .margin({ top: 6, bottom: 12 })
              .onClick((): void => {
                this.handleSaveAddress();
              })
          }
          .width(CommonConstants.FULL_PERCENT)
          .padding(16)
        }
        .constraintSize({ maxHeight: 460 })
        .scrollBar(BarState.Off)
      }
      .width(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius({ topLeft: 20, topRight: 20 })
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  @Builder
  buildDeleteConfirmModal() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(CommonConstants.FULL_PERCENT)
        .height(CommonConstants.FULL_PERCENT)
        .backgroundColor('#80000000')
        .onClick((): void => {
          this.pendingDeleteId = '';
        })

      Column() {
        Text('删除收货地址')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.TEXT_PRIMARY)

        Text('确定要删除这条收货地址吗？删除后无法恢复。')
          .fontSize(13)
          .fontColor(CommonConstants.TEXT_SECONDARY)
          .margin({ top: 10, bottom: 18 })
          .textAlign(TextAlign.Center)

        Row({ space: 12 }) {
          Button('取消')
            .layoutWeight(1)
            .height(40)
            .borderRadius(20)
            .fontSize(14)
            .fontColor(CommonConstants.TEXT_PRIMARY)
            .backgroundColor('#F2F4F7')
            .onClick((): void => {
              this.pendingDeleteId = '';
            })

          Button('确认删除')
            .layoutWeight(1)
            .height(40)
            .borderRadius(20)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(CommonConstants.DANGER_COLOR)
            .onClick((): void => {
              this.confirmDeleteAddress();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
      }
      .width('82%')
      .padding(20)
      .backgroundColor(CommonConstants.CARD_BG_COLOR)
      .borderRadius(16)
      .alignItems(HorizontalAlign.Center)
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }

  build() {
    Stack() {
      Column() {
        this.buildTopBar()

        if (this.addresses.length === 0) {
          Column() {
            Image(resolveMedia('empty_order'))
              .width(140)
              .height(120)
              .objectFit(ImageFit.Contain)
              .margin({ top: 60, bottom: 12 })

            Text('还没有收货地址')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.TEXT_PRIMARY)

            Text('点击下方按钮添加您的常用收货地址')
              .fontSize(13)
              .fontColor(CommonConstants.TEXT_SECONDARY)
              .margin({ top: 6 })
          }
          .layoutWeight(1)
          .width(CommonConstants.FULL_PERCENT)
          .alignItems(HorizontalAlign.Center)
        } else {
          List({ space: 10 }) {
            ForEach(this.addresses, (addr: AddressItem): void => {
              ListItem() {
                this.buildAddressItemCard(addr)
              }
            }, (addr: AddressItem): string => `addr_${addr.id}_${addr.receiverName}_${addr.phone}_${addr.tag}_${addr.isDefault}_${addr.detailAddress}_${this.currentSelectedId === addr.id}`)
          }
          .layoutWeight(1)
          .width(CommonConstants.FULL_PERCENT)
          .padding({ left: 12, right: 12, top: 12, bottom: 16 })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }

        // Bottom Add button
        Row() {
          Button('+ 新增收货地址')
            .width(CommonConstants.FULL_PERCENT)
            .height(44)
            .borderRadius(22)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getTheme().primaryColor)
            .onClick((): void => {
              this.openAddModal();
            })
        }
        .width(CommonConstants.FULL_PERCENT)
        .padding({ left: 16, right: 16, top: 10, bottom: 14 })
        .backgroundColor(CommonConstants.CARD_BG_COLOR)
        .border({ width: { top: 1 }, color: CommonConstants.DIVIDER_COLOR })
      }
      .width(CommonConstants.FULL_PERCENT)
      .height(CommonConstants.FULL_PERCENT)
      .backgroundColor(CommonConstants.PAGE_BG_COLOR)

      if (this.showFormModal) {
        this.buildFormModal()
      }

      if (this.pendingDeleteId.length > 0) {
        this.buildDeleteConfirmModal()
      }
    }
    .width(CommonConstants.FULL_PERCENT)
    .height(CommonConstants.FULL_PERCENT)
  }
}
