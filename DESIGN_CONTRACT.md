# HarmonyMall — Architecture & Design Contract

> **Target Platform**: HarmonyOS Next (API 12+ / HarmonyOS 5.0.0 Release), DevEco Studio 5.0.0+, Stage Model, ArkTS (Strict Static Typing)  
> **Workspace Path**: `D:\homework\HarmonyMall` (ASCII-only path per course manual)  
> **Bundle Name**: `com.homework.harmonymall`  
> **App Display Name**: `鸿蒙优品商城` (`HarmonyMall`)

---

## 1. Course Grading & Technical Compliance Matrix

### 1.1 Mandatory Course File Structure (`《移动应用开发》课程大作业(1).pdf` Ch. 2 商城)

All 8 reference files MUST exist at these exact paths under `entry/src/main/ets/` and implement every required mechanism:

| Required Path | Grading Role | Implementation Contract |
|---|---|---|
| `common/CommonConstants.ets` | 常量集合文件 | All layout sizes, refresh thresholds, category definitions, storage keys, route URLs, sort types, default values, and UI strings/colors constants. |
| `entryability/EntryAbility.ets` | 应用入口，生命周期 | Initializes `MallStore` defaults, `PreferencesUtil`, `AccountUtil`, `WindowPrivacyUtil` (binds main `window.Window`), loads `pages/ListIndex`. |
| `pages/ListIndex.ets` | 页面入口 (`@Entry`) | First entry in `main_pages.json`. Hosts the 4-tab Bottom Navigation (`商城首页` / `全部分类` / `购物车` with dynamic badge / `个人中心`) with smooth tab animation and renders `TabBarsComponent` on Tab 0. |
| `view/TabBarsComponent.ets` | Tabs 组件 | Uses `Navigation` (with `.title('商城')` + `.titleMode(NavigationTitleMode.Mini)` + `.hideBackButton(true)`) + `Tabs` (`onAnimationStart` & `onChange` synchronized transitions). Categories: **`精选`**, **`手机`**, **`服饰`**, **`穿搭`**, **`家居`**, plus **`数码`**, **`美妆`**, **`生鲜`**. Following PDF §2.4.1, **`精选`** has dedicated rich layout code (Promo Banner Swiper, 8-item Quick-Action Grid, Flash Sale countdown bar, Sort/Filter bar, Single/Two-Column toggle, `GoodsListComponent`), while the other 7 tabs are rendered via `ForEach` with category promo banner + Sort/Filter bar + filtered `GoodsListComponent`. |
| `view/GoodsListComponent.ets` | 商品列表组件 | Uses **`Scroll` + `List` + `LazyForEach`** backed by `ListDataSource` (`IDataSource`). Supports custom `TouchEvent` pull-down refresh (`PutDownRefreshLayout`), lazy load-more on bottom swipe/scroll edge, bottom **"已经到底了"** tip + **`EdgeEffect.Spring`** rebound, Single-column & Two-column waterfall toggle, and Floating **Back-to-Top** button. |
| `view/PutDownRefreshLayout.ets` | 下拉刷新组件 | Custom pull-down refresh header layout (`PutDownRefreshLayout`) displaying pull prompt / release prompt / `LoadingProgress` spinning animation + `"正在刷新"` text. |
| `viewmodel/InitialData.ets` | 初始化数据 | 40+ richly detailed products across all 8 categories (with SKUs, dynamic prices, stock, specs, reviews, gallery images), promo banners, quick-action entries, flash-sale items, coupons, A–Z cities (`AlphabetIndexer`), and demo seed orders/addresses. |
| `viewmodel/ListDataSource.ets` | List 懒加载数据源 | `BasicDataSource<T>` and `ListDataSource` implementing ArkUI `IDataSource` with full `DataChangeListener` lifecycle (`notifyDataReload`, `notifyDataAdd`, `notifyDataChange`, `notifyDataDelete`). |

### 1.2 Extended Course Techniques Integrated (`程序设计手册.pdf` & Ch. 3 信息流)

1. **ArkData Preferences (`@kit.ArkData` / `preferences`)**: Persists selected Theme (`活力红` / `科技蓝` / `尊享黑金` / `森系绿`), Cart items, Shipping Addresses, Orders, Favorites, Footprints, Claimed Coupons, Search History, User Reviews, Daily Check-in streak & points, Account Profile, Privacy Window setting, and Current City.
2. **Basic Services Kit — AppAccount (`@kit.BasicServicesKit` / `appAccount`)**: Integrated in `AccountUtil.ets` alongside `PreferencesUtil` fallback for reliable registration, login, profile edit, account switching, logout, and account deletion on both real devices and emulators.
3. **User Authentication Kit (`@kit.UserAuthenticationKit` / `userAuth`)**: Integrated in `UserAuthUtil.ets` & `PaymentAuthDialog.ets` (`getAvailableStatus`, `getUserAuthInstance` with `FACE` / `FINGERPRINT` / `PIN`, `AuthTrustLevel.ATL1`) with a **simulator-safe 6-digit Payment PIN Keyboard Dialog fallback** (demo PIN: `123456`).
4. **Privacy Window Anti-Screenshot (`window.setWindowPrivacyMode`)**: Configured with `"ohos.permission.PRIVACY_WINDOW"` in `module.json5` and controllable from `SettingsPage.ets` via `WindowPrivacyUtil.ets` (with simulator-safe `try/catch` feedback).
5. **Ch. 3 信息流 Enhancements**: City/Location Selector (`pages/CitySearchPage.ets`) with `AlphabetIndexer` A–Z quick jump + location permission request (`ohos.permission.APPROXIMATELY_LOCATION` with simulator fallback), synchronized `Tabs` animation (`onAnimationStart`), Bottom Tab switch micro-animation, and Floating Back-to-Top button.

