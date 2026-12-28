import { MakePrimary } from "./make-primary";
import type { Master, MasterField } from "./types";

const name = (label: string, maxLength: number): MasterField => ({ name: "name", label, type: "text", maxLength });
const kana: MasterField = { name: "name_kana", label: "よみがな", type: "text", maxLength: 200, hidden: true, hint: "ひらがなで入れます。並び順と検索に使います" };
const sortOrder: MasterField = { name: "sort_order", label: "並び順", type: "integer", initial: 0, hint: "小さい順に並びます" };
const active: MasterField = { name: "active", label: "有効", type: "checkbox", initial: true, hidden: true, hint: "使わなくなったら外します（記録は残ります）" };
const item: MasterField = { name: "item_id", label: "商品", type: "select", ref: "items", createOnly: true };

// マスタごとの項目（S-13a〜e）。画面は MasterScreen が、この表から組み立てる
export const masters = {
  items: {
    path: "items", title: "商品マスタ", noun: "商品", nameFields: ["name"],
    description: "お店で扱う商品です。置き場所ごとの定数と仕入先は「置き場所・仕入先」で決めます。",
    detail: { href: (id: number) => `/masters/items/${id}`, label: "置き場所・仕入先" },
    fields: [
      name("商品名", 100), kana,
      { name: "item_category_id", label: "カテゴリ", type: "select", ref: "item_categories" },
      { name: "base_unit_code_id", label: "在庫単位", type: "select", ref: "UNIT", hint: "在庫を数える単位。一度使うと変えられません" },
      { name: "key_item", label: "重点品目", type: "checkbox", initial: false }, active,
    ],
  },
  "item-categories": {
    path: "item_categories", title: "商品カテゴリ", noun: "カテゴリ", nameFields: ["name"], description: "商品の分け方です。大分類・中分類・小分類の3段まで作れます。",
    fields: [name("カテゴリ名", 50), { name: "parent_id", label: "上の分類", type: "select", ref: "item_categories", optional: true, hint: "選ばなければ大分類になります" }, sortOrder, active],
  },
  suppliers: {
    path: "suppliers", title: "仕入先マスタ", noun: "仕入先", nameFields: ["name"], description: "仕入先の名前・連絡先・発注書の宛名です。",
    fields: [
      name("仕入先名", 100), kana,
      { name: "addressee", label: "発注書の宛名", type: "text", maxLength: 100, hidden: true, hint: "例: 魚辰 御中" },
      { name: "order_method_code_id", label: "発注方法", type: "select", ref: "ORDER_METHOD", optional: true },
      { name: "fax_number", label: "FAX番号", type: "text", maxLength: 20, optional: true },
      { name: "phone_number", label: "電話番号", type: "text", maxLength: 20, optional: true }, active,
    ],
  },
  "supplier-items": {
    path: "supplier_items", title: "商品仕入時マスタ", noun: "組み合わせ", nameFields: ["item_id", "supplier_id"], Extra: MakePrimary,
    description: "どの商品を、どの仕入先から、どの単位と単価で仕入れるかです。夜の発注では、通常の仕入先に発注します。",
    fields: [
      item, { name: "supplier_id", label: "仕入先", type: "select", ref: "suppliers", createOnly: true },
      { name: "purchase_unit_code_id", label: "仕入単位", type: "select", ref: "UNIT", hint: "例: ケース" },
      { name: "units_per_purchase", label: "入数", type: "decimal", hint: "1仕入単位が、在庫単位でいくつか（例: 1ケース ＝ 12本 なら 12）" },
      { name: "unit_price", label: "単価（税抜）", type: "decimal", initial: "0", hint: "1仕入単位あたりの円。0 は未設定" }, active,
    ],
  },
  "stock-locations": {
    path: "stock_locations", title: "保管場所マスタ", noun: "保管場所", nameFields: ["name"], description: "在庫を置く場所です。夜の在庫チェックは、並び順の小さい場所から進みます。",
    fields: [
      name("保管場所名", 50), { name: "location_type_code_id", label: "種類", type: "select", ref: "LOCATION_TYPE" },
      { name: "is_main_stock", label: "本在庫", type: "checkbox", initial: false, hint: "届いた物の余りを入れる、大元の場所" }, sortOrder, active,
    ],
  },
  "stock-location-items": {
    path: "stock_location_items", title: "置き場所と定数", noun: "置き場所", nameFields: ["item_id", "stock_location_id"], description: "どの商品を、どこに、いくつ置いておくかです。",
    fields: [
      item, { name: "stock_location_id", label: "保管場所", type: "select", ref: "stock_locations", createOnly: true },
      { name: "par_quantity", label: "定数", type: "decimal", hint: "いつも置いておく数（在庫単位）" },
      { name: "allocation_order", label: "入れる順", type: "integer", initial: 1, hint: "届いた数が足りないときは、小さい順に入れます" }, active,
    ],
  },
} satisfies Record<string, Master>;

export type MasterName = keyof typeof masters;
export const isMasterName = (value: string): value is MasterName => Object.hasOwn(masters, value);

// 基本コード（S-13e）。選択肢の URL は、基本コードごとに変わる
export const codeTypes: Master = {
  path: "code_types", title: "基本コードマスタ", noun: "基本コード", nameFields: ["name"], description: "システムで使う選択肢の種類です。「選択肢」から中身を登録します。",
  detail: { href: (id) => `/masters/codes/${id}`, label: "選択肢" },
  fields: [
    name("基本コード名称", 50), { name: "code", label: "基本コード", type: "text", maxLength: 30, createOnly: true, hint: "英大文字・数字・_（例: TAX）" },
    { name: "description", label: "説明", type: "text", maxLength: 200, optional: true }, active,
  ],
};
export const codeValues = (typeId: number, typeName: string): Master => ({
  path: `code_types/${typeId}/code_values`, title: typeName, noun: "選択肢", nameFields: ["name"], description: "選択肢コードは自動で振ります。",
  fields: [
    name("選択肢名", 50), { name: "note", label: "補足", type: "text", maxLength: 100, optional: true },
    { name: "parent_id", label: "上の選択肢", type: "select", ref: "siblings", optional: true, hidden: true, hint: "さらに分けたいときだけ選びます" },
    { name: "decimal_places", label: "小数の桁", type: "integer", optional: true, hint: "単位のとき、数を小数何桁まで入れるか（0〜3）。空なら店舗の設定に従います" }, sortOrder, active,
  ],
});
