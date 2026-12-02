import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  ActivityMode,
  AddressItem,
  CartItem,
  CouponItem,
  FootprintItem,
  GoodsCategory,
  GoodsItem,
  LogisticsNode,
  OrderGoodsSnapshot,
  OrderItem,
  OrderStatus,
  PaymentMethod,
  ProductReview,
  SkuOption,
  SortType,
  ThemeId,
  UserProfile
} from '../model/MallModels';
import { CommonConstants, PrefKeys, StorageKeys } from '../common/CommonConstants';
import { ThemeManager } from '../common/ThemeManager';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { WindowPrivacyUtil } from '../utils/WindowPrivacyUtil';
import { Logger } from '../utils/Logger';
import { AccountUtil } from '../utils/AccountUtil';
import {
  ALL_COUPONS,
  createDefaultUserProfile,
  createSeedAddresses,
  createSeedCartItems,
  createSeedOrders,
  createSeedReviews,
  INITIAL_GOODS_LIST
} from './InitialData';

const TAG: string = 'MallStore';

export class MallStore {
  private static defaultsInitialized: boolean = false;
  private static orderSeqCounter: number = 200;

  private static pad2(num: number): string {
    return num < 10 ? `0${num}` : `${num}`;
  }

  private static getTodayDateString(): string {
    const now: Date = new Date();
    const y: number = now.getFullYear();
    const m: string = MallStore.pad2(now.getMonth() + 1);
    const d: string = MallStore.pad2(now.getDate());
    return `${y}-${m}-${d}`;
  }

  private static getNowDateTimeString(): string {
    const now: Date = new Date();
    const datePart: string = MallStore.getTodayDateString();
    const hh: string = MallStore.pad2(now.getHours());
    const mm: string = MallStore.pad2(now.getMinutes());
    return `${datePart} ${hh}:${mm}`;
  }

  private static getYesterdayDateString(): string {
    const now: Date = new Date();
    now.setDate(now.getDate() - 1);
    const y: number = now.getFullYear();
    const m: string = MallStore.pad2(now.getMonth() + 1);
    const d: string = MallStore.pad2(now.getDate());
    return `${y}-${m}-${d}`;
  }

  private static computeCartTotalCount(items: CartItem[]): number {
    let total: number = 0;
    for (let i: number = 0; i < items.length; i++) {
      total += items[i].quantity;
    }
    return total;
  }

  private static cloneAddress(src: AddressItem): AddressItem {
    const copy: AddressItem = {
      id: src.id,
      receiverName: src.receiverName,
      phone: src.phone,
      province: src.province,
      city: src.city,
      district: src.district,
      detailAddress: src.detailAddress,
      tag: src.tag,
      isDefault: src.isDefault
    };
    return copy;
  }

  private static cloneUserProfile(src: UserProfile): UserProfile {
    const copy: UserProfile = {
      isLoggedIn: src.isLoggedIn,
      username: src.username,
      nickname: src.nickname,
      email: src.email,
      phone: src.phone,
      signature: src.signature,
      vipLevel: src.vipLevel,
      points: src.points,
      balance: src.balance,
      checkInStreak: src.checkInStreak,
      lastCheckInDate: src.lastCheckInDate
    };
    return copy;
  }

  private static cloneCartItem(src: CartItem): CartItem {
    const copy: CartItem = {
      cartKey: src.cartKey,
      goodsId: src.goodsId,
      skuId: src.skuId,
      title: src.title,
      imageName: src.imageName,
      skuLabel: src.skuLabel,
      price: src.price,
      originalPrice: src.originalPrice,
      quantity: src.quantity,
      stock: src.stock,
      selected: src.selected,
      shopName: src.shopName,
      isSelfOperated: src.isSelfOperated
    };
    return copy;
  }

  private static cloneOrder(src: OrderItem): OrderItem {
    const itemsCopy: OrderGoodsSnapshot[] = [];
    for (let i: number = 0; i < src.items.length; i++) {
      const it: OrderGoodsSnapshot = src.items[i];
      itemsCopy.push({
        goodsId: it.goodsId,
        skuId: it.skuId,
        title: it.title,
        imageName: it.imageName,
        skuLabel: it.skuLabel,
        price: it.price,
        quantity: it.quantity
      });
    }
    const logCopy: LogisticsNode[] = [];
    for (let j: number = 0; j < src.logistics.length; j++) {
      const node: LogisticsNode = src.logistics[j];
      logCopy.push({
        time: node.time,
        statusTitle: node.statusTitle,
        description: node.description,
        location: node.location
      });
    }
    const copy: OrderItem = {
      orderId: src.orderId,
      createTime: src.createTime,
      status: src.status,
      items: itemsCopy,
      subtotal: src.subtotal,
      discountAmount: src.discountAmount,
      shippingFee: src.shippingFee,
      totalAmount: src.totalAmount,
      couponId: src.couponId,
      address: MallStore.cloneAddress(src.address),
      paymentMethod: src.paymentMethod,
      note: src.note,
      trackingNo: src.trackingNo,
      carrier: src.carrier,
      logistics: logCopy,
      refundReason: src.refundReason
    };
    return copy;
  }

  private static persistString(key: string, value: string): void {
    PreferencesUtil.putString(key, value).catch((err: BusinessError): void => {
      Logger.error(TAG, `Persist string failed key=${key}: ${err.message}`);
    });
  }

  private static persistBoolean(key: string, value: boolean): void {
    PreferencesUtil.putBoolean(key, value).catch((err: BusinessError): void => {
      Logger.error(TAG, `Persist boolean failed key=${key}: ${err.message}`);
    });
  }

  // ==================== Lifecycle ====================

  static initDefaults(): void {
    if (MallStore.defaultsInitialized) {
      return;
    }
    const seedCart: CartItem[] = createSeedCartItems();
    const seedAddresses: AddressItem[] = createSeedAddresses();
    const defaultAddrId: string = seedAddresses.length > 0 ? seedAddresses[0].id : '';

    AppStorage.setOrCreate<ThemeId>(StorageKeys.THEME_ID, ThemeId.RED);
    AppStorage.setOrCreate<string>(StorageKeys.CURRENT_CITY, CommonConstants.DEFAULT_CITY);
    AppStorage.setOrCreate<CartItem[]>(StorageKeys.CART_ITEMS, seedCart);
    AppStorage.setOrCreate<number>(StorageKeys.CART_TOTAL_COUNT, MallStore.computeCartTotalCount(seedCart));
    AppStorage.setOrCreate<OrderItem[]>(StorageKeys.ORDERS, createSeedOrders());
    AppStorage.setOrCreate<AddressItem[]>(StorageKeys.ADDRESSES, seedAddresses);
    AppStorage.setOrCreate<string>(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID, defaultAddrId);
    AppStorage.setOrCreate<string[]>(StorageKeys.FAVORITE_IDS, []);
    AppStorage.setOrCreate<FootprintItem[]>(StorageKeys.FOOTPRINTS, []);
    AppStorage.setOrCreate<string[]>(StorageKeys.CLAIMED_COUPON_IDS, ['cp_new_20']);
    AppStorage.setOrCreate<string[]>(StorageKeys.USED_COUPON_IDS, []);
    AppStorage.setOrCreate<string[]>(StorageKeys.SEARCH_HISTORY, ['鸿蒙旗舰手机', '蓝牙降噪耳机']);
    AppStorage.setOrCreate<ProductReview[]>(StorageKeys.REVIEWS, createSeedReviews());
    AppStorage.setOrCreate<UserProfile>(StorageKeys.USER_PROFILE, createDefaultUserProfile());
    AppStorage.setOrCreate<boolean>(StorageKeys.PRIVACY_MODE, false);
    AppStorage.setOrCreate<boolean>(StorageKeys.BIOMETRIC_PAY_ENABLED, true);
    AppStorage.setOrCreate<string>(StorageKeys.PAYMENT_PIN, CommonConstants.DEFAULT_PAYMENT_PIN);
    AppStorage.setOrCreate<number>(StorageKeys.MAIN_TAB_INDEX, 0);

    MallStore.defaultsInitialized = true;
    Logger.info(TAG, 'MallStore default state initialized.');
  }