---

## 2. Strict ArkTS Static Typing Rules (`04.ArkTS基础语法.pdf`)

Every builder MUST obey these rules strictly — zero violations allowed:

1. **NO `any` and NO `unknown`**: Every variable, parameter, return type, array, and generic must have an explicit concrete type. In `catch (err)`: cast via `const error: BusinessError = err as BusinessError;` (or log `JSON.stringify(err)`).
2. **NO Untyped Object Literals**: Every `{ ... }` literal MUST be assigned to a declared `interface` or `class`, or passed directly to a parameter whose type is an explicit `interface`/`class`.
   - Always type router params:
     ```ts
     const routeParams: GoodsDetailRouteParams = { goodsId: item.id };
     router.pushUrl({ url: RouteUrls.GOODS_DETAIL, params: routeParams });
     ```
   - On receiving page:
     ```ts
     const params: GoodsDetailRouteParams | undefined = router.getParams() as GoodsDetailRouteParams | undefined;
     ```
3. **NO Inline Object Types**: Never write `item: { id: string; name: string }`. Always define a named `interface` or `class` in `model/MallModels.ets`.
4. **NO Object Spread (`{ ...obj }`)**: Never clone objects with `{ ...obj }`. Use explicit constructor calls, `clone()` methods, or explicit field-by-field object construction. For arrays, use `.slice()` or explicit loops.
5. **NO Destructuring**: Avoid `const { a, b } = obj` or `({ id }) => ...`. Access properties explicitly (`obj.a`, `item.id`).
6. **NO Dynamic Property Mutation / `delete` / `prototype` / `var` / `in` / `for..in`**: Use `const`/`let`, optional class fields (`field?: string`), `Map<K, V>` or `Array<T>`, and `for (let i = 0; i < arr.length; i++)` or `for (const item of arr)`.
7. **Explicit Return Types & Null Safety**: Every function and class method MUST declare explicit parameter types and return type (`void`, `string`, `number`, `boolean`, `Promise<void>`, etc.). Always guard nullable values using `if (x !== undefined && x !== null)`, `?.`, or `??`.
8. **State Reactivity Pattern (ArkTS API 12 Safe)**:
   - Global collections in `AppStorage` (`CART_ITEMS`, `ORDERS`, `ADDRESSES`, `FAVORITES`, `FOOTPRINTS`, etc.) are ALWAYS updated by **replacing the top-level array/object reference** via `AppStorage.setOrCreate(...)` inside `MallStore`.
   - Components consume global state via `@StorageProp(StorageKeys.XXX)` or `@StorageLink(StorageKeys.XXX)` and call `MallStore.xxx(...)` for all mutations.
   - Avoid `@ObjectLink` pitfalls on plain interfaces; use immutable replacement or `@Observed` classes only where needed.
9. **Standard API 12 Imports**:
   - UI / Router / Prompt / Window: `import { router, promptAction, window } from '@kit.ArkUI';`
   - Preferences: `import { preferences } from '@kit.ArkData';`
   - Ability / Context / Permissions: `import { UIAbility, AbilityConstant, Want, common, abilityAccessCtrl, Permissions } from '@kit.AbilityKit';`
   - Basic Services / Errors / AppAccount: `import { BusinessError } from '@kit.BasicServicesKit';` and `import { appAccount } from '@kit.BasicServicesKit';`
   - User Auth: `import { userAuth } from '@kit.UserAuthenticationKit';`
   - Logging: `import { hilog } from '@kit.PerformanceAnalysisKit';`

---

## 3. Project Configuration & `module.json5` Contract

### 3.1 SDK & Build Config (Aligned with DevEco Studio 5.0.0 Release / HarmonyOS 5.0.0(12))
- `hvigor/hvigor-config.json5`: `{ "modelVersion": "5.0.0", "dependencies": {}, "execution": {}, "logging": {}, "debugging": {}, "nodeOptions": {} }`
- Root `oh-package.json5`: `{ "modelVersion": "5.0.0", "description": "HarmonyMall Full-Featured E-Commerce App", "dependencies": {}, "devDependencies": {} }`
- Root `hvigorfile.ts`: `import { appTasks } from '@ohos/hvigor-ohos-plugin'; export default { system: appTasks, plugins: [] }`
- Entry `hvigorfile.ts`: `import { hapTasks } from '@ohos/hvigor-ohos-plugin'; export default { system: hapTasks, plugins: [] }`
- Root `build-profile.json5`: `app.products[0]` with `name: "default"`, `signingConfig: "default"`, `compatibleSdkVersion: "5.0.0(12)"`, `runtimeOS: "HarmonyOS"`; `modules: [{ name: "entry", srcPath: "./entry", targets: [{ name: "default", applyToProducts: ["default"] }] }]`.
- `AppScope/app.json5`: `bundleName: "com.homework.harmonymall"`, `vendor: "homework"`, `versionCode: 1000000`, `versionName: "1.0.0"`, `icon: "$media:app_icon"`, `label: "$string:app_name"`.
- Zero third-party ohpm runtime dependencies required (100% pure HarmonyOS SDK kits -> compiles offline out-of-the-box with zero network fetch!).
- Note: Per `#4`, no assets exist in the course zip, so `foundation` generates all local PNG/SVG media files listed in Section 4 directly (e.g. via Python/Pillow or crisp SVG/PNG generation).

