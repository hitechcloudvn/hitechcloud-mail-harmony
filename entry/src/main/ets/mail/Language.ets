import { i18n } from '@kit.LocalizationKit';

/** The app's language, as a tag such as 'vi'. */
export function language(): string {
  try {
    return i18n.System.getAppPreferredLanguage();
  } catch (_) {
    return 'en';
  }
}

export function isEnglish(): boolean {
  return language().startsWith('en');
}
