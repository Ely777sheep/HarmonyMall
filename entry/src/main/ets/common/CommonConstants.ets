import { GoodsCategory } from '../model/MallModels';

export class CommonConstants {
  // App Metadata
  static readonly APP_NAME: string = '鸿蒙优品商城';
  static readonly PREFERENCES_NAME: string = 'harmony_mall_prefs';
  static readonly DEFAULT_CITY: string = '北京市';
  static readonly DEFAULT_PAYMENT_PIN: string = '123456';

  // Layout Dimensions
  static readonly FULL_PERCENT: string = '100%';
  static readonly HALF_PERCENT: string = '50%';
  static readonly PAGE_PADDING: number = 12;
  static readonly CARD_RADIUS: number = 12;
  static readonly SMALL_RADIUS: number = 8;
  static readonly TAB_BAR_HEIGHT: number = 56;
  static readonly HEADER_HEIGHT: number = 52;
  static readonly BANNER_HEIGHT: number = 168;

  // Refresh & Load More Thresholds (Course Ch.2 List mechanics)
  static readonly REFRESH_THRESHOLD: number = 64;
  static readonly REFRESH_MAX_OFFSET: number = 110;
  static readonly REFRESH_DURATION_MS: number = 700;
  static readonly LOAD_MORE_PAGE_SIZE: number = 10;
  static readonly BACK_TO_TOP_THRESHOLD: number = 420;

  // Commerce Business Rules
  static readonly FREE_SHIPPING_THRESHOLD: number = 99;
  static readonly STANDARD_SHIPPING_FEE: number = 10;
  static readonly DAILY_CHECKIN_POINTS: number = 20;
  static readonly MAX_SEARCH_HISTORY: number = 12;
  static readonly MAX_FOOTPRINTS: number = 50;

  // Common UI Strings
  static readonly PULL_DOWN_TEXT: string = '下拉刷新好物';
  static readonly RELEASE_REFRESH_TEXT: string = '释放立即刷新';
  static readonly REFRESHING_TEXT: string = '正在刷新...';
  static readonly REFRESH_SUCCESS_TEXT: string = '已为您更新最新好物';
  static readonly REACH_BOTTOM_TEXT: string = '已经到底了';
  static readonly LOAD_MORE_TEXT: string = '上拉加载更多...';

  // Colors
  static readonly PAGE_BG_COLOR: string = '#F4F5F7';
  static readonly CARD_BG_COLOR: string = '#FFFFFF';
  static readonly TEXT_PRIMARY: string = '#182431';
  static readonly TEXT_SECONDARY: string = '#667085';
  static readonly TEXT_MUTED: string = '#98A2B3';
  static readonly DIVIDER_COLOR: string = '#EAECF0';
  static readonly SUCCESS_COLOR: string = '#12B76A';
  static readonly WARNING_COLOR: string = '#F79009';
  static readonly DANGER_COLOR: string = '#E53935';

  // Category Tab Order (Matches DESIGN_CONTRACT Section 1.1)
  static readonly CATEGORY_LIST: GoodsCategory[] = [
    GoodsCategory.FEATURED,
    GoodsCategory.PHONE,
    GoodsCategory.CLOTHES,
    GoodsCategory.OUTFIT,
    GoodsCategory.HOME,
    GoodsCategory.DIGITAL,
    GoodsCategory.BEAUTY,
    GoodsCategory.FRESH
  ];

  // Sub-categories rendered via ForEach in TabBarsComponent (all 7 tabs after 精选)
  static readonly SUB_CATEGORY_LIST: GoodsCategory[] = [
    GoodsCategory.PHONE,
    GoodsCategory.CLOTHES,
    GoodsCategory.OUTFIT,
    GoodsCategory.HOME,
    GoodsCategory.DIGITAL,
    GoodsCategory.BEAUTY,
    GoodsCategory.FRESH
  ];

  // Hot Search Keywords
  static readonly HOT_SEARCH_KEYWORDS: string[] = [
    '鸿蒙旗舰手机',
    '主动降噪耳机',
    '羊绒大衣',
    '智能扫地机器人',
    '玻尿酸精华液',
    '车厘子礼盒',
    '折叠屏手机',
    '轻奢通勤穿搭',
    '人体工学椅',
    '机械键盘'
  ];

  // Hot Cities
  static readonly HOT_CITIES: string[] = [
    '北京市',
    '上海市',
    '广州市',
    '深圳市',
    '杭州市',
    '成都市',
    '南京市',
    '武汉市',
    '西安市',
    '重庆市',
    '苏州市',
    '长沙市'
  ];
}