### 3.2 `entry/src/main/module.json5` Permissions
Declare these permissions cleanly:
```json5
"requestPermissions": [
  {
    "name": "ohos.permission.PRIVACY_WINDOW"
  },
  {
    "name": "ohos.permission.ACCESS_BIOMETRIC"
  },
  {
    "name": "ohos.permission.APPROXIMATELY_LOCATION",
    "reason": "$string:location_permission_reason",
    "usedScene": {
      "abilities": ["EntryAbility"],
      "when": "inuse"
    }
  }
]
```
> **IMPORTANT**: Because `APPROXIMATELY_LOCATION` is a `user_grant` permission, `string.json` MUST define `"location_permission_reason"` (e.g., `"用于自动定位您所在的城市以推荐本地配送与门店服务"`).

### 3.3 Registered Routes (`entry/src/main/resources/base/profile/main_pages.json`)
Exact 14 pages registered (first entry MUST be `pages/ListIndex`):
```json
{
  "src": [
    "pages/ListIndex",
    "pages/CitySearchPage",
    "pages/SearchPage",
    "pages/ActivityPage",
    "pages/GoodsDetailPage",
    "pages/CartPage",
    "pages/CheckoutPage",
    "pages/AddressManagePage",
    "pages/OrderListPage",
    "pages/AccountPage",
    "pages/FavoritesPage",
    "pages/FootprintsPage",
    "pages/CouponCenterPage",
    "pages/SettingsPage"
  ]
}
```

---

## 4. Visual & Local Media Asset Manifest

All images MUST exist locally under `entry/src/main/resources/base/media/` (zero broken remote URLs). Foundation builder will generate crisp, high-resolution local assets (PNG/SVG) matching EVERY name below. **Builders MUST ONLY reference media names listed in this table.**

### 4.1 App & Banner Media (`$r('app.media.<name>')`)
| Resource Name | Usage |
|---|---|
| `app_icon` | App icon (`AppScope/resources/base/media/app_icon.png` & entry icon) |
| `banner_flash_sale` | Promo Swiper slide 1 (限时秒杀 5折起) |
| `banner_phone_new` | Promo Swiper slide 2 (旗舰手机新品首发) |
| `banner_fashion_week` | Promo Swiper slide 3 (秋冬潮流穿搭节) |
| `banner_home_living` | Promo Swiper slide 4 (品质家居焕新季) |
| `avatar_default` | Default user avatar |
| `empty_cart` | Empty cart illustration |
| `empty_order` | Empty order / list illustration |

### 4.2 Product Category & Gallery Media (`$r('app.media.<name>')`)
Each of the 8 categories has 4 distinct high-res product images (32 product artworks total), and every product uses a primary image + 2 category/detail showcase images in its `gallery: Resource[]`:
- **手机 (`phone`)**: `goods_phone_1`, `goods_phone_2`, `goods_phone_3`, `goods_phone_4`
- **服饰 (`clothes`)**: `goods_clothes_1`, `goods_clothes_2`, `goods_clothes_3`, `goods_clothes_4`
- **穿搭 (`outfit`)**: `goods_outfit_1`, `goods_outfit_2`, `goods_outfit_3`, `goods_outfit_4`
- **家居 (`home`)**: `goods_home_1`, `goods_home_2`, `goods_home_3`, `goods_home_4`
- **数码 (`digital`)**: `goods_digital_1`, `goods_digital_2`, `goods_digital_3`, `goods_digital_4`
- **美妆 (`beauty`)**: `goods_beauty_1`, `goods_beauty_2`, `goods_beauty_3`, `goods_beauty_4`
- **生鲜 (`fresh`)**: `goods_fresh_1`, `goods_fresh_2`, `goods_fresh_3`, `goods_fresh_4`
- **精选爆款 (`featured`)**: `goods_featured_1`, `goods_featured_2`, `goods_featured_3`, `goods_featured_4`

### 4.3 UI Icons
For crisp, theme-tintable UI icons, use HarmonyOS built-in `SymbolGlyph($r('sys.symbol.xxx'))` (supported natively in API 12!) OR local SVG icons (`ic_home`, `ic_category`, `ic_cart`, `ic_mine`, `ic_search`, `ic_location`, `ic_back`, `ic_star`, `ic_heart`, `ic_heart_fill`, `ic_service`, `ic_coupon`, `ic_flash`, `ic_top`, `ic_grid`, `ic_list`, `ic_refresh`, `ic_check`, `ic_delete`, `ic_edit`, `ic_settings`, `ic_shield`, `ic_theme`, `ic_truck`, `ic_gift`) stored in `entry/src/main/resources/base/media/` as `.svg` files!
> **RULE**: Prefer local `$r('app.media.ic_xxx')` SVGs with `.fillColor(...)` over `sys.symbol` so there is ZERO risk of a missing symbol name across API 12 minor revisions! Foundation builder will create all 25 SVG icons above.

---

## 5. Exact Data Models & Interfaces (`entry/src/main/ets/model/MallModels.ets`)

All domain types live in a SINGLE file `entry/src/main/ets/model/MallModels.ets` to eliminate circular dependencies.

