# 鸿蒙优品商城（HarmonyMall）

> **《移动应用开发》课程大作业 · 第二章 商城（HarmonyOS Next / API 12 / ArkTS）**  
> 一款基于 **Stage 模型 + 声明式 ArkUI + 严格静态类型 ArkTS** 构建的全链路移动电商应用。100% 满足课程大作业基础考核与标准目录规范，深度融合第三章信息流交互与《程序设计手册》四大 HarmonyOS 原生 Kit 能力，零第三方运行时依赖，支持 DevEco Studio 5.0.0+ 离线开箱编译。

---

## 项目核心指标

| 维度 | 统计数据 | 说明 |
|---|---|---|
| **目标平台** | HarmonyOS `5.0.0(12)` | API 12 Release，DevEco Studio 5.0.0+，Stage 模型 |
| **应用包名** | `com.homework.harmonymall` | 版本 `1.0.0`（`versionCode: 1000000`） |
| **ArkTS 源码** | **35** 个 `.ets` 文件 / **22,931** 行 | 严格静态类型检查（零 `any` / 零 `unknown` / 零解构展开） |
| **页面与组件** | **14** 个注册页面 + **9** 个复用组件 | 含全部 **8** 个课程标准参考文件 |
| **预置数据集** | **111** 款商品 / **734** 个 SKU / **8** 大品类 / **109** 座城市 | 手机 14、服饰 14、穿搭 14、家居 14、数码 14、美妆 14、生鲜 15、精选专属 12；含 4 张轮播图、8 项金刚区、8 张优惠券、3 笔种子订单、12 条评价 |
| **本地资源** | **65** 个媒体资产（40 PNG + 25 SVG） | 全本地静态 `$r('app.media.xxx')` 映射，零网络破图风险 |

---

## 功能亮点矩阵

### 1. 课程基础必做（100% 对应《移动应用开发》课程大作业第 2 章）
- **标准工程结构**：完整保留 `CommonConstants.ets`、`EntryAbility.ets`、`ListIndex.ets`、`GoodsListComponent.ets`、`PutDownRefreshLayout.ets`、`TabBarsComponent.ets`、`InitialData.ets`、`ListDataSource.ets` 全部 8 个标准文件。
- **多品类 `Navigation + Tabs`**：`精选` 页签独立编写（集成轮播图、8 宫格金刚区与限时秒杀条），`手机 / 服饰 / 穿搭 / 家居 / 数码 / 美妆 / 生鲜` 7 大拓展品类通过 `ForEach` 遍历生成。
- **高性能长列表交互**：`Scroll` 嵌套 `List` + `LazyForEach`（`BasicDataSource<T>` / `ListDataSource`）分页懒加载；基于 `TouchEvent` 的三态自定义下拉刷新（`PutDownRefreshLayout`）；触底分批加载与 `已经到底了` + `EdgeEffect.Spring` 弹性回弹。

### 2. 全链路购物闭环与体验增强
- **底部四栏主框架**：`商城首页` / `全部分类` / `购物车（动态红点角标）` / `个人中心`，带图标弹性缩放微动效。
- **信息流增强（融合 Ch.3）**：支持定位权限申请与 `AlphabetIndexer` 22 字母索引的城市选择页（`CitySearchPage`）、单/双列 `.lanes(1|2)` 瀑布流切换、多维排序筛选、悬浮一键回顶。
- **双栏全部分类与智能语义搜索**：`CategoryComponent` 左侧 8 大主品类与右侧联动，完整展示品类 Banner、细分品类、热门品牌及该品类**全量商品列表**（支持 TOP1-3/秒杀角标、快捷加购与直达筛选）；`MallStore.queryGoods` 内置多字段检索、语义意图识别（限时秒杀/高好评榜/新品/自营/拼团/积分）、空格分词与双字模糊兜底匹配，配合 `SearchPage`（历史持久化、5 档价格区间、品类、5 种排序）与 6 大专场活动（限时秒杀倒计时、新品首发、爆款销量榜、拼团特惠、积分商城兑换、每日好物）+ 每日签到领积分。
- **商品详情与互动导购**：多图画廊、SKU（颜色×版本）动态价格库存弹窗、4 维评价筛选与发表、收藏/足迹联动、智能客服 FAQ 问答弹窗。
- **购物车、结算与订单全周期**：满 ¥99 包邮进度条、左滑删除、最优优惠券自动匹配、收货地址增删改查、6 状态订单中心（支付/取消/模拟发货/顺丰物流时间轴/确认收货/评价/售后退款/再次购买）。

