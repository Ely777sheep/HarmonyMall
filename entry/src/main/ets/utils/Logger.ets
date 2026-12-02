import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0xFF00;
const PREFIX: string = 'HarmonyMall';

export class Logger {
  static info(tag: string, message: string): void {
    hilog.info(DOMAIN, `${PREFIX}_${tag}`, '%{public}s', message);
  }

  static warn(tag: string, message: string): void {
    hilog.warn(DOMAIN, `${PREFIX}_${tag}`, '%{public}s', message);
  }

  static error(tag: string, message: string): void {
    hilog.error(DOMAIN, `${PREFIX}_${tag}`, '%{public}s', message);
  }
}