```ts
// ==================== Enums ====================

export enum GoodsCategory {
  FEATURED = '精选',
  PHONE = '手机',
  CLOTHES = '服饰',
  OUTFIT = '穿搭',
  HOME = '家居',
  DIGITAL = '数码',
  BEAUTY = '美妆',
  FRESH = '生鲜'
}

export enum SortType {
  DEFAULT = 'default',        // 综合
  SALES_DESC = 'sales_desc',  // 销量
  PRICE_ASC = 'price_asc',    // 价格升序
  PRICE_DESC = 'price_desc',  // 价格降序
  RATING_DESC = 'rating_desc' // 好评率
}

export enum OrderStatus {
  PENDING_PAY = 'pending_pay',       // 待付款
  PENDING_SHIP = 'pending_ship',     // 待发货
  PENDING_RECEIVE = 'pending_receive', // 待收货
  PENDING_REVIEW = 'pending_review', // 待评价
  COMPLETED = 'completed',           // 已完成
  AFTER_SALE = 'after_sale',         // 售后/退款中
  CANCELLED = 'cancelled'            // 已取消
}

export enum PaymentMethod {
  BALANCE = 'balance',     // 账户余额
  HUAWEI_PAY = 'huawei_pay', // 华为支付
  BANK_CARD = 'bank_card', // 银行卡快捷支付
  MOCK_PAY = 'mock_pay'    // 模拟快捷支付
}

export enum ThemeId {
  RED = 'red',     // 活力红
  BLUE = 'blue',   // 科技蓝
  GOLD = 'gold',   // 尊享黑金
  GREEN = 'green'  // 森系绿
}

export enum ActivityMode {
  FLASH_SALE = 'flash_sale',
  NEW_ARRIVALS = 'new_arrivals',
  HOT_RANKING = 'hot_ranking',
  GROUP_BUY = 'group_buy',
  POINTS_MALL = 'points_mall',
  DAILY_PICKS = 'daily_picks'
}

// ==================== Theme ====================

export interface ThemePalette {
  id: ThemeId;
  name: string;
  description: string;
  primaryColor: string;
  primaryDarkColor: string;
  primaryLightColor: string;
  accentColor: string;
  headerBgColor: string;
  headerTextColor: string;
  priceColor: string;
  badgeBgColor: string;
}

// ==================== Product & Catalog ====================

export interface SkuOption {
  skuId: string;
  color: string;
  edition: string;
  price: number;
  stock: number;
}

export interface ProductSpecItem {
  label: string;
  value: string;
}

export interface ProductReview {
  reviewId: string;
  goodsId: string;
  userName: string;
  rating: number;         // 1 - 5
  skuLabel: string;
  content: string;
  createTime: string;
  hasImage: boolean;
  isFollowUp: boolean;
  tags: string[];
}

export class GoodsItem {
  id: string = '';
  title: string = '';
  subtitle: string = '';
  category: GoodsCategory = GoodsCategory.FEATURED;
  subCategory: string = '';
  brand: string = '';
  price: number = 0;
  originalPrice: number = 0;
  groupBuyPrice: number = 0;
  pointsCost: number = 0;        // > 0 if redeemable in Points Mall
  salesCount: number = 0;
  reviewCount: number = 0;
  positiveRate: number = 98;     // e.g. 98 -> "98%好评"
  stock: number = 100;
  imageName: string = 'goods_featured_1'; // Key mapped to $r('app.media.<name>')
  galleryNames: string[] = [];
  isSelfOperated: boolean = true;
  isFlashSale: boolean = false;
  isNewArrival: boolean = false;
  isFeatured: boolean = false;
  tags: string[] = [];
  colors: string[] = [];
  editions: string[] = [];
  skus: SkuOption[] = [];
  specs: ProductSpecItem[] = [];
  description: string = '';
  shopName: string = '鸿蒙官方自营旗舰店';
}

export interface BannerItem {
  id: string;
  title: string;
  subtitle: string;
  imageName: string;
  bgColor: string;
  targetRoute: string;
  activityMode?: ActivityMode;
  goodsId?: string;
}

export interface QuickActionItem {
  id: string;
  title: string;
  iconName: string;
  bgColor: string;
  iconColor: string;
  targetRoute: string;
  activityMode?: ActivityMode;
}

export interface CategoryMeta {
  category: GoodsCategory;
  bannerTitle: string;
  bannerSubtitle: string;
  bannerColor: string;
  subCategories: string[];
  hotBrands: string[];
}

// ==================== Cart ====================

export interface CartItem {
  cartKey: string;       // `${goodsId}_${skuId}`
  goodsId: string;
  skuId: string;
  title: string;
  imageName: string;
  skuLabel: string;      // e.g. "星耀黑 / 12GB+256GB"
  price: number;
  originalPrice: number;
  quantity: number;
  stock: number;
  selected: boolean;
  shopName: string;
  isSelfOperated: boolean;
}

// ==================== Coupon ====================

export interface CouponItem {
  id: string;
  title: string;
  subtitle: string;
  discountAmount: number;
  minSpend: number;       // 0 means no threshold
  categoryLimit: string;  // '全部品类' or GoodsCategory value
  expireDate: string;
  pointsCost: number;     // 0 for free claim, >0 for points exchange
}

// ==================== Address ====================

export interface AddressItem {
  id: string;
  receiverName: string;
  phone: string;
  province: string;
  city: string;
  district: string;
  detailAddress: string;
  tag: string;            // '家' | '公司' | '学校' | '其他'
  isDefault: boolean;
}

// ==================== Order & Logistics ====================

export interface OrderGoodsSnapshot {
  goodsId: string;
  skuId: string;
  title: string;
  imageName: string;
  skuLabel: string;
  price: number;
  quantity: number;
}

export interface LogisticsNode {
  time: string;
  statusTitle: string;
  description: string;
  location: string;
}

export interface OrderItem {
  orderId: string;
  createTime: string;
  status: OrderStatus;
  items: OrderGoodsSnapshot[];
  subtotal: number;
  discountAmount: number;
  shippingFee: number;
  totalAmount: number;
  couponId: string;
  address: AddressItem;
  paymentMethod: PaymentMethod;
  note: string;
  trackingNo: string;
  carrier: string;
  logistics: LogisticsNode[];
  refundReason: string;
}

// ==================== User, Footprints & Chat ====================

export interface UserProfile {
  isLoggedIn: boolean;
  username: string;
  nickname: string;
  email: string;
  phone: string;
  signature: string;
  vipLevel: string;       // e.g. '黑金会员'
  points: number;
  balance: number;
  checkInStreak: number;
  lastCheckInDate: string; // 'YYYY-MM-DD'
}

export interface FootprintItem {
  goodsId: string;
  viewedAt: string;       // 'YYYY-MM-DD HH:mm'
}

export interface ChatMessage {
  id: string;
  isUser: boolean;
  text: string;
  time: string;
}

export interface CityGroup {
  letter: string;
  cities: string[];
}

// ==================== Typed Route Parameters ====================

export interface GoodsDetailRouteParams {
  goodsId: string;
}

export interface SearchRouteParams {
  initialKeyword?: string;
  initialCategory?: string;
}

export interface ActivityRouteParams {
  mode: ActivityMode;
  title?: string;
}

export interface CheckoutRouteParams {
  mode: string;           // 'cart' | 'buy_now'
  buyNowItem?: CartItem;
  selectedAddressId?: string;
}

export interface AddressRouteParams {
  selectMode: boolean;
  currentSelectedId?: string;
}

export interface OrderListRouteParams {
  initialTabIndex: number; // 0:全部 1:待付款 2:待发货 3:待收货 4:待评价 5:售后
}

export interface AccountRouteParams {
  initialMode?: string;   // 'login' | 'register' | 'profile'
}
```

