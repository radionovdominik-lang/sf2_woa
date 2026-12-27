import langEn from '../data/langEn.json';
import type { LangCode } from './types';

const EN_DICT = langEn as Record<string, string>;

export function tr(ru: string, lang: LangCode): string {
  if (lang === 'en') {
    return EN_DICT[ru] ?? ru;
  }
  return ru;
}

export function pickText(en: string, ru: string, lang: LangCode): string {
  return lang === 'en' ? en : ru;
}
