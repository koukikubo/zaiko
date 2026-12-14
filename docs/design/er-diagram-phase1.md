# ZAIKO ER図（第1段：正のデータのみ）

- バージョン：0.1
- 位置づけ：最初に実装する範囲のER図。完成形は [ER図（全体）](./er-diagram.md) を参照
- 方針：「正のデータ」（起きた事実。失ったら取り戻せない）だけを持つ。「派生データ」（正のデータから計算し直せるもの）は第1段では表にしない
- 対応する決定記録：0004（ログイン・権限）、0005（マスタで設定）、0006（夜に発注・朝は届いた）、0007（生もの）

## 1. 第1段の17テーブル

| 区分 | テーブル | 役割 |
|---|---|---|
| 店舗・人 | `stores` | 店舗 |
| | `staffs` | スタッフ。役割は列1つ（店長・スタッフ） |
| 基本コード | `code_types` | 基本コード（単位区分、保管場所の種類、ロス理由 など） |
| | `code_values` | 選択肢（枚、冷蔵庫、傷み など） |
| 場所・商品 | `stock_locations` | 保管場所（冷蔵庫・冷凍庫・棚・倉庫・生け簀） |
| | `item_categories` | 商品カテゴリ（大→中→小） |
| | `items` | 商品 |
| | `stock_location_items` | 商品の置き場所と定数 |
| 仕入先 | `suppliers` | 仕入先 |
| | `supplier_items` | 商品ごとの仕入条件（仕入単位・入数・単価） |
| 日々の流れ | `inventory_counts` | 夜の在庫チェック（保管場所ごと） |
| | `inventory_count_lines` | その明細（残り） |
| | `purchase_orders` | 発注書（仕入先ごと） |
| | `purchase_order_lines` | 発注明細 |
| | `receipts` | 検品（「届いた」） |
| | `receipt_lines` | 検品の明細 |
| 在庫 | `inventory_ledger_entries` | 受払台帳。在庫の増減はすべてここに記録する |

## 2. 全体のつながり

```mermaid
erDiagram
    stores ||--o{ staffs : "所属"
    stores ||--o{ code_types : "定義"
    code_types ||--o{ code_values : "選択肢"
    stores ||--o{ stock_locations : "持つ"
    stores ||--o{ item_categories : "定義"
    item_categories ||--o{ items : "分類"
    items ||--o{ stock_location_items : "置き場所と定数"
    stock_locations ||--o{ stock_location_items : "置く商品"
    stores ||--o{ suppliers : "取引"
    suppliers ||--o{ supplier_items : "仕入条件"
    items ||--o{ supplier_items : "仕入先"
    stock_locations ||--o{ inventory_counts : "数えた場所"
    inventory_counts ||--o{ inventory_count_lines : "明細"
    suppliers ||--o{ purchase_orders : "発注先"
    purchase_orders ||--o{ purchase_order_lines : "明細"
    supplier_items ||--o{ purchase_order_lines : "発注した商品"
    purchase_orders ||--o| receipts : "検品"
    receipts ||--o{ receipt_lines : "明細"
    receipt_lines ||--o{ inventory_ledger_entries : "仕入・振り分け"
    inventory_count_lines ||--o{ inventory_ledger_entries : "使用・差異"
    items ||--o{ inventory_ledger_entries : "商品"
    stock_locations ||--o{ inventory_ledger_entries : "場所"
```

## 3. 店舗・人・基本コード・マスタ

