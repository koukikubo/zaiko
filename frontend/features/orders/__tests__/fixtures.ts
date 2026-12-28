// 発注の画面のテストで使う API の返事
const supplier = { id: 5, name: "丸八" };
export const issued = { id: 71, business_date: "2026-12-28", sequence: 1, delivery_date: "2026-12-29", status: "issued", supplier };
export const replies = {
  "GET /receipts/pending": { pending: [] },
  "GET /inventory_counts": { inventory_counts: [{ id: 9, stock_location_id: 1, status: "confirmed" }] },
  "GET /stock_locations?page=1": { stock_locations: [{ id: 1, name: "煮方", is_main_stock: false }, { id: 2, name: "本在庫", is_main_stock: true }] },
  "GET /purchase_order_proposal": {
    business_date: "2026-12-28", delivery_date: "2026-12-29", items_without_supplier: [{ id: 33, name: "柚子" }],
    lines: [{
      supplier_item_id: 51, supplier, item: { id: 31, name: "醤油" }, purchase_unit: "本", units_per_purchase: "1.8", unit_price: "1280.0", quantity: "2.0",
      allocations: [{ stock_location_item_id: 11, stock_location: { id: 1, name: "煮方" }, planned_quantity: "1.0", from_unchecked: false }, { stock_location_item_id: 12, stock_location: { id: 2, name: "本在庫" }, planned_quantity: "2.6", from_unchecked: true }],
    }],
  },
  "GET /stock_location_items?page=1": { stock_location_items: [
    { id: 11, item_id: 31, stock_location_id: 1, allocation_order: 1 }, { id: 12, item_id: 31, stock_location_id: 2, allocation_order: 2 },
    { id: 13, item_id: 32, stock_location_id: 2, allocation_order: 1 },
  ] },
  "GET /items?page=1": { items: [{ id: 31, name: "醤油", name_kana: "しょうゆ" }, { id: 32, name: "生姜", name_kana: "しょうが" }] },
  "GET /suppliers?page=1": { suppliers: [supplier] },
  "GET /supplier_items?page=1": { supplier_items: [
    { id: 51, supplier_id: 5, item_id: 31, purchase_unit_code_id: 90, units_per_purchase: "1.8", unit_price: "1280.0" },
    { id: 52, supplier_id: 5, item_id: 32, purchase_unit_code_id: 90, units_per_purchase: "1.0", unit_price: "0.0" },
  ] },
  "GET /code_types?page=1": { code_types: [{ id: 8, code: "UNIT" }] },
  "GET /code_types/8/code_values?page=1": { code_values: [{ id: 90, name: "本" }] },
  "GET /purchase_orders?page=1": { purchase_orders: [] },
};