---

## 6. Global Keys, Constants & Store Contracts

### 6.1 `AppStorage` Keys (`StorageKeys` in `common/CommonConstants.ets`)

| Constant | String Key | Stored Type | Default |
|---|---|---|---|
| `StorageKeys.THEME_ID` | `'mall_theme_id'` | `ThemeId` | `ThemeId.RED` |
| `StorageKeys.CURRENT_CITY` | `'mall_current_city'` | `string` | `'北京市'` |
| `StorageKeys.CART_ITEMS` | `'mall_cart_items'` | `CartItem[]` | `[]` |
| `StorageKeys.CART_TOTAL_COUNT` | `'mall_cart_total_count'` | `number` | `0` |
| `StorageKeys.ORDERS` | `'mall_orders'` | `OrderItem[]` | Seed orders (3 items) |
| `StorageKeys.ADDRESSES` | `'mall_addresses'` | `AddressItem[]` | Seed addresses (2 items) |
| `StorageKeys.SELECTED_CHECKOUT_ADDRESS_ID` | `'mall_checkout_addr_id'` | `string` | `''` |
| `StorageKeys.FAVORITE_IDS` | `'mall_favorite_ids'` | `string[]` | `[]` |
| `StorageKeys.FOOTPRINTS` | `'mall_footprints'` | `FootprintItem[]` | `[]` |
| `StorageKeys.CLAIMED_COUPON_IDS` | `'mall_claimed_coupon_ids'` | `string[]` | `['cp_new_20']` |
| `StorageKeys.USED_COUPON_IDS` | `'mall_used_coupon_ids'` | `string[]` | `[]` |
| `StorageKeys.SEARCH_HISTORY` | `'mall_search_history'` | `string[]` | `['鸿蒙旗舰手机', '蓝牙降噪耳机']` |
| `StorageKeys.REVIEWS` | `'mall_reviews'` | `ProductReview[]` | Seed reviews |
| `StorageKeys.USER_PROFILE` | `'mall_user_profile'` | `UserProfile` | Default logged-in demo user (or guest toggleable) |
| `StorageKeys.PRIVACY_MODE` | `'mall_privacy_mode'` | `boolean` | `false` |
| `StorageKeys.BIOMETRIC_PAY_ENABLED` | `'mall_biometric_pay'` | `boolean` | `true` |
| `StorageKeys.PAYMENT_PIN` | `'mall_payment_pin'` | `string` | `'123456'` |
| `StorageKeys.MAIN_TAB_INDEX` | `'mall_main_tab_index'` | `number` | `0` |