```mermaid
erDiagram
    stores ||--o{ staffs : "所属"
    stores ||--o{ code_types : "定義"
    code_types ||--o{ code_values : "選択肢"
    code_values |o--o{ code_values : "孫（必要なときだけ）"
    stores ||--o{ stock_locations : "持つ"
    code_values ||--o{ stock_locations : "保管場所の種類"
    stores ||--o{ item_categories : "定義"
    item_categories |o--o{ item_categories : "親"
    item_categories ||--o{ items : "分類"
    code_values ||--o{ items : "在庫単位"
    items ||--o{ stock_location_items : "置き場所と定数"
    stock_locations ||--o{ stock_location_items : "置く商品"
    stores ||--o{ suppliers : "取引"
    code_values ||--o{ suppliers : "発注方法"
    suppliers ||--o{ supplier_items : "取扱"
    items ||--o{ supplier_items : "仕入先"
    code_values ||--o{ supplier_items : "仕入単位"

    stores {
        bigint id PK
        string name
        string time_zone "Asia/Tokyo"
    }
    staffs {
        bigint id PK
        bigint store_id FK
        string name
        string name_kana
        string role "manager か staff"
        string password_digest
        boolean active
        int lock_version
    }
    code_types {
        bigint id PK
        bigint store_id FK
        string code UK "store_id と組で一意（UNIT など）"
        string name "単位区分 など"
        boolean system_reserved
    }
    code_values {
        bigint id PK
        bigint code_type_id FK
        bigint parent_id FK "孫のときだけ"
        string code UK "code_type_id と組で一意（MAI など）"
        string name "枚 など"
        int sort_order
        boolean system_reserved
        boolean active
    }
    stock_locations {
        bigint id PK
        bigint store_id FK
        bigint location_type_code_id FK "冷蔵・冷凍・棚・倉庫・生け簀"
        string name UK "store_id と組で一意"
        boolean is_main_stock "本在庫か"
        int sort_order
        boolean active
    }
    item_categories {
        bigint id PK
        bigint store_id FK
        bigint parent_id FK "大分類なら空"
        int depth "1〜3"
        string name
        int sort_order
        boolean active
    }
    items {
        bigint id PK
        bigint store_id FK
        bigint item_category_id FK
        bigint base_unit_code_id FK "在庫単位（尾・枚・g など）"
        string code UK "store_id と組で一意"
        string name
        string name_kana "検索用"
        boolean key_item "重点品目"
        boolean active
        int lock_version
    }
    stock_location_items {
        bigint id PK
        bigint store_id FK
        bigint item_id FK
        bigint stock_location_id FK "item_id と組で一意"
        decimal par_quantity "定数（在庫単位）"
        int allocation_order "欠品時に入れる順"
        boolean active
        int lock_version
    }
    suppliers {
        bigint id PK
        bigint store_id FK
        string name
        string name_kana
        string addressee "発注書の宛名"
        bigint order_method_code_id FK
        string fax_number
        string phone_number
        boolean active
    }
    supplier_items {
        bigint id PK
        bigint store_id FK
        bigint supplier_id FK
        bigint item_id FK "supplier_id と組で一意"
        bigint purchase_unit_code_id FK "ケース・箱 など"
        decimal units_per_purchase "1仕入単位 = 在庫単位いくつ"
        decimal unit_price "現在の単価（税抜・仕入単位あたり）"
        boolean is_primary "商品ごとに1件だけ"
        boolean active
        int lock_version
    }
```

## 4. 夜の在庫チェック・発注・朝の検品

```mermaid
erDiagram
    stock_locations ||--o{ inventory_counts : "数えた場所"
    staffs ||--o{ inventory_counts : "入力した人"
    inventory_counts ||--o{ inventory_count_lines : "明細"
    stock_location_items ||--o{ inventory_count_lines : "数えた商品"
    suppliers ||--o{ purchase_orders : "発注先"
    staffs ||--o{ purchase_orders : "発行した人"
    purchase_orders ||--o{ purchase_order_lines : "明細"
    supplier_items ||--o{ purchase_order_lines : "発注した商品"
    purchase_orders ||--o| receipts : "検品"
    suppliers ||--o{ receipts : "納品元"
    staffs ||--o{ receipts : "届いたを押した人"
    receipts ||--o{ receipt_lines : "明細"
    purchase_order_lines |o--o{ receipt_lines : "発注の明細"
    supplier_items ||--o{ receipt_lines : "届いた商品"

    inventory_counts {
        bigint id PK
        bigint store_id FK
        bigint stock_location_id FK
        date business_date "stock_location_id と組で一意"
        string status "draft か confirmed"
        bigint recorded_by_staff_id FK
        datetime confirmed_at
        int lock_version
    }
    inventory_count_lines {
        bigint id PK
        bigint inventory_count_id FK
        bigint stock_location_item_id FK "inventory_count_id と組で一意"
        decimal counted_quantity "残り（数えていなければ空）"
    }
    purchase_orders {
        bigint id PK
        bigint store_id FK
        bigint supplier_id FK
        date business_date
        date delivery_date
        string status "draft・issued・received・cancelled"
        bigint issued_by_staff_id FK
        datetime issued_at
        int lock_version
    }
    purchase_order_lines {
        bigint id PK
        bigint purchase_order_id FK
        bigint supplier_item_id FK "purchase_order_id と組で一意"
        decimal quantity "仕入単位"
        string item_name_snapshot "発注時点の名前"
        decimal units_per_purchase_snapshot "発注時点の入数"
        decimal unit_price_snapshot "発注時点の単価"
    }
    receipts {
        bigint id PK
        bigint store_id FK
        bigint purchase_order_id FK "一意。発注外なら空"
        bigint supplier_id FK
        date business_date
        string idempotency_key UK "届いたの二度押し防止"
        bigint recorded_by_staff_id FK
        datetime received_at
    }
    receipt_lines {
        bigint id PK
        bigint receipt_id FK
        bigint purchase_order_line_id FK "発注外なら空"
        bigint supplier_item_id FK
        decimal received_quantity "仕入単位"
        decimal unit_price "この納品の単価"
    }
```