export class StorageKeys {
  static readonly THEME_ID: string = 'mall_theme_id';
  static readonly CURRENT_CITY: string = 'mall_current_city';
  static readonly CART_ITEMS: string = 'mall_cart_items';
  static readonly CART_TOTAL_COUNT: string = 'mall_cart_total_count';
  static readonly ORDERS: string = 'mall_orders';
  static readonly ADDRESSES: string = 'mall_addresses';
  static readonly SELECTED_CHECKOUT_ADDRESS_ID: string = 'mall_checkout_addr_id';
  static readonly FAVORITE_IDS: string = 'mall_favorite_ids';
  static readonly FOOTPRINTS: string = 'mall_footprints';
  static readonly CLAIMED_COUPON_IDS: string = 'mall_claimed_coupon_ids';
  static readonly USED_COUPON_IDS: string = 'mall_used_coupon_ids';
  static readonly SEARCH_HISTORY: string = 'mall_search_history';
  static readonly REVIEWS: string = 'mall_reviews';
  static readonly USER_PROFILE: string = 'mall_user_profile';
  static readonly PRIVACY_MODE: string = 'mall_privacy_mode';
  static readonly BIOMETRIC_PAY_ENABLED: string = 'mall_biometric_pay';
  static readonly PAYMENT_PIN: string = 'mall_payment_pin';
  static readonly MAIN_TAB_INDEX: string = 'mall_main_tab_index';
}

export class PrefKeys {
  static readonly THEME_ID: string = 'pref_theme_id';
  static readonly CURRENT_CITY: string = 'pref_current_city';
  static readonly CART_ITEMS: string = 'pref_cart_items';
  static readonly ORDERS: string = 'pref_orders';
  static readonly ADDRESSES: string = 'pref_addresses';
  static readonly FAVORITE_IDS: string = 'pref_favorite_ids';
  static readonly FOOTPRINTS: string = 'pref_footprints';
  static readonly CLAIMED_COUPONS: string = 'pref_claimed_coupons';
  static readonly USED_COUPONS: string = 'pref_used_coupons';
  static readonly SEARCH_HISTORY: string = 'pref_search_history';
  static readonly REVIEWS: string = 'pref_reviews';
  static readonly USER_PROFILE: string = 'pref_user_profile';
  static readonly PRIVACY_MODE: string = 'pref_privacy_mode';
  static readonly BIOMETRIC_PAY: string = 'pref_biometric_pay';
  static readonly PAYMENT_PIN: string = 'pref_payment_pin';
  static readonly ACCOUNTS_MAP: string = 'pref_accounts_map';
}

export class RouteUrls {
  static readonly LIST_INDEX: string = 'pages/ListIndex';
  static readonly CITY_SEARCH: string = 'pages/CitySearchPage';
  static readonly SEARCH: string = 'pages/SearchPage';
  static readonly ACTIVITY: string = 'pages/ActivityPage';
  static readonly GOODS_DETAIL: string = 'pages/GoodsDetailPage';
  static readonly CART: string = 'pages/CartPage';
  static readonly CHECKOUT: string = 'pages/CheckoutPage';
  static readonly ADDRESS_MANAGE: string = 'pages/AddressManagePage';
  static readonly ORDER_LIST: string = 'pages/OrderListPage';
  static readonly ACCOUNT: string = 'pages/AccountPage';
  static readonly FAVORITES: string = 'pages/FavoritesPage';
  static readonly FOOTPRINTS: string = 'pages/FootprintsPage';
  static readonly COUPON_CENTER: string = 'pages/CouponCenterPage';
  static readonly SETTINGS: string = 'pages/SettingsPage';
}

/**
 * 统一金额展示格式：保留两位小数，并对非法值兜底为 0.00。
 * 全站价格文案都应经过该函数，避免同一商品在不同页面显示为 19 / 19.0 / 19.00。
 */
export function formatPrice(value: number): string {
  if (!Number.isFinite(value)) {
    return '0.00';
  }
  return value.toFixed(2);
}

/**
 * 校验手机号：中国大陆 11 位手机号，或 7~20 位的固话/座机（允许 - 与空格）。
 * 收货地址里既可能填手机也可能填座机，所以这里不做成「必须 1 开头 11 位」。
 */
export function isValidPhone(raw: string): boolean {
  const phone: string = raw.trim();
  if (phone.length === 0) {
    return false;
  }
  if (/^1[3-9]\d{9}$/.test(phone)) {
    return true;
  }
  return /^[0-9][0-9\-\s]{5,18}[0-9]$/.test(phone);
}

/**
 * 距离今天 24:00 还有多少秒。
 * 秒杀场次按「每日一场、当日 24 点结束」计算，倒计时不再是从 7200 硬编码开始的自循环。
 */
export function getSecondsToDayEnd(): number {
  const now: Date = new Date();
  const endOfDay: Date = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 999);
  const diff: number = Math.floor((endOfDay.getTime() - now.getTime()) / 1000);
  return diff > 0 ? diff : 0;
}

/**
 * 两位数补零。
 */
export function padTwo(value: number): string {
  const safe: number = Number.isFinite(value) && value > 0 ? Math.floor(value) : 0;
  return safe < 10 ? `0${safe}` : `${safe}`;
}