  static async hydrateFromPreferences(context: common.Context): Promise<void> {
    MallStore.initDefaults();
    await PreferencesUtil.init(context);

    const savedThemeRaw: string = await PreferencesUtil.getString(PrefKeys.THEME_ID, '');
    if (savedThemeRaw.length > 0) {
      AppStorage.setOrCreate<ThemeId>(StorageKeys.THEME_ID, ThemeManager.parseThemeId(savedThemeRaw));
    }

    const savedCity: string = await PreferencesUtil.getString(PrefKeys.CURRENT_CITY, '');
    if (savedCity.length > 0) {
      AppStorage.setOrCreate<string>(StorageKeys.CURRENT_CITY, savedCity);
    }

    const savedCartRaw: string = await PreferencesUtil.getString(PrefKeys.CART_ITEMS, '');
    if (savedCartRaw.length > 0) {
      try {
        const cartList: CartItem[] = JSON.parse(savedCartRaw) as CartItem[];
        if (Array.isArray(cartList)) {
          AppStorage.setOrCreate<CartItem[]>(StorageKeys.CART_ITEMS, cartList);
          AppStorage.setOrCreate<number>(StorageKeys.CART_TOTAL_COUNT, MallStore.computeCartTotalCount(cartList));
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate cart: ${error.message}`);
      }
    }

    const savedOrdersRaw: string = await PreferencesUtil.getString(PrefKeys.ORDERS, '');
    if (savedOrdersRaw.length > 0) {
      try {
        const orderList: OrderItem[] = JSON.parse(savedOrdersRaw) as OrderItem[];
        if (Array.isArray(orderList)) {
          AppStorage.setOrCreate<OrderItem[]>(StorageKeys.ORDERS, orderList);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate orders: ${error.message}`);
      }
    }

    const savedAddrRaw: string = await PreferencesUtil.getString(PrefKeys.ADDRESSES, '');
    if (savedAddrRaw.length > 0) {
      try {
        const addrList: AddressItem[] = JSON.parse(savedAddrRaw) as AddressItem[];
        if (Array.isArray(addrList)) {
          AppStorage.setOrCreate<AddressItem[]>(StorageKeys.ADDRESSES, addrList);
          const defAddr: AddressItem | undefined = MallStore.getDefaultAddress();
          AppStorage.setOrCreate<string>(
            StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID,
            defAddr !== undefined ? defAddr.id : ''
          );
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate addresses: ${error.message}`);
      }
    }

    const savedFavRaw: string = await PreferencesUtil.getString(PrefKeys.FAVORITE_IDS, '');
    if (savedFavRaw.length > 0) {
      try {
        const favList: string[] = JSON.parse(savedFavRaw) as string[];
        if (Array.isArray(favList)) {
          AppStorage.setOrCreate<string[]>(StorageKeys.FAVORITE_IDS, favList);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate favorites: ${error.message}`);
      }
    }

    const savedFpRaw: string = await PreferencesUtil.getString(PrefKeys.FOOTPRINTS, '');
    if (savedFpRaw.length > 0) {
      try {
        const fpList: FootprintItem[] = JSON.parse(savedFpRaw) as FootprintItem[];
        if (Array.isArray(fpList)) {
          AppStorage.setOrCreate<FootprintItem[]>(StorageKeys.FOOTPRINTS, fpList);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate footprints: ${error.message}`);
      }
    }

    const savedClaimedRaw: string = await PreferencesUtil.getString(PrefKeys.CLAIMED_COUPONS, '');
    if (savedClaimedRaw.length > 0) {
      try {
        const claimedList: string[] = JSON.parse(savedClaimedRaw) as string[];
        if (Array.isArray(claimedList)) {
          AppStorage.setOrCreate<string[]>(StorageKeys.CLAIMED_COUPON_IDS, claimedList);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate claimed coupons: ${error.message}`);
      }
    }

    const savedUsedRaw: string = await PreferencesUtil.getString(PrefKeys.USED_COUPONS, '');
    if (savedUsedRaw.length > 0) {
      try {
        const usedList: string[] = JSON.parse(savedUsedRaw) as string[];
        if (Array.isArray(usedList)) {
          AppStorage.setOrCreate<string[]>(StorageKeys.USED_COUPON_IDS, usedList);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate used coupons: ${error.message}`);
      }
    }

    const savedHistoryRaw: string = await PreferencesUtil.getString(PrefKeys.SEARCH_HISTORY, '');
    if (savedHistoryRaw.length > 0) {
      try {
        const historyList: string[] = JSON.parse(savedHistoryRaw) as string[];
        if (Array.isArray(historyList)) {
          AppStorage.setOrCreate<string[]>(StorageKeys.SEARCH_HISTORY, historyList);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate search history: ${error.message}`);
      }
    }

    const savedReviewsRaw: string = await PreferencesUtil.getString(PrefKeys.REVIEWS, '');
    if (savedReviewsRaw.length > 0) {
      try {
        const reviewList: ProductReview[] = JSON.parse(savedReviewsRaw) as ProductReview[];
        if (Array.isArray(reviewList)) {
          AppStorage.setOrCreate<ProductReview[]>(StorageKeys.REVIEWS, reviewList);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate reviews: ${error.message}`);
      }
    }

    const savedProfileRaw: string = await PreferencesUtil.getString(PrefKeys.USER_PROFILE, '');
    if (savedProfileRaw.length > 0) {
      try {
        const profile: UserProfile = JSON.parse(savedProfileRaw) as UserProfile;
        if (profile !== undefined && profile !== null && typeof profile.username === 'string') {
          AppStorage.setOrCreate<UserProfile>(StorageKeys.USER_PROFILE, profile);
        }
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        Logger.warn(TAG, `Failed to hydrate user profile: ${error.message}`);
      }
    }

    const savedPrivacy: boolean = await PreferencesUtil.getBoolean(PrefKeys.PRIVACY_MODE, false);
    AppStorage.setOrCreate<boolean>(StorageKeys.PRIVACY_MODE, savedPrivacy);
    if (savedPrivacy) {
      await WindowPrivacyUtil.setPrivacyMode(true);
    }

    const savedBiometric: boolean = await PreferencesUtil.getBoolean(PrefKeys.BIOMETRIC_PAY, true);
    AppStorage.setOrCreate<boolean>(StorageKeys.BIOMETRIC_PAY_ENABLED, savedBiometric);

    const savedPin: string = await PreferencesUtil.getString(PrefKeys.PAYMENT_PIN, '');
    if (savedPin.length === 6) {
      AppStorage.setOrCreate<string>(StorageKeys.PAYMENT_PIN, savedPin);
    }

    Logger.info(TAG, 'MallStore hydrated from Preferences.');
  }

  static async resetDemoData(): Promise<void> {
    await PreferencesUtil.clearAll();
    MallStore.defaultsInitialized = false;
    MallStore.initDefaults();
    await WindowPrivacyUtil.setPrivacyMode(false);
    Logger.info(TAG, 'MallStore reset to demo defaults.');
  }

  // ==================== Catalog Query Helpers ====================

  static getAllGoods(): GoodsItem[] {
    return INITIAL_GOODS_LIST.slice();
  }

  static getGoodsById(goodsId: string): GoodsItem | undefined {
    for (let i: number = 0; i < INITIAL_GOODS_LIST.length; i++) {
      if (INITIAL_GOODS_LIST[i].id === goodsId) {
        return INITIAL_GOODS_LIST[i];
      }
    }
    return undefined;
  }

  private static buildSearchableText(item: GoodsItem): string {
    let text: string = `${item.title} ${item.subtitle} ${item.brand} ${item.subCategory} ${item.category} ${item.shopName}`;
    for (let t: number = 0; t < item.tags.length; t++) {
      text = `${text} ${item.tags[t]}`;
    }
    return text.toLowerCase();
  }

  private static matchesSemanticKeyword(item: GoodsItem, cleanKeyword: string): boolean {
    if (cleanKeyword === '限时秒杀' || cleanKeyword === '秒杀') {
      return item.isFlashSale;
    }
    if (cleanKeyword === '高好评榜' || cleanKeyword === '好评榜') {
      return item.positiveRate >= 99;
    }
    if (cleanKeyword === '新品首发' || cleanKeyword === '新品') {
      return item.isNewArrival;
    }
    if (cleanKeyword === '自营') {
      return item.isSelfOperated;
    }
    if (cleanKeyword === '拼团' || cleanKeyword === '拼团特惠') {
      return item.groupBuyPrice > 0 && item.groupBuyPrice < item.price;
    }
    if (cleanKeyword === '积分' || cleanKeyword === '积分商城' || cleanKeyword === '积分兑换') {
      return item.pointsCost > 0;
    }
    return false;
  }

  private static matchesKeywordDirect(item: GoodsItem, cleanKeyword: string): boolean {
    if (MallStore.matchesSemanticKeyword(item, cleanKeyword)) {
      return true;
    }
    const searchable: string = MallStore.buildSearchableText(item);
    if (searchable.indexOf(cleanKeyword) >= 0) {
      return true;
    }
    if (cleanKeyword.indexOf(' ') >= 0) {
      const tokens: string[] = cleanKeyword.split(' ');
      let hasToken: boolean = false;
      for (let i: number = 0; i < tokens.length; i++) {
        const token: string = tokens[i].trim();
        if (token.length === 0) {
          continue;
        }
        hasToken = true;
        if (searchable.indexOf(token) < 0 && !MallStore.matchesSemanticKeyword(item, token)) {
          return false;
        }
      }
      return hasToken;
    }
    return false;
  }

  private static matchesKeywordFuzzy(item: GoodsItem, cleanKeyword: string): boolean {
    if (cleanKeyword.length < 4) {
      return false;
    }
    const searchable: string = MallStore.buildSearchableText(item);
    const segments: string[] = [];
    for (let i: number = 0; i + 2 <= cleanKeyword.length; i += 2) {
      const seg: string = cleanKeyword.slice(i, i + 2).trim();
      if (seg.length === 2) {
        segments.push(seg);
      }
    }
    if (cleanKeyword.length % 2 === 1 && cleanKeyword.length >= 3) {
      const tail: string = cleanKeyword.slice(cleanKeyword.length - 2).trim();
      if (tail.length === 2 && segments.indexOf(tail) < 0) {
        segments.push(tail);
      }
    }
    if (segments.length < 2) {
      return false;
    }
    let matchedCount: number = 0;
    for (let i: number = 0; i < segments.length; i++) {
      if (searchable.indexOf(segments[i]) >= 0) {
        matchedCount++;
      }
    }
    return matchedCount >= 2;
  }

  private static sortGoodsList(list: GoodsItem[], sortType: SortType): void {
    if (sortType === SortType.SALES_DESC) {
      list.sort((a: GoodsItem, b: GoodsItem): number => b.salesCount - a.salesCount);
    } else if (sortType === SortType.PRICE_ASC) {
      list.sort((a: GoodsItem, b: GoodsItem): number => a.price - b.price);
    } else if (sortType === SortType.PRICE_DESC) {
      list.sort((a: GoodsItem, b: GoodsItem): number => b.price - a.price);
    } else if (sortType === SortType.RATING_DESC) {
      list.sort((a: GoodsItem, b: GoodsItem): number => {
        if (b.positiveRate !== a.positiveRate) {
          return b.positiveRate - a.positiveRate;
        }
        return b.reviewCount - a.reviewCount;
      });
    }
  }

  static queryGoods(
    category: GoodsCategory | string,
    keyword: string,
    sortType: SortType,
    onlySelfOperated: boolean,
    minPrice: number,
    maxPrice: number
  ): GoodsItem[] {
    const cleanKeyword: string = keyword.trim().toLowerCase();
    const baseCandidates: GoodsItem[] = [];

    for (let i: number = 0; i < INITIAL_GOODS_LIST.length; i++) {
      const item: GoodsItem = INITIAL_GOODS_LIST[i];

      if (category.length > 0 && category !== '全部') {
        if (category === GoodsCategory.FEATURED) {
          if (!item.isFeatured && item.category !== GoodsCategory.FEATURED) {
            continue;
          }
        } else if (item.category !== category && item.subCategory !== category && item.brand !== category) {
          continue;
        }
      }

      if (onlySelfOperated && !item.isSelfOperated) {
        continue;
      }

      if (minPrice > 0 && item.price < minPrice) {
        continue;
      }

      if (maxPrice > 0 && item.price > maxPrice) {
        continue;
      }

      baseCandidates.push(item);
    }

    let filtered: GoodsItem[] = [];
    if (cleanKeyword.length === 0) {
      filtered = baseCandidates;
    } else {
      for (let i: number = 0; i < baseCandidates.length; i++) {
        if (MallStore.matchesKeywordDirect(baseCandidates[i], cleanKeyword)) {
          filtered.push(baseCandidates[i]);
        }
      }
      if (filtered.length === 0) {
        for (let i: number = 0; i < baseCandidates.length; i++) {
          if (MallStore.matchesKeywordFuzzy(baseCandidates[i], cleanKeyword)) {
            filtered.push(baseCandidates[i]);
          }
        }
      }
    }

    MallStore.sortGoodsList(filtered, sortType);
    return filtered;
  }

  static getGoodsByActivity(mode: ActivityMode): GoodsItem[] {
    const result: GoodsItem[] = [];
    if (mode === ActivityMode.FLASH_SALE) {
      for (let i: number = 0; i < INITIAL_GOODS_LIST.length; i++) {
        if (INITIAL_GOODS_LIST[i].isFlashSale) {
          result.push(INITIAL_GOODS_LIST[i]);
        }
      }
      return result;
    }

    if (mode === ActivityMode.NEW_ARRIVALS) {
      for (let i: number = 0; i < INITIAL_GOODS_LIST.length; i++) {
        if (INITIAL_GOODS_LIST[i].isNewArrival) {
          result.push(INITIAL_GOODS_LIST[i]);
        }
      }
      return result;
    }

    if (mode === ActivityMode.HOT_RANKING) {
      const sorted: GoodsItem[] = INITIAL_GOODS_LIST.slice();
      sorted.sort((a: GoodsItem, b: GoodsItem): number => b.salesCount - a.salesCount);
      return sorted.slice(0, 18);
    }

    if (mode === ActivityMode.GROUP_BUY) {
      for (let i: number = 0; i < INITIAL_GOODS_LIST.length; i++) {
        const g: GoodsItem = INITIAL_GOODS_LIST[i];
        if (g.groupBuyPrice > 0 && g.groupBuyPrice < g.price) {
          result.push(g);
        }
      }
      return result;
    }

    if (mode === ActivityMode.POINTS_MALL) {
      for (let i: number = 0; i < INITIAL_GOODS_LIST.length; i++) {
        if (INITIAL_GOODS_LIST[i].pointsCost > 0) {
          result.push(INITIAL_GOODS_LIST[i]);
        }
      }
      result.sort((a: GoodsItem, b: GoodsItem): number => a.pointsCost - b.pointsCost);
      return result;
    }

    // ActivityMode.DAILY_PICKS
    for (let i: number = 0; i < INITIAL_GOODS_LIST.length; i++) {
      const g: GoodsItem = INITIAL_GOODS_LIST[i];
      if (g.isFeatured || g.positiveRate >= 99) {
        result.push(g);
      }
    }
    return result;
  }

  // ==================== Cart Actions ====================

  static getCartItems(): CartItem[] {
    const items: CartItem[] | undefined = AppStorage.get<CartItem[]>(StorageKeys.CART_ITEMS);
    if (items === undefined) {
      return [];
    }
    return items.slice();
  }

  /**
   * 用最新商品数据回填购物车里的库存与价格快照。
   *
   * 加购时写入的 stock / price 是下单那一刻的快照，商品售罄或被调价之后，
   * 购物车仍会显示「可结算」，直到 createOrder 才被拒绝。这里在进入购物车 /
   * 结算页时做一次对齐：库存归零的条目自动取消勾选，数量超出库存的自动收敛。
   *
   * 返回 true 表示快照发生了变化（已写回 AppStorage 与本地存储）。
   */
  static syncCartStock(): boolean {
    const current: CartItem[] = MallStore.getCartItems();
    if (current.length === 0) {
      return false;
    }
    let changed: boolean = false;
    const nextList: CartItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      const item: CartItem = MallStore.cloneCartItem(current[i]);
      const goods: GoodsItem | undefined = MallStore.getGoodsById(item.goodsId);
      if (goods === undefined) {
        if (item.stock !== 0) {
          item.stock = 0;
          changed = true;
        }
        if (item.selected) {
          item.selected = false;
          changed = true;
        }
        nextList.push(item);
        continue;
      }

      let latestStock: number = goods.stock;
      let latestPrice: number = item.price;
      for (let s: number = 0; s < goods.skus.length; s++) {
        if (goods.skus[s].skuId === item.skuId) {
          latestStock = goods.skus[s].stock;
          latestPrice = goods.skus[s].price;
          break;
        }
      }
      if (latestStock < 0) {
        latestStock = 0;
      }
      if (item.stock !== latestStock) {
        item.stock = latestStock;
        changed = true;
      }
      if (item.price !== latestPrice) {
        item.price = latestPrice;
        changed = true;
      }
      if (latestStock > 0 && item.quantity > latestStock) {
        item.quantity = latestStock;
        changed = true;
      }
      if (latestStock <= 0 && item.selected) {
        item.selected = false;
        changed = true;
      }
      nextList.push(item);
    }

    if (changed) {
      MallStore.commitCartItems(nextList);
      Logger.info(TAG, 'syncCartStock: cart snapshot refreshed.');
    }
    return changed;
  }

  private static commitCartItems(nextList: CartItem[]): void {
    AppStorage.setOrCreate<CartItem[]>(StorageKeys.CART_ITEMS, nextList);
    AppStorage.setOrCreate<number>(StorageKeys.CART_TOTAL_COUNT, MallStore.computeCartTotalCount(nextList));
    MallStore.persistString(PrefKeys.CART_ITEMS, JSON.stringify(nextList));
  }

  static addToCart(goods: GoodsItem, sku: SkuOption, quantity: number): boolean {
    const available: number = sku.stock;
    if (available <= 0) {
      Logger.warn(TAG, `addToCart rejected: sku ${sku.skuId} is out of stock.`);
      return false;
    }
    const addQty: number = Math.max(1, quantity);
    const cartKey: string = `${goods.id}_${sku.skuId}`;
    const current: CartItem[] = MallStore.getCartItems();
    const nextList: CartItem[] = [];
    let found: boolean = false;

    for (let i: number = 0; i < current.length; i++) {
      const item: CartItem = MallStore.cloneCartItem(current[i]);
      if (item.cartKey === cartKey) {
        found = true;
        item.quantity = Math.min(available, item.quantity + addQty);
        item.price = sku.price;
        item.stock = available;
        item.selected = true;
      }
      nextList.push(item);
    }

    if (!found) {
      const skuLabel: string = `${sku.color} / ${sku.edition}`;
      const newCartItem: CartItem = {
        cartKey: cartKey,
        goodsId: goods.id,
        skuId: sku.skuId,
        title: goods.title,
        imageName: goods.imageName,
        skuLabel: skuLabel,
        price: sku.price,
        originalPrice: goods.originalPrice > sku.price ? goods.originalPrice : sku.price,
        quantity: Math.min(available, addQty),
        stock: available,
        selected: true,
        shopName: goods.shopName,
        isSelfOperated: goods.isSelfOperated
      };
      nextList.unshift(newCartItem);
    }

    MallStore.commitCartItems(nextList);
    return true;
  }

  /**
   * 修改购物车条目数量。
   * 返回 false 表示操作被拒绝（库存不足 / 已售罄 / 条目不存在），调用方可据此提示用户。
   */
  static updateCartQuantity(cartKey: string, delta: number): boolean {
    const current: CartItem[] = MallStore.getCartItems();
    const nextList: CartItem[] = [];
    let found: boolean = false;
    let rejected: boolean = false;
    for (let i: number = 0; i < current.length; i++) {
      const item: CartItem = MallStore.cloneCartItem(current[i]);
      if (item.cartKey === cartKey) {
        found = true;
        const nextQty: number = item.quantity + delta;
        if (nextQty <= 0) {
          // 数量减到 0 视为移除该条目
          continue;
        }
        if (item.stock <= 0) {
          // 已售罄的条目不允许再加量，避免把 0 库存当成无限库存
          rejected = delta > 0;
        } else {
          item.quantity = Math.min(item.stock, nextQty);
          rejected = item.quantity !== nextQty;
        }
      }
      nextList.push(item);
    }
    if (!found) {
      return false;
    }
    MallStore.commitCartItems(nextList);
    return !rejected;
  }

  static toggleCartSelect(cartKey: string): void {
    const current: CartItem[] = MallStore.getCartItems();
    const nextList: CartItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      const item: CartItem = MallStore.cloneCartItem(current[i]);
      if (item.cartKey === cartKey) {
        // Sold-out rows cannot be selected: they would fail at createOrder anyway.
        item.selected = item.stock > 0 ? !item.selected : false;
      }
      nextList.push(item);
    }
    MallStore.commitCartItems(nextList);
  }

  static toggleCartSelectAll(selected: boolean): void {
    const current: CartItem[] = MallStore.getCartItems();
    const nextList: CartItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      const item: CartItem = MallStore.cloneCartItem(current[i]);
      // Bulk selection never picks up sold-out rows, otherwise checkout dies on stock validation.
      item.selected = selected && item.stock > 0;
      nextList.push(item);
    }
    MallStore.commitCartItems(nextList);
  }

  static removeCartItem(cartKey: string): void {
    const current: CartItem[] = MallStore.getCartItems();
    const nextList: CartItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      if (current[i].cartKey !== cartKey) {
        nextList.push(MallStore.cloneCartItem(current[i]));
      }
    }
    MallStore.commitCartItems(nextList);
  }

  static removeSelectedCartItems(): void {
    const current: CartItem[] = MallStore.getCartItems();
    const nextList: CartItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      if (!current[i].selected) {
        nextList.push(MallStore.cloneCartItem(current[i]));
      }
    }
    MallStore.commitCartItems(nextList);
  }

  static getSelectedCartItems(): CartItem[] {
    const current: CartItem[] = MallStore.getCartItems();
    const selected: CartItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      if (current[i].selected) {
        selected.push(MallStore.cloneCartItem(current[i]));
      }
    }
    return selected;
  }

  static getSelectedSubtotal(): number {
    const current: CartItem[] = MallStore.getCartItems();
    let subtotal: number = 0;
    for (let i: number = 0; i < current.length; i++) {
      if (current[i].selected) {
        subtotal += current[i].price * current[i].quantity;
      }
    }
    return subtotal;
  }

  // ==================== Favorites, Footprints & Search History ====================

  static isFavorite(goodsId: string): boolean {
    const favs: string[] | undefined = AppStorage.get<string[]>(StorageKeys.FAVORITE_IDS);
    if (favs === undefined) {
      return false;
    }
    return favs.indexOf(goodsId) >= 0;
  }

  static toggleFavorite(goodsId: string): boolean {
    const current: string[] = (AppStorage.get<string[]>(StorageKeys.FAVORITE_IDS) ?? []).slice();
    const idx: number = current.indexOf(goodsId);
    let nowFavorite: boolean = false;
    if (idx >= 0) {
      current.splice(idx, 1);
      nowFavorite = false;
    } else {
      current.unshift(goodsId);
      nowFavorite = true;
    }
    AppStorage.setOrCreate<string[]>(StorageKeys.FAVORITE_IDS, current);
    MallStore.persistString(PrefKeys.FAVORITE_IDS, JSON.stringify(current));
    return nowFavorite;
  }

  static addFootprint(goodsId: string): void {
    const current: FootprintItem[] = (AppStorage.get<FootprintItem[]>(StorageKeys.FOOTPRINTS) ?? []).slice();
    const nextList: FootprintItem[] = [];
    const newEntry: FootprintItem = {
      goodsId: goodsId,
      viewedAt: MallStore.getNowDateTimeString()
    };
    nextList.push(newEntry);

    for (let i: number = 0; i < current.length; i++) {
      if (current[i].goodsId !== goodsId && nextList.length < CommonConstants.MAX_FOOTPRINTS) {
        nextList.push({
          goodsId: current[i].goodsId,
          viewedAt: current[i].viewedAt
        });
      }
    }
    AppStorage.setOrCreate<FootprintItem[]>(StorageKeys.FOOTPRINTS, nextList);
    MallStore.persistString(PrefKeys.FOOTPRINTS, JSON.stringify(nextList));
  }

  static clearFootprints(): void {
    const empty: FootprintItem[] = [];
    AppStorage.setOrCreate<FootprintItem[]>(StorageKeys.FOOTPRINTS, empty);
    MallStore.persistString(PrefKeys.FOOTPRINTS, JSON.stringify(empty));
  }

  static addSearchHistory(keyword: string): void {
    const clean: string = keyword.trim();
    if (clean.length === 0) {
      return;
    }
    const current: string[] = (AppStorage.get<string[]>(StorageKeys.SEARCH_HISTORY) ?? []).slice();
    const nextList: string[] = [clean];
    for (let i: number = 0; i < current.length; i++) {
      if (current[i] !== clean && nextList.length < CommonConstants.MAX_SEARCH_HISTORY) {
        nextList.push(current[i]);
      }
    }
    AppStorage.setOrCreate<string[]>(StorageKeys.SEARCH_HISTORY, nextList);
    MallStore.persistString(PrefKeys.SEARCH_HISTORY, JSON.stringify(nextList));
  }

  static removeSearchHistory(keyword: string): void {
    const current: string[] = (AppStorage.get<string[]>(StorageKeys.SEARCH_HISTORY) ?? []).slice();
    const nextList: string[] = [];
    for (let i: number = 0; i < current.length; i++) {
      if (current[i] !== keyword) {
        nextList.push(current[i]);
      }
    }
    AppStorage.setOrCreate<string[]>(StorageKeys.SEARCH_HISTORY, nextList);
    MallStore.persistString(PrefKeys.SEARCH_HISTORY, JSON.stringify(nextList));
  }

  static clearSearchHistory(): void {
    const empty: string[] = [];
    AppStorage.setOrCreate<string[]>(StorageKeys.SEARCH_HISTORY, empty);
    MallStore.persistString(PrefKeys.SEARCH_HISTORY, JSON.stringify(empty));
  }

  // ==================== Coupons ====================

  static getAllCoupons(): CouponItem[] {
    return ALL_COUPONS.slice();
  }

  static claimCoupon(couponId: string): boolean {
    let target: CouponItem | undefined = undefined;
    for (let i: number = 0; i < ALL_COUPONS.length; i++) {
      if (ALL_COUPONS[i].id === couponId) {
        target = ALL_COUPONS[i];
        break;
      }
    }
    if (target === undefined) {
      return false;
    }
    // 过期券不再允许领取，否则领到就是一张永远用不掉的废券
    if (MallStore.isCouponExpired(target)) {
      Logger.warn(TAG, `claimCoupon rejected: coupon ${couponId} has expired.`);
      return false;
    }

    const claimed: string[] = (AppStorage.get<string[]>(StorageKeys.CLAIMED_COUPON_IDS) ?? []).slice();
    if (claimed.indexOf(couponId) >= 0) {
      return false;
    }
    claimed.push(couponId);
    AppStorage.setOrCreate<string[]>(StorageKeys.CLAIMED_COUPON_IDS, claimed);
    MallStore.persistString(PrefKeys.CLAIMED_COUPONS, JSON.stringify(claimed));
    return true;
  }

  static redeemCouponWithPoints(couponId: string): boolean {
    let target: CouponItem | undefined = undefined;
    for (let i: number = 0; i < ALL_COUPONS.length; i++) {
      if (ALL_COUPONS[i].id === couponId) {
        target = ALL_COUPONS[i];
        break;
      }
    }
    if (target === undefined || target.pointsCost <= 0) {
      return false;
    }
    if (MallStore.isCouponExpired(target)) {
      Logger.warn(TAG, `redeemCouponWithPoints rejected: coupon ${couponId} has expired.`);
      return false;
    }

    const claimed: string[] = (AppStorage.get<string[]>(StorageKeys.CLAIMED_COUPON_IDS) ?? []).slice();
    if (claimed.indexOf(couponId) >= 0) {
      return false;
    }

    const profile: UserProfile = MallStore.getUserProfile();
    if (profile.points < target.pointsCost) {
      return false;
    }

    const nextProfile: UserProfile = MallStore.cloneUserProfile(profile);
    nextProfile.points = nextProfile.points - target.pointsCost;
    MallStore.updateUserProfile(nextProfile);

    claimed.push(couponId);
    AppStorage.setOrCreate<string[]>(StorageKeys.CLAIMED_COUPON_IDS, claimed);
    MallStore.persistString(PrefKeys.CLAIMED_COUPONS, JSON.stringify(claimed));
    return true;
  }

  /** 优惠券是否已过期。expireDate 形如 YYYY-MM-DD，到期当天仍可用。 */
  static isCouponExpired(cp: CouponItem): boolean {
    if (cp.expireDate.length < 10) {
      return false;
    }
    return cp.expireDate < MallStore.getTodayDateString();
  }

  /**
   * 计算优惠券的适用范围小计。
   * 限定品类的券只累计该品类商品金额；「全部品类」或无明细时退化为整单小计。
   */
  static getCouponScopeSubtotal(cp: CouponItem, items: OrderGoodsSnapshot[]): number {
    if (items.length === 0) {
      return 0;
    }
    const isAllCategory: boolean = cp.categoryLimit.length === 0 || cp.categoryLimit === '全部品类';
    let total: number = 0;
    for (let i: number = 0; i < items.length; i++) {
      const it: OrderGoodsSnapshot = items[i];
      if (!isAllCategory) {
        const goods: GoodsItem | undefined = MallStore.getGoodsById(it.goodsId);
        if (goods === undefined || goods.category !== cp.categoryLimit) {
          continue;
        }
      }
      total += it.price * it.quantity;
    }
    return Math.round(total * 100) / 100;
  }

  /**
   * 查询当前订单可用的优惠券。
   * 已领取、未使用、未过期，且券的适用范围内金额达到门槛才会返回。
   * 传入 items 时会按品类范围核算门槛，不传则退化为按整单小计判断。
   */
  static getUsableCoupons(orderSubtotal: number, items: OrderGoodsSnapshot[] = []): CouponItem[] {
    const claimed: string[] = AppStorage.get<string[]>(StorageKeys.CLAIMED_COUPON_IDS) ?? [];
    const used: string[] = AppStorage.get<string[]>(StorageKeys.USED_COUPON_IDS) ?? [];
    const usable: CouponItem[] = [];

    for (let i: number = 0; i < ALL_COUPONS.length; i++) {
      const cp: CouponItem = ALL_COUPONS[i];
      if (claimed.indexOf(cp.id) < 0 || used.indexOf(cp.id) >= 0) {
        continue;
      }
      if (MallStore.isCouponExpired(cp)) {
        continue;
      }
      const scopeSubtotal: number = items.length > 0
        ? MallStore.getCouponScopeSubtotal(cp, items)
        : orderSubtotal;
      if (scopeSubtotal <= 0 || scopeSubtotal < cp.minSpend) {
        continue;
      }
      usable.push(cp);
    }
    usable.sort((a: CouponItem, b: CouponItem): number => b.discountAmount - a.discountAmount);
    return usable;
  }

  static markCouponUsed(couponId: string): void {
    if (couponId.length === 0) {
      return;
    }
    const used: string[] = (AppStorage.get<string[]>(StorageKeys.USED_COUPON_IDS) ?? []).slice();
    if (used.indexOf(couponId) < 0) {
      used.push(couponId);
      AppStorage.setOrCreate<string[]>(StorageKeys.USED_COUPON_IDS, used);
      MallStore.persistString(PrefKeys.USED_COUPONS, JSON.stringify(used));
    }
  }

  // ==================== Addresses ====================

  static getAddresses(): AddressItem[] {
    const list: AddressItem[] | undefined = AppStorage.get<AddressItem[]>(StorageKeys.ADDRESSES);
    if (list === undefined) {
      return [];
    }
    const copies: AddressItem[] = [];
    for (let i: number = 0; i < list.length; i++) {
      copies.push(MallStore.cloneAddress(list[i]));
    }
    return copies;
  }

  static getDefaultAddress(): AddressItem | undefined {
    const list: AddressItem[] = MallStore.getAddresses();
    if (list.length === 0) {
      return undefined;
    }
    for (let i: number = 0; i < list.length; i++) {
      if (list[i].isDefault) {
        return list[i];
      }
    }
    return list[0];
  }

  static saveAddress(address: AddressItem): void {
    const current: AddressItem[] = MallStore.getAddresses();
    const toSave: AddressItem = MallStore.cloneAddress(address);
    if (toSave.id.length === 0) {
      toSave.id = `addr_${Date.now()}`;
    }

    const nextList: AddressItem[] = [];
    let replaced: boolean = false;
    for (let i: number = 0; i < current.length; i++) {
      const item: AddressItem = MallStore.cloneAddress(current[i]);
      if (toSave.isDefault) {
        item.isDefault = false;
      }
      if (item.id === toSave.id) {
        nextList.push(toSave);
        replaced = true;
      } else {
        nextList.push(item);
      }
    }

    if (!replaced) {
      if (nextList.length === 0) {
        toSave.isDefault = true;
      }
      if (toSave.isDefault) {
        nextList.unshift(toSave);
      } else {
        nextList.push(toSave);
      }
    }

    // Ensure at least one address is default
    let hasDefault: boolean = false;
    for (let i: number = 0; i < nextList.length; i++) {
      if (nextList[i].isDefault) {
        hasDefault = true;
        break;
      }
    }
    if (!hasDefault && nextList.length > 0) {
      nextList[0].isDefault = true;
    }

    AppStorage.setOrCreate<AddressItem[]>(StorageKeys.ADDRESSES, nextList);
    MallStore.persistString(PrefKeys.ADDRESSES, JSON.stringify(nextList));

    if (toSave.isDefault) {
      AppStorage.setOrCreate<string>(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID, toSave.id);
    }
  }

  static deleteAddress(addressId: string): void {
    const current: AddressItem[] = MallStore.getAddresses();
    const nextList: AddressItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      if (current[i].id !== addressId) {
        nextList.push(MallStore.cloneAddress(current[i]));
      }
    }

    if (nextList.length > 0) {
      let hasDefault: boolean = false;
      for (let i: number = 0; i < nextList.length; i++) {
        if (nextList[i].isDefault) {
          hasDefault = true;
          break;
        }
      }
      if (!hasDefault) {
        nextList[0].isDefault = true;
      }
    }

    AppStorage.setOrCreate<AddressItem[]>(StorageKeys.ADDRESSES, nextList);
    MallStore.persistString(PrefKeys.ADDRESSES, JSON.stringify(nextList));

    const selectedId: string = AppStorage.get<string>(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID) ?? '';
    if (selectedId === addressId) {
      AppStorage.setOrCreate<string>(
        StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID,
        nextList.length > 0 ? nextList[0].id : ''
      );
    }
  }

  static setDefaultAddress(addressId: string): void {
    const current: AddressItem[] = MallStore.getAddresses();
    const nextList: AddressItem[] = [];
    for (let i: number = 0; i < current.length; i++) {
      const item: AddressItem = MallStore.cloneAddress(current[i]);
      item.isDefault = item.id === addressId;
      nextList.push(item);
    }
    AppStorage.setOrCreate<AddressItem[]>(StorageKeys.ADDRESSES, nextList);
    AppStorage.setOrCreate<string>(StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID, addressId);
    MallStore.persistString(PrefKeys.ADDRESSES, JSON.stringify(nextList));
  }

  // ==================== Orders ====================

  static getOrders(): OrderItem[] {
    const list: OrderItem[] | undefined = AppStorage.get<OrderItem[]>(StorageKeys.ORDERS);
    if (list === undefined) {
      return [];
    }
    const copies: OrderItem[] = [];
    for (let i: number = 0; i < list.length; i++) {
      copies.push(MallStore.cloneOrder(list[i]));
    }
    return copies;
  }

  private static commitOrders(orders: OrderItem[]): void {
    AppStorage.setOrCreate<OrderItem[]>(StorageKeys.ORDERS, orders);
    MallStore.persistString(PrefKeys.ORDERS, JSON.stringify(orders));
  }

  /**
   * 校验某条待下单明细是否还有足够库存。
   * 返回 true 表示可下单；false 表示库存不足或商品/SKU 已失效。
   */
  static checkSnapshotStock(snap: OrderGoodsSnapshot): boolean {
    if (snap.quantity <= 0) {
      return false;
    }
    const goods: GoodsItem | undefined = MallStore.getGoodsById(snap.goodsId);
    if (goods === undefined) {
      return false;
    }
    let skuStock: number = goods.stock;
    for (let s: number = 0; s < goods.skus.length; s++) {
      if (goods.skus[s].skuId === snap.skuId) {
        skuStock = goods.skus[s].stock;
        break;
      }
    }
    return skuStock >= snap.quantity;
  }

  /** 下单成功后扣减对应 SKU 与商品总库存（内存态，重启后由种子数据重置）。 */
  private static deductStock(snaps: OrderGoodsSnapshot[]): void {
    for (let i: number = 0; i < snaps.length; i++) {
      const snap: OrderGoodsSnapshot = snaps[i];
      const goods: GoodsItem | undefined = MallStore.getGoodsById(snap.goodsId);
      if (goods === undefined) {
        continue;
      }
      for (let s: number = 0; s < goods.skus.length; s++) {
        if (goods.skus[s].skuId === snap.skuId) {
          goods.skus[s].stock = Math.max(0, goods.skus[s].stock - snap.quantity);
          break;
        }
      }
      goods.stock = Math.max(0, goods.stock - snap.quantity);
    }
  }

  /**
   * 创建订单。
   * 返回 undefined 表示下单被拒绝（空单、库存不足、商品失效），调用方必须处理该分支。
   */
  static createOrder(
    items: OrderGoodsSnapshot[],
    address: AddressItem,
    paymentMethod: PaymentMethod,
    couponId: string,
    discountAmount: number,
    shippingFee: number,
    note: string,
    paidImmediately: boolean
  ): OrderItem | undefined {
    // 空单拦截：没有任何明细时不允许生成 0 元订单
    if (items.length === 0) {
      Logger.warn(TAG, 'createOrder rejected: empty item list.');
      return undefined;
    }

    let subtotal: number = 0;
    const snapCopy: OrderGoodsSnapshot[] = [];
    for (let i: number = 0; i < items.length; i++) {
      const it: OrderGoodsSnapshot = items[i];
      // 库存拦截：任一明细库存不足则整单拒绝，避免超卖
      if (!MallStore.checkSnapshotStock(it)) {
        Logger.warn(TAG, `createOrder rejected: insufficient stock for goods ${it.goodsId}/${it.skuId}.`);
        return undefined;
      }
      subtotal += it.price * it.quantity;
      snapCopy.push({
        goodsId: it.goodsId,
        skuId: it.skuId,
        title: it.title,
        imageName: it.imageName,
        skuLabel: it.skuLabel,
        price: it.price,
        quantity: it.quantity
      });
    }

    // 优惠券复核：必须是已领取、未使用、未过期、且适用范围内金额达标的券，否则本单按无券处理
    let safeCouponId: string = couponId;
    let safeDiscount: number = discountAmount;
    if (safeCouponId.length > 0) {
      let couponValid: boolean = false;
      let matched: CouponItem | undefined = undefined;
      const usableNow: CouponItem[] = MallStore.getUsableCoupons(subtotal, snapCopy);
      for (let c: number = 0; c < usableNow.length; c++) {
        if (usableNow[c].id === safeCouponId) {
          couponValid = true;
          matched = usableNow[c];
          break;
        }
      }
      if (couponValid && matched !== undefined) {
        // 面额以券面为准，避免调用方传入虚高折扣
        safeDiscount = Math.min(matched.discountAmount, MallStore.getCouponScopeSubtotal(matched, snapCopy));
      }
      if (!couponValid) {
        Logger.warn(TAG, `createOrder: coupon ${safeCouponId} is no longer usable, ignored.`);
        safeCouponId = '';
        safeDiscount = 0;
      }
    }
    if (safeCouponId.length === 0) {
      safeDiscount = 0;
    }
    // 折扣不得超过商品小计，避免负价
    safeDiscount = Math.max(0, Math.min(safeDiscount, subtotal));
    const safeShipping: number = Math.max(0, shippingFee);

    const finalTotal: number = Math.max(0, subtotal - safeDiscount + safeShipping);

    // 余额支付必须校验余额，不足则整单拒绝，避免出现「已支付但没扣钱」的假订单
    if (paidImmediately && paymentMethod === PaymentMethod.BALANCE &&
      MallStore.getUserProfile().balance < finalTotal) {
      Logger.warn(TAG, 'createOrder rejected: insufficient balance.');
      return undefined;
    }
    const nowTime: string = MallStore.getNowDateTimeString();
    MallStore.orderSeqCounter += 1;
    const orderId: string = `HM${Date.now()}${MallStore.orderSeqCounter}`;

    const logistics: LogisticsNode[] = [];
    if (paidImmediately) {
      logistics.push({
        time: nowTime,
        statusTitle: '已支付 · 待发货',
        description: '支付已完成，鸿蒙自营智慧仓正在为您安排极速打包出库',
        location: `${address.city}区域中心仓`
      });
    }
    logistics.push({
      time: nowTime,
      statusTitle: paidImmediately ? '订单已提交' : '等待付款',
      description: paidImmediately ? '您已成功提交订单' : '订单已生成，请在24小时内完成付款',
      location: '线上商城'
    });

    const newOrder: OrderItem = {
      orderId: orderId,
      createTime: nowTime,
      status: paidImmediately ? OrderStatus.PENDING_SHIP : OrderStatus.PENDING_PAY,
      items: snapCopy,
      subtotal: subtotal,
      discountAmount: safeDiscount,
      shippingFee: safeShipping,
      totalAmount: finalTotal,
      couponId: safeCouponId,
      address: MallStore.cloneAddress(address),
      paymentMethod: paymentMethod,
      note: note,
      trackingNo: paidImmediately ? `SF${Date.now().toString().slice(-10)}` : '',
      carrier: '顺丰速运',
      logistics: logistics,
      refundReason: ''
    };

    // 扣减库存（放在所有校验通过之后、落库之前，避免校验失败时库存被误扣）
    MallStore.deductStock(snapCopy);

    if (safeCouponId.length > 0) {
      MallStore.markCouponUsed(safeCouponId);
    }

    if (paidImmediately) {
      const profile: UserProfile = MallStore.getUserProfile();
      const nextProfile: UserProfile = MallStore.cloneUserProfile(profile);
      if (paymentMethod === PaymentMethod.BALANCE) {
        nextProfile.balance = Math.round((nextProfile.balance - finalTotal) * 100) / 100;
      }
      const earnedPoints: number = Math.max(10, Math.floor(finalTotal / 10));
      nextProfile.points += earnedPoints;
      MallStore.updateUserProfile(nextProfile);
    }

    const currentOrders: OrderItem[] = MallStore.getOrders();
    currentOrders.unshift(newOrder);
    MallStore.commitOrders(currentOrders);

    return MallStore.cloneOrder(newOrder);
  }

  static payOrder(orderId: string, paymentMethod: PaymentMethod): boolean {
    const orders: OrderItem[] = MallStore.getOrders();
    let targetIndex: number = -1;
    for (let i: number = 0; i < orders.length; i++) {
      if (orders[i].orderId === orderId) {
        targetIndex = i;
        break;
      }
    }
    if (targetIndex < 0 || orders[targetIndex].status !== OrderStatus.PENDING_PAY) {
      return false;
    }

    const order: OrderItem = orders[targetIndex];
    const profile: UserProfile = MallStore.getUserProfile();
    if (paymentMethod === PaymentMethod.BALANCE && profile.balance < order.totalAmount) {
      return false;
    }

    const nextProfile: UserProfile = MallStore.cloneUserProfile(profile);
    if (paymentMethod === PaymentMethod.BALANCE) {
      nextProfile.balance = Math.round((nextProfile.balance - order.totalAmount) * 100) / 100;
    }
    nextProfile.points += Math.max(10, Math.floor(order.totalAmount / 10));
    MallStore.updateUserProfile(nextProfile);

    order.status = OrderStatus.PENDING_SHIP;
    order.paymentMethod = paymentMethod;
    order.trackingNo = `SF${Date.now().toString().slice(-10)}`;
    order.logistics.unshift({
      time: MallStore.getNowDateTimeString(),
      statusTitle: '支付成功 · 待发货',
      description: '您的付款已确认，仓库正在加紧拣货封装',
      location: `${order.address.city}区域中心仓`
    });

    MallStore.commitOrders(orders);
    return true;
  }

  /** 取消/关闭订单时把库存还回去，避免「取消一次少一批货」。 */
  private static restoreStock(snaps: OrderGoodsSnapshot[]): void {
    for (let i: number = 0; i < snaps.length; i++) {
      const snap: OrderGoodsSnapshot = snaps[i];
      const goods: GoodsItem | undefined = MallStore.getGoodsById(snap.goodsId);
      if (goods === undefined) {
        continue;
      }
      for (let s: number = 0; s < goods.skus.length; s++) {
        if (goods.skus[s].skuId === snap.skuId) {
          goods.skus[s].stock = goods.skus[s].stock + snap.quantity;
          break;
        }
      }
      goods.stock = goods.stock + snap.quantity;
    }
  }

  /** 取消订单时把已核销的优惠券退回可用状态。 */
  private static restoreCoupon(couponId: string): void {
    if (couponId.length === 0) {
      return;
    }
    const used: string[] = (AppStorage.get<string[]>(StorageKeys.USED_COUPON_IDS) ?? []).slice();
    const next: string[] = [];
    for (let i: number = 0; i < used.length; i++) {
      if (used[i] !== couponId) {
        next.push(used[i]);
      }
    }
    if (next.length !== used.length) {
      AppStorage.setOrCreate<string[]>(StorageKeys.USED_COUPON_IDS, next);
      MallStore.persistString(PrefKeys.USED_COUPONS, JSON.stringify(next));
    }
  }

  static cancelOrder(orderId: string): void {
    const orders: OrderItem[] = MallStore.getOrders();
    for (let i: number = 0; i < orders.length; i++) {
      if (orders[i].orderId === orderId && orders[i].status === OrderStatus.PENDING_PAY) {
        orders[i].status = OrderStatus.CANCELLED;
        orders[i].logistics.unshift({
          time: MallStore.getNowDateTimeString(),
          statusTitle: '订单已取消',
          description: '买家主动取消了该笔未支付订单，占用库存与优惠券已释放',
          location: '线上商城'
        });
        // 未支付订单取消：库存回滚 + 优惠券退回
        MallStore.restoreStock(orders[i].items);
        MallStore.restoreCoupon(orders[i].couponId);
        break;
      }
    }
    MallStore.commitOrders(orders);
  }

  static simulateShipOrder(orderId: string): void {
    const orders: OrderItem[] = MallStore.getOrders();
    for (let i: number = 0; i < orders.length; i++) {
      if (orders[i].orderId === orderId && orders[i].status === OrderStatus.PENDING_SHIP) {
        orders[i].status = OrderStatus.PENDING_RECEIVE;
        if (orders[i].trackingNo.length === 0) {
          orders[i].trackingNo = `SF${Date.now().toString().slice(-10)}`;
        }
        orders[i].logistics.unshift({
          time: MallStore.getNowDateTimeString(),
          statusTitle: '已发货 · 运输中',
          description: `包裹已由${orders[i].carrier}揽收发出，运单号 ${orders[i].trackingNo}，正发往${orders[i].address.city}`,
          location: `${orders[i].address.province}分拨中心`
        });
        break;
      }
    }
    MallStore.commitOrders(orders);
  }

  static confirmReceipt(orderId: string): void {
    const orders: OrderItem[] = MallStore.getOrders();
    for (let i: number = 0; i < orders.length; i++) {
      if (orders[i].orderId === orderId && orders[i].status === OrderStatus.PENDING_RECEIVE) {
        orders[i].status = OrderStatus.PENDING_REVIEW;
        orders[i].logistics.unshift({
          time: MallStore.getNowDateTimeString(),
          statusTitle: '已签收',
          description: `收件人【${orders[i].address.receiverName}】已确认收货，期待您的五星好评`,
          location: `${orders[i].address.city}${orders[i].address.district}`
        });
        break;
      }
    }
    MallStore.commitOrders(orders);
  }

  static applyRefund(orderId: string, reason: string): void {
    const orders: OrderItem[] = MallStore.getOrders();
    const cleanReason: string = reason.trim().length > 0 ? reason.trim() : '协商一致申请退款';
    for (let i: number = 0; i < orders.length; i++) {
      if (orders[i].orderId === orderId) {
        // 只有已付款且未终结的订单才能发起售后，避免对已取消/已完成订单重复申请
        const status: OrderStatus = orders[i].status;
        if (status !== OrderStatus.PENDING_SHIP && status !== OrderStatus.PENDING_RECEIVE &&
          status !== OrderStatus.PENDING_REVIEW) {
          Logger.warn(TAG, `applyRefund ignored: order ${orderId} status ${status} is not refundable.`);
          break;
        }
        orders[i].status = OrderStatus.AFTER_SALE;
        orders[i].refundReason = cleanReason;
        orders[i].logistics.unshift({
          time: MallStore.getNowDateTimeString(),
          statusTitle: '售后审核中',
          description: `已提交售后退款申请（原因：${cleanReason}），客服将在24小时内优先处理`,
          location: '售后服务中心'
        });
        break;
      }
    }
    MallStore.commitOrders(orders);
  }

  static deleteOrder(orderId: string): void {
    const orders: OrderItem[] = MallStore.getOrders();
    const remaining: OrderItem[] = [];
    for (let i: number = 0; i < orders.length; i++) {
      if (orders[i].orderId === orderId) {
        // 只允许删除已终结的订单；未终结订单删除会丢失库存/优惠券回滚依据
        const status: OrderStatus = orders[i].status;
        const finished: boolean = status === OrderStatus.COMPLETED || status === OrderStatus.CANCELLED ||
          status === OrderStatus.AFTER_SALE;
        if (!finished) {
          Logger.warn(TAG, `deleteOrder ignored: order ${orderId} status ${status} is still active.`);
          remaining.push(orders[i]);
        }
      } else {
        remaining.push(orders[i]);
      }
    }
    MallStore.commitOrders(remaining);
  }

  static reorderToCart(order: OrderItem): number {
    let addedCount: number = 0;
    for (let i: number = 0; i < order.items.length; i++) {
      const snap: OrderGoodsSnapshot = order.items[i];
      const goods: GoodsItem | undefined = MallStore.getGoodsById(snap.goodsId);
      if (goods !== undefined) {
        let targetSku: SkuOption | undefined = undefined;
        for (let s: number = 0; s < goods.skus.length; s++) {
          if (goods.skus[s].skuId === snap.skuId) {
            targetSku = goods.skus[s];
            break;
          }
        }
        if (targetSku === undefined && goods.skus.length > 0) {
          targetSku = goods.skus[0];
        }
        if (targetSku !== undefined) {
          if (MallStore.addToCart(goods, targetSku, snap.quantity)) {
            addedCount += 1;
          }
        }
      }
    }
    return addedCount;
  }

  // ==================== Reviews ====================

  static getReviewsForGoods(goodsId: string): ProductReview[] {
    const all: ProductReview[] = AppStorage.get<ProductReview[]>(StorageKeys.REVIEWS) ?? [];
    const matched: ProductReview[] = [];
    for (let i: number = 0; i < all.length; i++) {
      if (all[i].goodsId === goodsId) {
        matched.push(all[i]);
      }
    }
    return matched;
  }

  /**
   * 当前用户是否已经评价过该商品（用于商品详情页防止重复刷积分）。
   * 订单评价（带 orderId）不受此限制，一单一次由订单状态机保证。
   */
  static hasReviewedGoods(goodsId: string): boolean {
    const profile: UserProfile = MallStore.getUserProfile();
    const all: ProductReview[] = AppStorage.get<ProductReview[]>(StorageKeys.REVIEWS) ?? [];
    for (let i: number = 0; i < all.length; i++) {
      if (all[i].goodsId === goodsId && all[i].userName === profile.nickname) {
        return true;
      }
    }
    return false;
  }

  /**
   * 新增一条商品评价。
   * 返回 false 表示被拒绝：同一用户对同一商品的「详情页评价」只允许一次，
   * 否则可以无限发表评价刷 +15 积分。
   */
  static addReview(
    goodsId: string,
    rating: number,
    skuLabel: string,
    content: string,
    tags: string[],
    orderId?: string
  ): boolean {
    const fromOrder: boolean = orderId !== undefined && orderId.length > 0;
    if (!fromOrder && MallStore.hasReviewedGoods(goodsId)) {
      Logger.warn(TAG, `addReview rejected: goods ${goodsId} already reviewed by current user.`);
      return false;
    }
    const profile: UserProfile = MallStore.getUserProfile();
    const all: ProductReview[] = (AppStorage.get<ProductReview[]>(StorageKeys.REVIEWS) ?? []).slice();
    const clampedRating: number = Math.max(1, Math.min(5, rating));
    const newReview: ProductReview = {
      reviewId: `rv_${Date.now()}`,
      goodsId: goodsId,
      userName: profile.nickname.length > 0 ? profile.nickname : '鸿蒙用户',
      rating: clampedRating,
      skuLabel: skuLabel.length > 0 ? skuLabel : '官方标配',
      content: content.trim(),
      createTime: MallStore.getTodayDateString(),
      hasImage: false,
      isFollowUp: false,
      tags: tags.slice()
    };
    all.unshift(newReview);
    AppStorage.setOrCreate<ProductReview[]>(StorageKeys.REVIEWS, all);
    MallStore.persistString(PrefKeys.REVIEWS, JSON.stringify(all));

    // Reward review points
    const nextProfile: UserProfile = MallStore.cloneUserProfile(profile);
    nextProfile.points += 15;
    MallStore.updateUserProfile(nextProfile);

    // If reviewing an order in PENDING_REVIEW, mark it COMPLETED
    if (orderId !== undefined && orderId.length > 0) {
      const orders: OrderItem[] = MallStore.getOrders();
      let changed: boolean = false;
      for (let i: number = 0; i < orders.length; i++) {
        if (orders[i].orderId === orderId && orders[i].status === OrderStatus.PENDING_REVIEW) {
          orders[i].status = OrderStatus.COMPLETED;
          changed = true;
          break;
        }
      }
      if (changed) {
        MallStore.commitOrders(orders);
      }
    }
    return true;
  }

  // ==================== User, Points, Balance, City & Settings ====================

  static getUserProfile(): UserProfile {
    const stored: UserProfile | undefined = AppStorage.get<UserProfile>(StorageKeys.USER_PROFILE);
    if (stored === undefined) {
      return createDefaultUserProfile();
    }
    return MallStore.cloneUserProfile(stored);
  }

  static updateUserProfile(profile: UserProfile): void {
    const copy: UserProfile = MallStore.cloneUserProfile(profile);
    AppStorage.setOrCreate<UserProfile>(StorageKeys.USER_PROFILE, copy);
    MallStore.persistString(PrefKeys.USER_PROFILE, JSON.stringify(copy));
    // 登录态下的积分/余额/连签要回写到账号列表，否则退出再登录会被旧快照覆盖
    if (copy.isLoggedIn && copy.username.length > 0) {
      AccountUtil.syncAccountStats(
        copy.username,
        copy.nickname,
        copy.points,
        copy.balance,
        copy.checkInStreak,
        copy.lastCheckInDate
      ).catch((err: BusinessError): void => {
        Logger.warn(TAG, `Failed to sync account stats: ${err.message}`);
      });
    }
  }

  static performDailyCheckIn(): boolean {
    const profile: UserProfile = MallStore.getUserProfile();
    const today: string = MallStore.getTodayDateString();
    if (profile.lastCheckInDate === today) {
      return false;
    }
    const nextProfile: UserProfile = MallStore.cloneUserProfile(profile);
    nextProfile.lastCheckInDate = today;
    // 断签（上次签到不是昨天）时连续天数重新从 1 开始，避免跨月累加成虚假连签
    const yesterday: string = MallStore.getYesterdayDateString();
    nextProfile.checkInStreak = profile.lastCheckInDate === yesterday ? profile.checkInStreak + 1 : 1;
    nextProfile.points += CommonConstants.DAILY_CHECKIN_POINTS;
    MallStore.updateUserProfile(nextProfile);
    return true;
  }

  static rechargeBalance(amount: number): void {
    if (amount <= 0) {
      return;
    }
    const profile: UserProfile = MallStore.getUserProfile();
    const nextProfile: UserProfile = MallStore.cloneUserProfile(profile);
    nextProfile.balance = Math.round((nextProfile.balance + amount) * 100) / 100;
    MallStore.updateUserProfile(nextProfile);
  }

  static redeemPointsItem(goods: GoodsItem): boolean {
    if (goods.pointsCost <= 0) {
      return false;
    }
    const profile: UserProfile = MallStore.getUserProfile();
    if (profile.points < goods.pointsCost) {
      return false;
    }

    const nextProfile: UserProfile = MallStore.cloneUserProfile(profile);
    nextProfile.points -= goods.pointsCost;
    MallStore.updateUserProfile(nextProfile);

    const addr: AddressItem = MallStore.getDefaultAddress() ?? createSeedAddresses()[0];
    const firstSku: SkuOption | undefined = goods.skus.length > 0 ? goods.skus[0] : undefined;
    const snapshot: OrderGoodsSnapshot = {
      goodsId: goods.id,
      skuId: firstSku !== undefined ? firstSku.skuId : `${goods.id}_pts`,
      title: `[积分兑换] ${goods.title}`,
      imageName: goods.imageName,
      skuLabel: firstSku !== undefined ? `${firstSku.color} / ${firstSku.edition}` : '积分专享版',
      price: 0,
      quantity: 1
    };

    const nowTime: string = MallStore.getNowDateTimeString();
    MallStore.orderSeqCounter += 1;
    const redeemOrder: OrderItem = {
      orderId: `HM_PTS_${Date.now()}${MallStore.orderSeqCounter}`,
      createTime: nowTime,
      status: OrderStatus.PENDING_SHIP,
      items: [snapshot],
      subtotal: 0,
      discountAmount: 0,
      shippingFee: 0,
      totalAmount: 0,
      couponId: '',
      address: MallStore.cloneAddress(addr),
      paymentMethod: PaymentMethod.BALANCE,
      note: `已使用 ${goods.pointsCost} 会员积分全额兑换`,
      trackingNo: `SF${Date.now().toString().slice(-10)}`,
      carrier: '顺丰速运',
      logistics: [
        {
          time: nowTime,
          statusTitle: '积分兑换成功 · 待发货',
          description: `已扣除 ${goods.pointsCost} 积分，礼品仓正在安排发货`,
          location: '鸿蒙会员礼品中心'
        }
      ],
      refundReason: ''
    };

    const currentOrders: OrderItem[] = MallStore.getOrders();
    currentOrders.unshift(redeemOrder);
    MallStore.commitOrders(currentOrders);
    return true;
  }

  static setCurrentCity(city: string): void {
    const cleanCity: string = city.trim();
    if (cleanCity.length === 0) {
      return;
    }
    AppStorage.setOrCreate<string>(StorageKeys.CURRENT_CITY, cleanCity);
    MallStore.persistString(PrefKeys.CURRENT_CITY, cleanCity);
  }

  static async setPrivacyMode(enabled: boolean): Promise<boolean> {
    AppStorage.setOrCreate<boolean>(StorageKeys.PRIVACY_MODE, enabled);
    await PreferencesUtil.putBoolean(PrefKeys.PRIVACY_MODE, enabled);
    return await WindowPrivacyUtil.setPrivacyMode(enabled);
  }

  static setBiometricPayEnabled(enabled: boolean): void {
    AppStorage.setOrCreate<boolean>(StorageKeys.BIOMETRIC_PAY_ENABLED, enabled);
    MallStore.persistBoolean(PrefKeys.BIOMETRIC_PAY, enabled);
  }

  static setPaymentPin(pin: string): void {
    const cleanPin: string = pin.trim();
    if (cleanPin.length !== 6) {
      return;
    }
    AppStorage.setOrCreate<string>(StorageKeys.PAYMENT_PIN, cleanPin);
    MallStore.persistString(PrefKeys.PAYMENT_PIN, cleanPin);
  }
}