## 5. 受払台帳

```mermaid
erDiagram
    stores ||--o{ inventory_ledger_entries : "記録"
    items ||--o{ inventory_ledger_entries : "商品"
    stock_locations ||--o{ inventory_ledger_entries : "場所"
    receipt_lines |o--o{ inventory_ledger_entries : "元: 検品"
    inventory_count_lines |o--o{ inventory_ledger_entries : "元: 在庫チェック"
    code_values |o--o{ inventory_ledger_entries : "ロス理由・訂正理由"
    inventory_ledger_entries |o--o| inventory_ledger_entries : "打ち消す元の記録"
    staffs ||--o{ inventory_ledger_entries : "記録した人"

    inventory_ledger_entries {
        bigint id PK
        bigint store_id FK
        date business_date "業務上の日付"
        bigint item_id FK
        bigint stock_location_id FK
        string entry_type "receive・allocate_out・allocate_in・nightly_count・loss・transfer_out・transfer_in・adjust・reversal"
        decimal quantity "在庫単位。入はプラス、出はマイナス。0は不可"
        decimal unit_cost "記録時点の単価（在庫単位あたり）"
        boolean estimated "推定（生ものの使用量の割り当て）"
        uuid operation_id "同じ操作で作った行をまとめる"
        bigint receipt_line_id FK
        bigint inventory_count_line_id FK
        bigint reason_code_id FK "ロス・訂正のとき"
        bigint reverses_entry_id FK "一意。訂正のとき"
        bigint recorded_by_staff_id FK
        datetime created_at "記録した時刻（サーバー時刻）"
    }
```

### 1つの表で、全部の動きを表す

ロス・移動・訂正は、第1段では別の表を作らず、台帳の種類（`entry_type`）で表す。

| 操作 | 台帳に書く行 | `operation_id` |
|---|---|---|
| 届いた | 本在庫へ `receive`（＋）、続けて本在庫から `allocate_out`（−）と各場所へ `allocate_in`（＋） | 1回の「届いた」で共通 |
| 夜の在庫チェック | 帳簿と残りの差を `nightly_count` として記録（場所によってはプラスもある。下の「夜の在庫チェックの差」を参照） | 1回の確認で共通 |
| ロス | `loss`（−）＋ ロス理由 | 1件ごと |
| 移動 | 移動元 `transfer_out`（−）と移動先 `transfer_in`（＋） | 2行で共通 |
| 訂正 | 元の行を打ち消す `reversal`（符号が逆）＋ 正しい行 | 2行で共通 |

### 夜の在庫チェックの差

昼間の補充は記録しない。夜の残りが、その日の最後の結果として正しいからである。

```
ある場所の差 ＝ 夜の残り − 帳簿（前の夜の残り ＋ 届いた・振り分け・ロス・移動）
            ＝ −（その場所で使った量）＋（昼間に補充で入ってきた量）− （補充で出ていった量）
```