### 6.2 ArkData Preferences Store & Keys (`utils/PreferencesUtil.ets`)
- Preferences file name: `CommonConstants.PREFERENCES_NAME = 'harmony_mall_prefs'`
- Persisted JSON keys mirror `StorageKeys` above (`pref_theme_id`, `pref_current_city`, `pref_cart_items`, `pref_orders`, `pref_addresses`, `pref_favorite_ids`, `pref_footprints`, `pref_claimed_coupons`, `pref_used_coupons`, `pref_search_history`, `pref_reviews`, `pref_user_profile`, `pref_privacy_mode`, `pref_biometric_pay`, `pref_payment_pin`, `pref_accounts_map`).
- Exported singleton `PreferencesUtil` methods:
  - `init(context: common.Context): Promise<void>`
  - `putString(key: string, value: string): Promise<void>`
  - `getString(key: string, defaultVal: string): Promise<string>`
  - `putBoolean(key: string, value: boolean): Promise<void>`
  - `getBoolean(key: string, defaultVal: boolean): Promise<boolean>`
  - `deleteKey(key: string): Promise<void>`
  - `clearAll(): Promise<void>`

### 6.3 Route URL Constants (`RouteUrls` in `common/CommonConstants.ets`)
```ts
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
```

### 6.4 Media Resolver Helper (`common/CommonConstants.ets`)
To keep ArkTS `$r('app.media.xxx')` 100% static-safe (since HarmonyOS requires static string literals inside `$r(...)`), `CommonConstants.ets` exports:
```ts
export function resolveMedia(name: string): Resource
```
which maps every string key in Section 4 (`'goods_phone_1'`, `'banner_flash_sale'`, `'ic_home'`, etc.) via an explicit `switch (name)` returning `$r('app.media.xxx')` (with fallback `$r('app.media.goods_featured_1')`). This guarantees **100% static resource validation** and zero runtime broken images!

### 6.5 `ThemeManager` (`common/ThemeManager.ets`)
- Exported class `ThemeManager`:
  - `static readonly PALETTES: ThemePalette[]` (4 themes: `活力红`, `科技蓝`, `尊享黑金`, `森系绿`)
  - `static getPalette(themeId: ThemeId): ThemePalette`
  - `static getCurrentPalette(): ThemePalette`
  - `static setTheme(themeId: ThemeId): Promise<void>` (updates `AppStorage` `StorageKeys.THEME_ID` and persists via `PreferencesUtil`)

### 6.6 `MallStore` Facade (`viewmodel/MallStore.ets`)
Central state & business logic singleton used by ALL pages/components so business rules are never duplicated:
- **Lifecycle**:
  - `static initDefaults(): void` (synchronously seeds `AppStorage` with valid defaults before UI loads)
  - `static hydrateFromPreferences(context: common.Context): Promise<void>` (loads persisted Preferences & refreshes `AppStorage`)
  - `static resetDemoData(): Promise<void>`
- **Catalog Query Helpers**:
  - `static getAllGoods(): GoodsItem[]`
  - `static getGoodsById(goodsId: string): GoodsItem | undefined`
  - `static queryGoods(category: GoodsCategory | string, keyword: string, sortType: SortType, onlySelfOperated: boolean, minPrice: number, maxPrice: number): GoodsItem[]`
  - `static getGoodsByActivity(mode: ActivityMode): GoodsItem[]`
- **Cart Actions**:
  - `static getCartItems(): CartItem[]`
  - `static addToCart(goods: GoodsItem, sku: SkuOption, quantity: number): void`
  - `static updateCartQuantity(cartKey: string, delta: number): void`
  - `static toggleCartSelect(cartKey: string): void`
  - `static toggleCartSelectAll(selected: boolean): void`
  - `static removeCartItem(cartKey: string): void`
  - `static removeSelectedCartItems(): void`
  - `static getSelectedCartItems(): CartItem[]`
  - `static getSelectedSubtotal(): number`
- **Favorites & Footprints & Search History**:
  - `static isFavorite(goodsId: string): boolean`
  - `static toggleFavorite(goodsId: string): boolean`
  - `static addFootprint(goodsId: string): void`
  - `static clearFootprints(): void`
  - `static addSearchHistory(keyword: string): void`
  - `static removeSearchHistory(keyword: string): void`
  - `static clearSearchHistory(): void`
- **Coupons**:
  - `static getAllCoupons(): CouponItem[]`
  - `static claimCoupon(couponId: string): boolean`
  - `static redeemCouponWithPoints(couponId: string): boolean`
  - `static getUsableCoupons(orderSubtotal: number): CouponItem[]`
  - `static markCouponUsed(couponId: string): void`
- **Addresses**:
  - `static getAddresses(): AddressItem[]`
  - `static getDefaultAddress(): AddressItem | undefined`
  - `static saveAddress(address: AddressItem): void` (add or update by `id`, enforces single default)
  - `static deleteAddress(addressId: string): void`
  - `static setDefaultAddress(addressId: string): void`
- **Orders**:
  - `static getOrders(): OrderItem[]`
  - `static createOrder(items: OrderGoodsSnapshot[], address: AddressItem, paymentMethod: PaymentMethod, couponId: string, discountAmount: number, shippingFee: number, note: string, paidImmediately: boolean): OrderItem`
  - `static payOrder(orderId: string, paymentMethod: PaymentMethod): boolean`
  - `static cancelOrder(orderId: string): void`
  - `static simulateShipOrder(orderId: string): void` (advances `PENDING_SHIP` -> `PENDING_RECEIVE` with fresh logistics node)
  - `static confirmReceipt(orderId: string): void`
  - `static applyRefund(orderId: string, reason: string): void`
  - `static deleteOrder(orderId: string): void`
  - `static reorderToCart(order: OrderItem): void`
- **Reviews**:
  - `static getReviewsForGoods(goodsId: string): ProductReview[]`
  - `static addReview(goodsId: string, rating: number, skuLabel: string, content: string, tags: string[], orderId?: string): void`
