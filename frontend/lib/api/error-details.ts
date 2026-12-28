const FIELDS: Record<string, string> = {
  name: "名前", name_kana: "よみがな", code: "コード", pin: "PIN", password: "パスワード", role: "役割", parent: "上の分類",
  item: "商品", item_id: "商品", supplier: "仕入先", item_category: "カテゴリ", base_unit: "在庫単位", purchase_unit: "仕入単位",
  units_per_purchase: "入数", unit_price: "単価", par_quantity: "定数", allocation_order: "入れる順", sort_order: "並び順",
  quantity: "数", counted_quantity: "残り", received_quantity: "届いた数", diff_code: "違った理由", allocations: "振り分け",
  closed_wdays: "定休日", business_day_start: "営業日の区切り", decimal_places: "小数の桁", fax_number: "FAX番号", phone_number: "電話番号",
};
const REASONS: Record<string, string> = {
  blank: "入れてください", required: "選んでください", taken: "すでに使われています", too_long: "長すぎます", too_short: "短すぎます",
  invalid: "形が正しくありません", not_a_number: "数字を入れてください", not_an_integer: "整数を入れてください",
  too_many_decimals: "小数の桁が多すぎます", greater_than: "0 より大きい数にしてください", greater_than_or_equal_to: "0 以上にしてください",
  less_than: "大きすぎます", in_use: "使った後は変えられません", in_use_as_primary: "通常の仕入先として使われています",
  too_deep: "3段より深くは分けられません", all_closed: "すべての曜日は選べません", total_mismatch: "合計が届く数と合いません",
  out_of_plan: "0 から予定の合計までにしてください", system_reserved: "システムで使うため変えられません",
};

// エラーの details を、画面に出す文にする
export function describeDetails(details: unknown): string[] {
  if (!Array.isArray(details)) return [];
  const lines = details.map((it: { field?: string; code?: string; supplier_name?: string }) => {
    if (it.supplier_name) return `${it.supplier_name} の納品`;
    const reason = REASONS[it.code ?? ""] ?? "正しくありません";
    return it.field && it.field !== "base" ? `${FIELDS[it.field] ?? it.field}: ${reason}` : reason;
  });
  return [...new Set(lines)];
}
