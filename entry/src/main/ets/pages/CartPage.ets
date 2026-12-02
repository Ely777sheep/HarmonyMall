import { router } from '@kit.ArkUI';
import { StorageKeys } from '../common/CommonConstants';
import { CartComponent } from '../view/CartComponent';

@Entry
@Component
struct CartPage {
  build() {
    Column() {
      CartComponent({
        showBackHeader: true,
        onGoShopping: (): void => {
          AppStorage.setOrCreate<number>(StorageKeys.MAIN_TAB_INDEX, 0);
          router.back();
        }
      })
    }
    .width('100%')
    .height('100%')
  }
}