- **User / Account / Points / Balance / City / Settings**:
  - `static getUserProfile(): UserProfile`
  - `static updateUserProfile(profile: UserProfile): void`
  - `static performDailyCheckIn(): boolean` (+20 points once per day, increments streak)
  - `static rechargeBalance(amount: number): void`
  - `static redeemPointsItem(goods: GoodsItem): boolean`
  - `static setCurrentCity(city: string): void`
  - `static setPrivacyMode(enabled: boolean): Promise<boolean>`
  - `static setBiometricPayEnabled(enabled: boolean): void`
  - `static setPaymentPin(pin: string): void`

### 6.7 Utility Contracts (`utils/`)
- **`utils/Logger.ets`**: `Logger.info(tag, msg)`, `Logger.warn(tag, msg)`, `Logger.error(tag, msg)` wrapping `hilog`.
- **`utils/AccountUtil.ets`**:
  - `init(context: common.Context): void`
  - `registerAccount(username: string, password: string, email: string, signature: string): Promise<boolean>` (calls `appAccount.createAppAccountManager()` + persists credentials in Preferences fallback)
  - `loginAccount(username: string, password: string): Promise<UserProfile | undefined>`
  - `updateAccountInfo(username: string, nickname: string, email: string, signature: string): Promise<boolean>`
  - `deleteAccount(username: string): Promise<boolean>`
- **`utils/UserAuthUtil.ets`**:
  - `isFaceAvailable(): boolean`
  - `isFingerprintAvailable(): boolean`
  - `isPinAuthAvailable(): boolean`
  - `isAnySystemAuthAvailable(): boolean`
  - `authenticate(title: string, onResult: (success: boolean, message: string) => void): void` (tries FACE/FINGERPRINT/PIN via `userAuth.getUserAuthInstance`, catches simulator unsupported errors cleanly and signals fallback)
- **`utils/WindowPrivacyUtil.ets`**:
  - `setMainWindow(win: window.Window): void`
  - `setPrivacyMode(enabled: boolean): Promise<boolean>` (calls `mainWin.setWindowPrivacyMode(enabled)` inside `try/catch`)

---

## 7. Cross-Component Prop & Callback Contracts

To guarantee zero integration mismatches between parallel builders, all cross-builder component interfaces are frozen below:

1. **`PutDownRefreshLayout`** (`view/PutDownRefreshLayout.ets` — owned by `home-mall`):
   - `@Prop refreshText: string = '正在刷新...'`
   - `@Prop isRefreshing: boolean = false`
2. **`GoodsListComponent`** (`view/GoodsListComponent.ets` — owned by `home-mall`):
   - `@Prop category: GoodsCategory = GoodsCategory.FEATURED`
   - `@Prop @Watch('onQueryChanged') sortType: SortType = SortType.DEFAULT`
   - `@Prop @Watch('onQueryChanged') onlySelfOperated: boolean = false`
   - `@Prop isTwoColumn: boolean = false`
   - `headerBuilder?: () => void` (or optional boolean `showFeaturedHeader: boolean` handled inside `TabBarsComponent`/`GoodsListComponent` — **KEEP SIMPLE**: `GoodsListComponent` accepts `@Prop showFeaturedHeader: boolean = false`, `@Prop categoryMeta?: CategoryMeta`, and callbacks `onQuickAction?: (item: QuickActionItem) => void`, `onBannerClick?: (banner: BannerItem) => void`, `onToggleSort?: (sort: SortType) => void`, `onToggleSelfOperated?: () => void`, `onToggleLayout?: () => void` so the entire `Scroll` smoothly scrolls the Hero Banner + Quick Grid + Flash Sale + Sort Bar + `List` + `"已经到底了"` together!)
3. **`TabBarsComponent`** (`view/TabBarsComponent.ets` — owned by `home-mall`):
   - No required props (reads `@StorageProp(StorageKeys.THEME_ID)`, `@StorageProp(StorageKeys.CURRENT_CITY)`, `@StorageProp(StorageKeys.CART_TOTAL_COUNT)` directly).
4. **`CategoryComponent`** (`view/CategoryComponent.ets` — owned by `home-mall`):
   - No required props (reads theme via `@StorageProp(StorageKeys.THEME_ID)`).
5. **`CartComponent`** (`view/CartComponent.ets` — owned by `commerce-order`, embedded in `ListIndex.ets` & `CartPage.ets`):
   - `@Prop showBackHeader: boolean = false`
   - `onGoShopping: () => void = () => {}`
6. **`MineComponent`** (`view/MineComponent.ets` — owned by `user-settings`, embedded in `ListIndex.ets`):
   - `onSwitchHomeTab: () => void = () => {}`
7. **`SkuSelectorSheet`** (`view/SkuSelectorSheet.ets` — owned by `discovery-detail`):
   - `@Prop goods: GoodsItem = new GoodsItem()`
   - `@Prop actionMode: string = 'both'` (`'both' | 'cart' | 'buy'`)
   - `onClose: () => void = () => {}`
   - `onAddCart: (sku: SkuOption, quantity: number) => void = () => {}`
   - `onBuyNow: (sku: SkuOption, quantity: number) => void = () => {}`
8. **`ServiceChatSheet`** (`view/ServiceChatSheet.ets` — owned by `discovery-detail`):
   - `@Prop goodsTitle: string = ''`
   - `@Prop shopName: string = '鸿蒙官方自营旗舰店'`
   - `onClose: () => void = () => {}`
