import { ThemeId, ThemePalette } from '../model/MallModels';
import { PrefKeys, StorageKeys } from './CommonConstants';
import { PreferencesUtil } from '../utils/PreferencesUtil';

export class ThemeManager {
  static readonly PALETTES: ThemePalette[] = [
    {
      id: ThemeId.RED,
      name: '活力红',
      description: '经典电商热销红，充满购物氛围',
      primaryColor: '#E53935',
      primaryDarkColor: '#B71C1C',
      primaryLightColor: '#FFEBEE',
      accentColor: '#FF6F00',
      headerBgColor: '#E53935',
      headerTextColor: '#FFFFFF',
      priceColor: '#E53935',
      badgeBgColor: '#FF3B30'
    },
    {
      id: ThemeId.BLUE,
      name: '科技蓝',
      description: '鸿蒙极客智选蓝，清爽科技质感',
      primaryColor: '#0A59F7',
      primaryDarkColor: '#0039A6',
      primaryLightColor: '#E8F1FF',
      accentColor: '#00A3FF',
      headerBgColor: '#0A59F7',
      headerTextColor: '#FFFFFF',
      priceColor: '#E53935',
      badgeBgColor: '#FF5252'
    },
    {
      id: ThemeId.GOLD,
      name: '尊享黑金',
      description: '高端会员黑金美学，沉稳典雅',
      primaryColor: '#23262F',
      primaryDarkColor: '#111318',
      primaryLightColor: '#F6EFE2',
      accentColor: '#C99A49',
      headerBgColor: '#1E2028',
      headerTextColor: '#F3D496',
      priceColor: '#C87D16',
      badgeBgColor: '#D4A03E'
    },
    {
      id: ThemeId.GREEN,
      name: '森系绿',
      description: '清新自然生活绿，舒适护眼体验',
      primaryColor: '#0F8B5F',
      primaryDarkColor: '#096343',
      primaryLightColor: '#E6F6EF',
      accentColor: '#36B37E',
      headerBgColor: '#0F8B5F',
      headerTextColor: '#FFFFFF',
      priceColor: '#E53935',
      badgeBgColor: '#FF6B4A'
    }
  ];

  static getPalette(themeId: ThemeId): ThemePalette {
    for (let i: number = 0; i < ThemeManager.PALETTES.length; i++) {
      const palette: ThemePalette = ThemeManager.PALETTES[i];
      if (palette.id === themeId) {
        return palette;
      }
    }
    return ThemeManager.PALETTES[0];
  }

  static getCurrentPalette(): ThemePalette {
    const saved: ThemeId | undefined = AppStorage.get<ThemeId>(StorageKeys.THEME_ID);
    if (saved !== undefined) {
      return ThemeManager.getPalette(saved);
    }
    return ThemeManager.PALETTES[0];
  }

  static parseThemeId(raw: string): ThemeId {
    switch (raw) {
      case ThemeId.BLUE:
        return ThemeId.BLUE;
      case ThemeId.GOLD:
        return ThemeId.GOLD;
      case ThemeId.GREEN:
        return ThemeId.GREEN;
      default:
        return ThemeId.RED;
    }
  }

  static async setTheme(themeId: ThemeId): Promise<void> {
    AppStorage.setOrCreate<ThemeId>(StorageKeys.THEME_ID, themeId);
    await PreferencesUtil.putString(PrefKeys.THEME_ID, themeId);
  }
}
