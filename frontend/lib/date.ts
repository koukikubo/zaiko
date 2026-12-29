const DATE_TIME = new Intl.DateTimeFormat("ja-JP", { timeZone: "Asia/Tokyo", month: "numeric", day: "numeric", hour: "2-digit", minute: "2-digit" });
export const formatDateTime = (value: string) => DATE_TIME.format(new Date(value));

// 「2026-12-29」の形で日付を扱う
const DAY = new Intl.DateTimeFormat("sv-SE", { timeZone: "Asia/Tokyo" });
export const todayText = () => DAY.format(new Date());
export const addDays = (date: string, days: number) => new Date(Date.parse(date) + days * 86_400_000).toISOString().slice(0, 10);
export const daysBetween = (from: string, to: string) => (Date.parse(to) - Date.parse(from)) / 86_400_000;