9. **`PaymentAuthDialog`** (`view/PaymentAuthDialog.ets` — owned by `commerce-order`):
   - `@Prop amount: number = 0`
   - `@Prop paymentMethod: PaymentMethod = PaymentMethod.BALANCE`
   - `onCancel: () => void = () => {}`
   - `onSuccess: () => void = () => {}`

---

## 8. Non-Overlapping 5-Builder File Ownership Split

### Execution Waves
- **Wave 1**: `foundation` builds project scaffolding, resources/media, constants, models, utils, data, and `MallStore`.
- **Wave 2 (4 Parallel Builders)**: `home-mall`, `discovery-detail`, `commerce-order`, and `user-settings` run simultaneously with **ZERO overlapping files**.
- **Wave 3**: `verifier` inspects ArkTS strict-typing compliance, cross-file imports, resource manifest integrity, `main_pages.json`, and grading rubric completeness.

### Exact File Ownership Map

| Builder | Exclusive File Ownership |
|---|---|
| **1. `foundation`** (Wave 1) | `build-profile.json5`, `oh-package.json5`, `hvigorfile.ts`, `hvigor/hvigor-config.json5`, `AppScope/**`, `entry/build-profile.json5`, `entry/oh-package.json5`, `entry/hvigorfile.ts`, `entry/src/main/module.json5`, `entry/src/main/resources/**` (including `main_pages.json`, `string.json`, `color.json`, `float.json`, all 40+ product/banner PNGs & 25 SVG icons), `entry/src/main/ets/entryability/EntryAbility.ets`, `entry/src/main/ets/common/CommonConstants.ets`, `entry/src/main/ets/common/ThemeManager.ets`, `entry/src/main/ets/model/MallModels.ets`, `entry/src/main/ets/utils/Logger.ets`, `entry/src/main/ets/utils/PreferencesUtil.ets`, `entry/src/main/ets/utils/AccountUtil.ets`, `entry/src/main/ets/utils/UserAuthUtil.ets`, `entry/src/main/ets/utils/WindowPrivacyUtil.ets`, `entry/src/main/ets/viewmodel/InitialData.ets`, `entry/src/main/ets/viewmodel/ListDataSource.ets`, `entry/src/main/ets/viewmodel/MallStore.ets` |
| **2. `home-mall`** (Wave 2) | `entry/src/main/ets/pages/ListIndex.ets`, `entry/src/main/ets/view/TabBarsComponent.ets`, `entry/src/main/ets/view/GoodsListComponent.ets`, `entry/src/main/ets/view/PutDownRefreshLayout.ets`, `entry/src/main/ets/view/CategoryComponent.ets`, `entry/src/main/ets/pages/CitySearchPage.ets` |
| **3. `discovery-detail`** (Wave 2) | `entry/src/main/ets/pages/SearchPage.ets`, `entry/src/main/ets/pages/ActivityPage.ets`, `entry/src/main/ets/pages/GoodsDetailPage.ets`, `entry/src/main/ets/view/SkuSelectorSheet.ets`, `entry/src/main/ets/view/ServiceChatSheet.ets` |
| **4. `commerce-order`** (Wave 2) | `entry/src/main/ets/view/CartComponent.ets`, `entry/src/main/ets/pages/CartPage.ets`, `entry/src/main/ets/pages/CheckoutPage.ets`, `entry/src/main/ets/view/PaymentAuthDialog.ets`, `entry/src/main/ets/pages/AddressManagePage.ets`, `entry/src/main/ets/pages/OrderListPage.ets` |
| **5. `user-settings`** (Wave 2) | `entry/src/main/ets/view/MineComponent.ets`, `entry/src/main/ets/pages/AccountPage.ets`, `entry/src/main/ets/pages/FavoritesPage.ets`, `entry/src/main/ets/pages/FootprintsPage.ets`, `entry/src/main/ets/pages/CouponCenterPage.ets`, `entry/src/main/ets/pages/SettingsPage.ets` |

---

## 9. UI Polish & UX Quality Standards

1. **Dynamic Theming Everywhere**: Every page and primary CTA button reads `@StorageProp(StorageKeys.THEME_ID) themeId: ThemeId = ThemeId.RED` and computes `const theme: ThemePalette = ThemeManager.getPalette(this.themeId)`. Switching themes in `SettingsPage` instantly re-skins the entire app and persists across restarts.
2. **Zero Dead Buttons**: Every button, quick action, banner, category chip, review action, order button, and menu item triggers real state changes, dialogs, or route navigations with clear `promptAction.showToast` feedback.
3. **Simulator-First Resilience**:
   - Location permission request in `CitySearchPage` handles denial/emulator gracefully with selectable cities + simulated current city.
   - `UserAuthUtil` checks hardware availability and seamlessly presents the 6-digit PIN payment dialog (`123456`) when biometrics are unavailable on emulator.
   - `AppAccount` wraps calls in `try/catch` and mirrors account credentials in `PreferencesUtil` so registration/login works 100% on any emulator.
   - `WindowPrivacyUtil` catches unsupported emulator calls and displays clear status feedback.
4. **Safe Area & Viewport**: Use clean spacing (`padding({ left: 12, right: 12 })`, rounded cards `borderRadius(12)`, subtle card elevation/shadows, readable typography `12fp–20fp`, light gray page background `#F4F5F7` with white `#FFFFFF` surface cards).