- 昼間の補充は店の中での移動なので、**商品ごとに全部の場所を合計すると打ち消し合い、合計の差 ＝ その日の使用量**になる。
- 場所ごとの差は「使用＋補充の出入り」なので、補充を受けた場所ではプラスになりうる。プラスを誤りとして扱わない。
- 使用量の集計は**商品単位（全場所の合計）**で行う。場所ごとの使用量は出さない。重点品目は 0006 のとおり補充を記録するので、場所ごとにも正しく出る。
- 夜に数えなかった場所は差を記録しない。次に数えた夜の差に、数えなかった日の分も含まれる（時系列で追いつく）。
- 数え間違い・記録しなかったロスも差に含まれる。入力を増やして分けることはせず、「商品の使用量がいつもの範囲から大きく外れた」ときに画面で知らせる（第2段以降）。
- `adjust` は月次・年次の棚卸しと訂正にだけ使う。

## 6. 在庫数の求め方

第1段では「現在の在庫数」を保存しない。台帳を合計して求める。

```
ある商品・ある場所の在庫数 ＝ その商品・場所の台帳の quantity の合計
ある日の終わりの在庫数   ＝ business_date がその日以前の行の合計
```

- 台帳は1年で数十万行の見込みで、インデックス（`store_id, item_id, stock_location_id, business_date`）があれば合計で十分速い。
- 遅くなったら、日末・月末のスナップショット（派生データ）を第2段で足す。台帳は変えずに足せる。

## 7. DBで守る制約

| 守ること | 制約 |
|---|---|
| 別の店舗のデータを指さない | 子の表にも `store_id` を持ち、`(store_id, id)` の複合外部キーで親と店舗の一致を保証する |
| 「届いた」の二度押し | `receipts.idempotency_key` 一意、`receipts.purchase_order_id` 一意（空を除く） |
| 同じ日の同じ場所の在庫チェックを2つ作らない | `inventory_counts (stock_location_id, business_date)` 一意 |
| 1つの記録を2回打ち消さない | `inventory_ledger_entries.reverses_entry_id` 一意 |
| 台帳の数量 | CHECK `quantity <> 0` |
| ロス・訂正には理由が要る | CHECK `entry_type` が loss / adjust / reversal なら `reason_code_id` が空でない |
| 通常の仕入先は商品ごとに1件 | `supplier_items (item_id) WHERE is_primary` の部分一意インデックス |
| 台帳は追記のみ | アプリで更新・削除の API を作らない。DB でも、アプリ用のユーザーには UPDATE・DELETE を許可しない |
| 同時に編集した在庫チェック・マスタの上書き | `lock_version` による楽観ロック |

## 8. 第1段で決めて単純にしたこと

| 単純にしたこと | 第1段での扱い | 後で足すとき |
|---|---|---|
| 権限 | `staffs.role` の2択（店長・スタッフ） | ロール・権限の表を足し、`role` から移す |
| 入力担当の切り替え（PIN） | 記録は「記録した人」1人だけ | 端末ログイン者の列と切り替え履歴を足す |
| レイアウト | 保管場所を店舗に直接ぶら下げる | フロア・エリアの表を足し、`stock_locations.area_id` を追加 |
| 単価の履歴 | `supplier_items.unit_price` に現在の単価を1つ。過去の金額は台帳の `unit_cost` に残る | 単価の履歴表を足す |
| 振り分け予定 | 届いたときに、定数と前夜の残りから自動で計算する | 振り分け予定の表を足す |
| ロス・移動・訂正の伝票 | 台帳の行で表す | 伝票の表が要るなら足す |

## 9. 第2段以降で足すもの

- **派生データ**：日末・月末スナップショット、締め、帳票ファイル、定期処理の記録、お知らせ・既読
- **正のデータの拡張**：ロール・権限、入力担当の切り替え履歴、フロア・エリア・ポジション、単価の履歴、振り分け予定、監査記録

どれも新しい表を足すか、列を足すだけで済む。第1段の表を作り直す必要はない。

## 10. 未確定の点

| 未確定事項 | 影響する列 |
|---|---|
| 営業日の区切り（0時を過ぎた記録の日付） | `business_date` の決め方。サーバー時刻から計算する |
| 単価のルール（Q-06） | `inventory_ledger_entries.unit_cost` に入れる値 |