export function resolveMedia(name: string): Resource {
  switch (name) {
    // App & Banner & State Illustrations (Section 4.1)
    case 'app_icon':
      return $r('app.media.app_icon');
    case 'banner_flash_sale':
      return $r('app.media.banner_flash_sale');
    case 'banner_phone_new':
      return $r('app.media.banner_phone_new');
    case 'banner_fashion_week':
      return $r('app.media.banner_fashion_week');
    case 'banner_home_living':
      return $r('app.media.banner_home_living');
    case 'avatar_default':
      return $r('app.media.avatar_default');
    case 'empty_cart':
      return $r('app.media.empty_cart');
    case 'empty_order':
      return $r('app.media.empty_order');

    // Product Category Media (Section 4.2)
    case 'goods_phone_1':
      return $r('app.media.goods_phone_1');
    case 'goods_phone_2':
      return $r('app.media.goods_phone_2');
    case 'goods_phone_3':
      return $r('app.media.goods_phone_3');
    case 'goods_phone_4':
      return $r('app.media.goods_phone_4');

    case 'goods_clothes_1':
      return $r('app.media.goods_clothes_1');
    case 'goods_clothes_2':
      return $r('app.media.goods_clothes_2');
    case 'goods_clothes_3':
      return $r('app.media.goods_clothes_3');
    case 'goods_clothes_4':
      return $r('app.media.goods_clothes_4');

    case 'goods_outfit_1':
      return $r('app.media.goods_outfit_1');
    case 'goods_outfit_2':
      return $r('app.media.goods_outfit_2');
    case 'goods_outfit_3':
      return $r('app.media.goods_outfit_3');
    case 'goods_outfit_4':
      return $r('app.media.goods_outfit_4');

    case 'goods_home_1':
      return $r('app.media.goods_home_1');
    case 'goods_home_2':
      return $r('app.media.goods_home_2');
    case 'goods_home_3':
      return $r('app.media.goods_home_3');
    case 'goods_home_4':
      return $r('app.media.goods_home_4');

    case 'goods_digital_1':
      return $r('app.media.goods_digital_1');
    case 'goods_digital_2':
      return $r('app.media.goods_digital_2');
    case 'goods_digital_3':
      return $r('app.media.goods_digital_3');
    case 'goods_digital_4':
      return $r('app.media.goods_digital_4');

    case 'goods_beauty_1':
      return $r('app.media.goods_beauty_1');
    case 'goods_beauty_2':
      return $r('app.media.goods_beauty_2');
    case 'goods_beauty_3':
      return $r('app.media.goods_beauty_3');
    case 'goods_beauty_4':
      return $r('app.media.goods_beauty_4');

    case 'goods_fresh_1':
      return $r('app.media.goods_fresh_1');
    case 'goods_fresh_2':
      return $r('app.media.goods_fresh_2');
    case 'goods_fresh_3':
      return $r('app.media.goods_fresh_3');
    case 'goods_fresh_4':
      return $r('app.media.goods_fresh_4');

    case 'goods_featured_1':
      return $r('app.media.goods_featured_1');
    case 'goods_featured_2':
      return $r('app.media.goods_featured_2');
    case 'goods_featured_3':
      return $r('app.media.goods_featured_3');
    case 'goods_featured_4':
      return $r('app.media.goods_featured_4');

    // UI Icons (Section 4.3)
    case 'ic_home':
      return $r('app.media.ic_home');
    case 'ic_category':
      return $r('app.media.ic_category');
    case 'ic_cart':
      return $r('app.media.ic_cart');
    case 'ic_mine':
      return $r('app.media.ic_mine');
    case 'ic_search':
      return $r('app.media.ic_search');
    case 'ic_location':
      return $r('app.media.ic_location');
    case 'ic_back':
      return $r('app.media.ic_back');
    case 'ic_star':
      return $r('app.media.ic_star');
    case 'ic_heart':
      return $r('app.media.ic_heart');
    case 'ic_heart_fill':
      return $r('app.media.ic_heart_fill');
    case 'ic_service':
      return $r('app.media.ic_service');
    case 'ic_coupon':
      return $r('app.media.ic_coupon');
    case 'ic_flash':
      return $r('app.media.ic_flash');
    case 'ic_top':
      return $r('app.media.ic_top');
    case 'ic_grid':
      return $r('app.media.ic_grid');
    case 'ic_list':
      return $r('app.media.ic_list');
    case 'ic_refresh':
      return $r('app.media.ic_refresh');
    case 'ic_check':
      return $r('app.media.ic_check');
    case 'ic_delete':
      return $r('app.media.ic_delete');
    case 'ic_edit':
      return $r('app.media.ic_edit');
    case 'ic_settings':
      return $r('app.media.ic_settings');
    case 'ic_shield':
      return $r('app.media.ic_shield');
    case 'ic_theme':
      return $r('app.media.ic_theme');
    case 'ic_truck':
      return $r('app.media.ic_truck');
    case 'ic_gift':
      return $r('app.media.ic_gift');

    default:
      return $r('app.media.goods_featured_1');
  }
}
