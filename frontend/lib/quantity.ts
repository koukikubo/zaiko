// 数量は API から文字列（"2.5"）で届く。小数のずれを出さないよう、1000倍した整数で計算する
type Quantity = string | number;
const SCALE = 1000;
const toInt = (value: Quantity) => Math.round(Number(value) * SCALE);
const toText = (value: number) => String(value / SCALE);

export const sum = (values: Quantity[]) => toText(values.reduce<number>((total, it) => total + toInt(it), 0));
export const minus = (a: Quantity, b: Quantity) => toText(toInt(a) - toInt(b));
export const multiply = (a: Quantity, b: Quantity) => toText(Math.round(toInt(a) * Number(b)));
export const formatQuantity = (value: Quantity | null | undefined) => (value === null || value === undefined ? "—" : toText(toInt(value)));
export const formatYen = (value: Quantity) => `¥${Number(value).toLocaleString("ja-JP")}`;