### 3. 实验手册四大 HarmonyOS 原生 Kit 融合（均含模拟器容错降级）
- **ArkData Preferences (`@kit.ArkData`)**：16 项业务状态持久化 + 4 套实时全局换肤（`活力红` / `科技蓝` / `尊享黑金` / `森系绿`）。
- **Basic Services Kit — AppAccount (`@kit.BasicServicesKit`)**：原生账号注册、登录、资料编辑、多账号切换与注销，辅以 Preferences 镜像兜底。
- **User Authentication Kit (`@kit.UserAuthenticationKit`)**：支付环节优先探测人脸/指纹/系统 PIN 认证，模拟器自动无缝切换 6 位自绘安全数字键盘校验。
- **Window 隐私模式 (`ohos.permission.PRIVACY_WINDOW`)**：在系统设置页一键控制 `setWindowPrivacyMode`，真机防截屏、模拟器友好提示。

---

## 工程目录概览

```text
HarmonyMall/
├── AppScope/                          # 应用级包名、版本与图标配置
├── docs/                              # 课程大作业正式提交文档
│   ├── 01_需求分析与系统设计文档.md    # 背景目的、需求映射、架构图、5+ Mermaid 流程图、数据模型
│   └── 02_代码结构与实现说明文档.md    # 目录树、核心源码原理解析、四大 Kit 实践与 12 项测试用例
├── entry/src/main/
│   ├── module.json5                   # EntryAbility 与 3 项系统权限声明
│   ├── resources/                     # 14 页路由 main_pages.json、多语言文案与 65 项本地媒体
│   └── ets/
│       ├── common/                    # CommonConstants.ets [必做], ThemeManager.ets
│       ├── entryability/              # EntryAbility.ets [必做]
│       ├── model/                     # MallModels.ets (统一领域模型与强类型路由参数)
│       ├── pages/                     # ListIndex.ets [必做] + 13 个业务功能页
│       ├── utils/                     # Logger / PreferencesUtil / AccountUtil / UserAuthUtil / WindowPrivacyUtil
│       ├── view/                      # TabBarsComponent / GoodsListComponent / PutDownRefreshLayout [必做] + 6 个业务组件
│       └── viewmodel/                 # InitialData / ListDataSource [必做] + MallStore 中央状态门面
├── build-profile.json5                # HarmonyOS 5.0.0(12) 构建配置
├── DESIGN_CONTRACT.md                 # 工程架构与组件契约说明
└── README.md                          # 本文件
```

---

## DevEco Studio 5.0.0+ 快速运行指南

1. **打开工程**：启动 **DevEco Studio 5.0.0+**，点击 `File -> Open`，选择纯 ASCII 路径 `D:\homework\HarmonyMall`。
2. **自动同步**：等待底部 Hvigor `Sync` 完成（零第三方 ohpm 依赖，离线即可通过同步）。
3. **选择设备**：打开 HarmonyOS Next Phone 模拟器（`Tools -> Device Manager`）或连接 HarmonyOS Next 真机（真机请在 `File -> Project Structure -> Signing Configs` 勾选自动签名）。
4. **编译运行**：点击顶部工具栏绿色 **Run** 按钮（或按 `Shift + F10`），安装并启动 **鸿蒙优品商城**。

---

## 演示与测试凭据

| 项目 | 演示凭据 | 用途说明 |
|---|---|---|
| **测试账号** | `harmony_vip` / `123456` | 预置黑金会员（初始余额 ¥8,888.00 / 积分 1,680），支持退出重登、切换账号与新用户注册 |
| **支付密码** | `123456` | 结算页与待付款订单安全认证默认 6 位 PIN（可在“个人中心 → 系统设置”中修改） |
| **数据重置** | 设置页一键恢复 | 进入“个人中心 → 系统设置 → 恢复初始演示数据”可随时还原初始测试状态 |

---

## 正式提交文档索引

- 📘 **[01_需求分析与系统设计文档.md](./docs/01_需求分析与系统设计文档.md)**：项目背景与目的、课程评分需求映射、系统五层架构图、14 页路由契约、5 大核心业务 Mermaid 流程图、ER 模型与 ArkTS 严格静态类型规范。
- 📗 **[02_代码结构与实现说明文档.md](./docs/02_代码结构与实现说明文档.md)**：完整工程目录树（标注 8 个课程必做文件）、页面绘制与多品类实现、长列表手势刷新与懒加载原理、全链路购物闭环代码解析、四大 HarmonyOS Kit 实践与 12 项功能验收测试用例表。
- 📕 **[03_问题清单与修复记录.md](./docs/03_问题清单与修复记录.md)**：46 项已修复缺陷的定位与修法、未修复问题的分类与原因、验证边界说明与后续优先级建议。
