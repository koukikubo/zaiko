import type { ComponentType } from "react";

export type Value = string | number | boolean | null | undefined;
export type MasterRecord = { id: number; active?: boolean; lock_version?: number } & Record<string, Value>;
export type Option = { id: number; name: string; active: boolean };
export type RefName = "items" | "suppliers" | "stock_locations" | "item_categories" | "UNIT" | "LOCATION_TYPE" | "ORDER_METHOD" | "siblings";
export type Refs = Partial<Record<RefName, Option[]>>;
export type ExtraProps = { record: MasterRecord; onSaved: () => void };

export type MasterField = {
  name: string;
  label: string;
  type: "text" | "password" | "integer" | "decimal" | "checkbox" | "select";
  ref?: RefName; // select の選択肢
  optional?: boolean;
  createOnly?: boolean; // 登録した後は変えられない
  hidden?: boolean; // 一覧には出さない
  labels?: Record<string, string>; // 一覧にだけ出し、値をこの言葉に直す
  hint?: string;
  initial?: Value;
  maxLength?: number;
};
export type Master = {
  path: string;
  title: string;
  noun: string;
  description: string;
  nameFields: string[]; // 行を呼ぶときの名前
  fields: MasterField[];
  Extra?: ComponentType<ExtraProps>; // 直す画面に足す、専用の操作
  detail?: { href: (id: number) => string; label: string };
};
