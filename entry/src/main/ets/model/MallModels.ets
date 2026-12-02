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
  DEFAULT = 'default',
  SALES_DESC = 'sales_desc',
  PRICE_ASC = 'price_asc',
  PRICE_DESC = 'price_desc',
  RATING_DESC = 'rating_desc'
}

export enum OrderStatus {
  PENDING_PAY = 'pending_pay',
  PENDING_SHIP = 'pending_ship',
  PENDING_RECEIVE = 'pending_receive',
  PENDING_REVIEW = 'pending_review',
  COMPLETED = 'completed',
  AFTER_SALE = 'after_sale',
  CANCELLED = 'cancelled'
}

export enum PaymentMethod {
  BALANCE = 'balance',
  HUAWEI_PAY = 'huawei_pay',
  BANK_CARD = 'bank_card',
  MOCK_PAY = 'mock_pay'
}

export enum ThemeId {
  RED = 'red',
  BLUE = 'blue',
  GOLD = 'gold',
  GREEN = 'green'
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
  rating: number;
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
  pointsCost: number = 0;
  salesCount: number = 0;
  reviewCount: number = 0;
  positiveRate: number = 98;
  stock: number = 100;
  imageName: string = 'goods_featured_1';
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
  cartKey: string;
  goodsId: string;
  skuId: string;
  title: string;
  imageName: string;
  skuLabel: string;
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
  minSpend: number;
  categoryLimit: string;
  expireDate: string;
  pointsCost: number;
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
  tag: string;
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
  vipLevel: string;
  points: number;
  balance: number;
  checkInStreak: number;
  lastCheckInDate: string;
}

export interface StoredAccountRecord {
  username: string;
  password: string;
  nickname: string;
  email: string;
  phone: string;
  signature: string;
  vipLevel: string;
  points: number;
  balance: number;
  // 账号级签到状态：不随会话丢失，否则退出再登录会重置连签天数
  checkInStreak: number;
  lastCheckInDate: string;
}

export interface FootprintItem {
  goodsId: string;
  viewedAt: string;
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
  mode: string;
  buyNowItem?: CartItem;
  selectedAddressId?: string;
}

export interface AddressRouteParams {
  selectMode: boolean;
  currentSelectedId?: string;
}

export interface OrderListRouteParams {
  initialTabIndex: number;
}

export interface AccountRouteParams {
  initialMode?: string;
}
