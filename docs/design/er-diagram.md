# ZAIKO ER図

- バージョン：0.3
- 対応要件：`docs/requirements/requirements.md` v0.12（MVP）
- 対応する決定記録：0004（ログイン・権限）、0005（マスタで設定）、0006（夜に発注・朝は届いた）、0007（生もの）
- ステータス：論理設計（叩き台）。実装に使うのは第1段の図と [テーブル定義書（第1段）](./tables-phase1.md)。本図は全体の見通しとして残し、第1段に合わせる作業は Issue #52 で行う
- 最初に実装する範囲：[ER図（第1段：正のデータのみ）](./er-diagram-phase1.md)
- 注意：2026-12-15 の決定（朝は「仕分完了」で各保管場所へ直接記録、お知らせの既読は店舗で1つ、店舗の設定）は第1段の図に先に反映している。本図の 6章・8章は次の改訂で合わせる
- 関連資料：[テーブル定義書（第1段）](./tables-phase1.md) / [共通方針](./architecture-policies.md)

## 1. この版で変わったこと（v0.2 → v0.3）

| 区分 | 内容 |
|---|---|
| 追加 | フロア・エリア・補充の経路（0005）、基本コード（親と選択肢）、商品カテゴリ（3段）、仕入単価の履歴、振り分け予定、検品、受払台帳、日末・月末の在庫の保存（スナップショット）、締め、定期処理の実行記録、帳票ファイル、お知らせと既読、ロール・権限、入力担当の切り替え |
| 役割を変更 | `stock_location_items` を「商品の置き場所と定数」とし、定数（`par_quantity`）と欠品時の順番（`allocation_order`）を持たせる |
| 削除 | `oauth_identities`（Google ログインをやめたため。0004） |
| 拡張フェーズへ移動 | 発注の承認・変更提案・内容版・期限通知（`position_approval_authorizations`、`purchase_order_change_proposals`、`purchase_order_revisions`、`order_approval_events`、`order_task_notifications`） |
| 見直し中 | `position_items`（ポジション別使用食材）と `position_assignments`（担当履歴）は、権限の「範囲」と置き場所で足りるかを Issue #52 で判断する |

## 2. 全体のつながり（概要）

列は省略し、テーブルのつながりだけを示す。詳細は 3 章以降の領域ごとの図を見る。

```mermaid
erDiagram
    stores ||--o{ staffs : "所属"
    stores ||--o{ floors : "持つ"
    floors ||--o{ areas : "分ける"
    areas ||--o{ positions : "置く"
    areas ||--o{ stock_locations : "置く"
    stores ||--o{ items : "扱う"
    stores ||--o{ suppliers : "取引"
    items ||--o{ stock_location_items : "置き場所と定数"
    stock_locations ||--o{ stock_location_items : "置く商品"
    suppliers ||--o{ supplier_items : "仕入条件"
    items ||--o{ supplier_items : "仕入条件"
    suppliers ||--o{ purchase_orders : "発注先"
    purchase_orders ||--o{ purchase_order_lines : "明細"
    purchase_order_lines ||--o{ purchase_order_allocations : "振り分け予定"
    purchase_orders ||--o| receipts : "検品"
    receipts ||--o{ receipt_lines : "明細"
    inventory_counts ||--o{ inventory_count_lines : "明細"
    receipt_lines ||--o{ inventory_ledger_entries : "仕入・振り分け"
    inventory_count_lines ||--o{ inventory_ledger_entries : "使用・差異"
    loss_records ||--o{ inventory_ledger_entries : "ロス"
    stock_transfers ||--o{ inventory_ledger_entries : "移動"
    stock_corrections ||--o{ inventory_ledger_entries : "訂正"
    daily_closings ||--o{ stock_snapshots : "日末在庫"
    job_runs ||--o{ report_files : "作成"
    report_files ||--o{ notifications : "知らせる"
    notifications ||--o{ notification_reads : "既読"
```

## 3. 店舗・スタッフ・権限（FR-01、0004）

```mermaid
erDiagram
    stores ||--o{ staffs : "所属"
    stores ||--o{ roles : "定義"
    roles ||--o{ role_permissions : "持つ"
    permissions ||--o{ role_permissions : "付与"
    staffs ||--o{ staff_roles : "割り当て"
    roles ||--o{ staff_roles : "割り当て"
    staffs ||--o{ staff_permission_overrides : "個別の追加・制限"
    permissions ||--o{ staff_permission_overrides : "対象"
    staffs ||--o{ terminal_sessions : "端末ログイン"
    terminal_sessions ||--o{ operator_switches : "入力担当の切り替え"
    staffs ||--o{ operator_switches : "入力担当"
    stores ||--o{ audit_events : "記録"
    staffs |o--o{ audit_events : "操作した人"

    staffs {
        bigint id PK
        bigint store_id FK
        string name "表示名"
        string name_kana "よみがな"
        bigint staff_group_code_id FK "所属区分（基本コード）"
        string password_digest "ログイン用"
        string pin_digest "入力担当の切り替え用"
        boolean active
        int lock_version
    }
    roles {
        bigint id PK
        bigint store_id FK
        string name "店長・厨房 など"
    }
    permissions {
        bigint id PK
        string operation "操作（例: inventory.count.write）"
        string description
    }
    role_permissions {
        bigint id PK
        bigint role_id FK
        bigint permission_id FK
        string scope_type "範囲の種類（全体・ポジション・保管場所）"
        bigint scope_id "範囲の対象（全体なら空）"
    }
    staff_permission_overrides {
        bigint id PK
        bigint staff_id FK
        bigint permission_id FK
        string effect "allow か deny"
        string scope_type
        bigint scope_id
    }
    terminal_sessions {
        bigint id PK
        bigint store_id FK
        bigint staff_id FK "端末にログインした人"
        datetime logged_in_at
        datetime logged_out_at
    }
    operator_switches {
        bigint id PK
        bigint terminal_session_id FK
        bigint staff_id FK "切り替え後の入力担当（未選択なら空）"
        string result "成功・PIN誤り・自動で未選択"
        datetime switched_at
    }
    audit_events {
        bigint id PK
        bigint store_id FK
        bigint operator_staff_id FK "入力担当"
        bigint terminal_staff_id FK "端末ログイン者"
        string event_type
        string target_type
        bigint target_id
        jsonb changes "許可した項目だけ"
        datetime occurred_at
    }
```

- 権限は「操作 × 範囲」。初期値は拒否、照会は全員に許可（0004）。
- `role_permissions.scope_id` のように種類で参照先が変わる列は、DBの外部キーを張れない。登録時にサービスで店舗一致と存在を検証する。

## 4. 基本コード・レイアウト（FR-05、FR-05a、FR-19、0005）

```mermaid
erDiagram
    stores ||--o{ code_types : "定義"
    code_types ||--o{ code_values : "選択肢"
    code_values |o--o{ code_values : "孫（必要なときだけ）"
    stores ||--o{ floors : "持つ"
    floors ||--o{ areas : "分ける"
    areas ||--o{ positions : "置く"
    areas ||--o{ stock_locations : "置く"
    positions |o--o{ stock_locations : "手元の保管場所"
    code_values ||--o{ stock_locations : "保管場所の種類"
    code_values ||--o{ positions : "在庫管理の区分"
    stock_locations ||--o{ replenishment_routes : "補充元"
    stock_locations ||--o{ replenishment_routes : "補充先"

    code_types {
        bigint id PK
        bigint store_id FK
        string code UK "UNIT・STORE_TYPE・LOSS など"
        string name "単位区分 など"
        boolean system_reserved "プログラムが使う"
    }
    code_values {
        bigint id PK
        bigint code_type_id FK
        bigint parent_id FK "孫のときの親（子なら空）"
        string code "MAI など（英数字）"
        string name "枚 など"
        int sort_order
        boolean system_reserved "削除・コード変更を禁止"
        boolean active
    }
    floors {
        bigint id PK
        bigint store_id FK
        string name "1F・屋外"
        int sort_order
    }
    areas {
        bigint id PK
        bigint floor_id FK
        bigint area_type_code_id FK "厨房・カウンター・屋外倉庫"
        string name
        decimal grid_x
        decimal grid_y
        decimal width
        decimal depth
    }
    positions {
        bigint id PK
        bigint area_id FK
        string name "揚場・焼き場 など"
        bigint stock_mode_code_id FK "在庫管理する・しない"
        decimal grid_x
        decimal grid_y
        decimal width
        decimal depth
        boolean active
    }
    stock_locations {
        bigint id PK
        bigint area_id FK
        bigint position_id FK "手元の保管場所なら所属ポジション"
        bigint location_type_code_id FK "冷蔵・冷凍・棚・倉庫・生け簀"
        string name "星崎 冷蔵庫 など"
        boolean is_main_stock "本在庫か"
        decimal grid_x
        decimal grid_y
        decimal width
        decimal depth
        decimal height
        boolean active
    }
    replenishment_routes {
        bigint id PK
        bigint from_stock_location_id FK
        bigint to_stock_location_id FK
        int sort_order
    }
```

- どの表も店舗に属する。`floors` から下は親をたどって店舗が決まるが、店舗境界の検証と検索を速くするため、実装では各表にも `store_id` を持たせて複合外部キーで一致を保証する（v0.2 の方針を引き継ぐ）。図では省略している。
- 生け簀は `stock_locations` の種類の1つ（0007）。

## 5. 商品・仕入先（FR-02〜FR-04、FR-06）

```mermaid
erDiagram
    stores ||--o{ item_categories : "定義"
    item_categories |o--o{ item_categories : "親（大→中→小）"
    item_categories ||--o{ items : "分類"
    code_values ||--o{ items : "在庫単位"
    items ||--o{ stock_location_items : "置き場所と定数"
    stock_locations ||--o{ stock_location_items : "置く商品"
    stores ||--o{ suppliers : "取引"
    code_values ||--o{ suppliers : "発注方法"
    suppliers ||--o{ supplier_items : "取扱"
    items ||--o{ supplier_items : "仕入先"
    code_values ||--o{ supplier_items : "仕入単位・税区分"
    supplier_items ||--o{ supplier_item_prices : "単価の履歴"

    item_categories {
        bigint id PK
        bigint store_id FK
        bigint parent_id FK "大分類なら空"
        int depth "1〜3"
        string name
        int aging_target_days "熟成の目安日数（任意）"
        int sort_order
        boolean active
    }
    items {
        bigint id PK
        bigint store_id FK
        bigint item_category_id FK "一番下の分類"
        bigint base_unit_code_id FK "在庫単位"
        string code
        string name
        string name_kana "よみがな（検索用）"
        boolean key_item "重点品目"
        int aging_target_days "商品ごとの上書き"
        boolean active
        int lock_version
    }
    stock_location_items {
        bigint id PK
        bigint item_id FK
        bigint stock_location_id FK
        decimal par_quantity "定数（在庫単位）"
        int allocation_order "欠品時に入れる順（小さいほど先）"
        boolean active
        int lock_version
    }
    suppliers {
        bigint id PK
        bigint store_id FK
        string name
        string name_kana
        string addressee "発注書の宛名"
        bigint order_method_code_id FK "FAX・電話・LINE・Web"
        string fax_number
        string phone_number
        string contact_name
        time order_cutoff_time "発注の締め"
        boolean active
    }
    supplier_items {
        bigint id PK
        bigint supplier_id FK
        bigint item_id FK
        bigint purchase_unit_code_id FK "仕入単位"
        decimal units_per_purchase "1仕入単位 = 在庫単位いくつ"
        bigint tax_code_id FK "8%・10%"
        decimal min_order_quantity
        boolean is_primary "通常の仕入先（商品ごとに1件）"
        boolean active
    }
    supplier_item_prices {
        bigint id PK
        bigint supplier_item_id FK
        decimal unit_price "税抜・仕入単位あたり"
        date effective_from UK "supplier_item_id と組で一意"
        bigint changed_by_staff_id FK
    }
```

- `stock_location_items` は（商品, 保管場所）で一意。定数と欠品時の順番を1行で持つ（商品マスタの「置き場所と定数」）。
- `supplier_items.is_primary` は商品ごとに1件だけ true。PostgreSQL の部分一意インデックス（`WHERE is_primary`）で保証する。
- 単価は上書きせず、適用日つきで行を足す。過去の金額は変わらない。

## 6. 夜の在庫チェック・発注・朝の検品（FR-07、FR-17、FR-18、0006）

```mermaid
erDiagram
    stock_locations ||--o{ inventory_counts : "数えた場所"
    inventory_counts ||--o{ inventory_count_lines : "明細"
    stock_location_items ||--o{ inventory_count_lines : "数えた商品"
    staffs ||--o{ inventory_counts : "確認者・入力担当"
    suppliers ||--o{ purchase_orders : "発注先"
    purchase_orders ||--o{ purchase_order_lines : "明細"
    supplier_items ||--o{ purchase_order_lines : "発注した仕入条件"
    purchase_order_lines ||--o{ purchase_order_allocations : "振り分け予定"
    stock_location_items ||--o{ purchase_order_allocations : "入れる先"
    purchase_orders ||--o| receipts : "検品（発注どおり）"
    suppliers ||--o{ receipts : "納品元"
    receipts ||--o{ receipt_lines : "明細"
    purchase_order_lines |o--o{ receipt_lines : "発注の明細（発注外なら空）"
    supplier_items ||--o{ receipt_lines : "届いた仕入条件"
    code_values |o--o{ receipt_lines : "検品の差異区分"

    inventory_counts {
        bigint id PK
        bigint store_id FK
        bigint stock_location_id FK
        date business_date "営業日"
        string count_type "夜のチェック・月次確認・年次"
        string status "下書き・確認済み・未確認"
        bigint confirmed_by_staff_id FK "確認した人"
        bigint operator_staff_id FK "入力担当"
        bigint terminal_staff_id FK "端末ログイン者"
        int revision_no
        int lock_version
    }
    inventory_count_lines {
        bigint id PK
        bigint inventory_count_id FK
        bigint stock_location_item_id FK
        decimal book_quantity "帳簿（下書き）"
        decimal counted_quantity "残り（未確認は空）"
        decimal planned_quantity "明日入れる数"
    }
    purchase_orders {
        bigint id PK
        bigint store_id FK
        bigint supplier_id FK
        date business_date "発注した営業日"
        date delivery_date "届く日"
        string status "下書き・発行済み・検品済み・取消"
        datetime issued_at
        bigint issued_by_staff_id FK
        int lock_version
    }
    purchase_order_lines {
        bigint id PK
        bigint purchase_order_id FK
        bigint supplier_item_id FK
        bigint item_id FK "集計用（supplier_item と一致を検証）"
        decimal quantity "仕入単位"
        string item_name_snapshot "発注時点の名前"
        string spec_snapshot "発注時点の規格"
        decimal unit_price_snapshot "発注時点の単価"
    }
    purchase_order_allocations {
        bigint id PK
        bigint purchase_order_line_id FK
        bigint stock_location_item_id FK
        decimal planned_quantity "在庫単位"
        boolean from_unchecked "未確認でいつもの量"
    }
    receipts {
        bigint id PK
        bigint store_id FK
        bigint purchase_order_id FK "発注外の納品なら空"
        bigint supplier_id FK
        date business_date
        datetime received_at
        string receipt_type "発注どおり・発注外（仕入伝票）"
        string idempotency_key UK "届いたの二度押し防止"
        bigint operator_staff_id FK
        bigint terminal_staff_id FK
    }
    receipt_lines {
        bigint id PK
        bigint receipt_id FK
        bigint purchase_order_line_id FK
        bigint supplier_item_id FK
        decimal received_quantity "仕入単位"
        decimal unit_price "この納品の単価"
        bigint diff_code_id FK "欠品・数量違い・品違い など"
    }
```

- `purchase_orders` と `receipts` は 1 対 0..1。`receipts.purchase_order_id` に一意制約（空を除く）を付け、同じ発注を2回検品できないようにする。
- 「届いた」は1つのトランザクションで、`receipts`・`receipt_lines` と受払台帳（仕入＋振り分け）を作る。`idempotency_key` の一意制約で二度押しを防ぐ。
- 発注明細は名前ではなく ID で持つ。`*_snapshot` は発注書の控えで、集計には使わない。

## 7. 受払台帳・ロス・移動・訂正（FR-08〜FR-11、FR-16）

```mermaid
erDiagram
    stores ||--o{ inventory_ledger_entries : "記録"
    items ||--o{ inventory_ledger_entries : "商品"
    stock_locations ||--o{ inventory_ledger_entries : "場所"
    positions |o--o{ inventory_ledger_entries : "使ったポジション"
    inventory_ledger_entries |o--o| inventory_ledger_entries : "逆の記録（訂正）"
    receipt_lines |o--o{ inventory_ledger_entries : "元: 検品"
    inventory_count_lines |o--o{ inventory_ledger_entries : "元: 在庫チェック"
    loss_records |o--o{ inventory_ledger_entries : "元: ロス"
    stock_transfers |o--o{ inventory_ledger_entries : "元: 移動"
    stock_corrections |o--o{ inventory_ledger_entries : "元: 訂正"
    stock_location_items ||--o{ loss_records : "ロスした商品"
    code_values ||--o{ loss_records : "ロス理由"
    stock_locations ||--o{ stock_transfers : "移動元・移動先"
    items ||--o{ stock_transfers : "商品"
    code_values ||--o{ stock_corrections : "訂正理由"

    inventory_ledger_entries {
        bigint id PK
        bigint store_id FK
        date business_date "営業日"
        datetime occurred_at
        bigint item_id FK
        bigint stock_location_id FK
        bigint position_id FK "使用・推定のとき"
        string entry_type "仕入・振り分け出・振り分け入・移動・使用・ロス・差異・訂正"
        decimal quantity "在庫単位。入はプラス、出はマイナス"
        decimal unit_cost "その時点の単価（在庫単位あたり）"
        decimal amount "金額"
        boolean estimated "推定（振り分け予定の割合で割り当て）"
        bigint receipt_line_id FK
        bigint inventory_count_line_id FK
        bigint loss_record_id FK
        bigint stock_transfer_id FK
        bigint stock_correction_id FK
        bigint reverses_entry_id FK "訂正で打ち消す元の記録"
        bigint operator_staff_id FK
        bigint terminal_staff_id FK
    }
    loss_records {
        bigint id PK
        bigint store_id FK
        bigint stock_location_item_id FK
        bigint loss_reason_code_id FK "傷み・へい死 など"
        date business_date
        decimal quantity
        bigint operator_staff_id FK
        bigint terminal_staff_id FK
    }
    stock_transfers {
        bigint id PK
        bigint store_id FK
        bigint item_id FK
        bigint from_stock_location_id FK
        bigint to_stock_location_id FK
        date business_date
        decimal quantity
        bigint operator_staff_id FK
    }
    stock_corrections {
        bigint id PK
        bigint store_id FK
        bigint correction_reason_code_id FK
        string memo
        bigint operator_staff_id FK
        datetime corrected_at
    }
```

- **受払台帳は追記のみ**。更新・削除はしない。訂正は `reverses_entry_id` で元の記録を指す「逆の記録」と、正しい記録を足す。
- 記録の元は、種類ごとに別の外部キー列で持ち、「どれか1つだけ値がある」ことを CHECK 制約で保証する（Rails のポリモーフィック関連は外部キーを張れないため採らない）。
- `unit_cost` は記録した時点の単価を保存する。単価を伝票の実単価にするかマスタ単価にするかは未確定（要件「単価のルール」）。どちらに決まっても、この列に入れる値が変わるだけで、表の形は変わらない。

## 8. 締め・帳票・お知らせ（FR-21、FR-22）

```mermaid
erDiagram
    stores ||--o{ daily_closings : "毎晩の締め"
    daily_closings ||--o{ stock_snapshots : "日末の在庫"
    stores ||--o{ month_closings : "月の確定"
    items ||--o{ stock_snapshots : "商品"
    stock_locations ||--o{ stock_snapshots : "場所"
    stores ||--o{ job_runs : "定期処理"
    job_runs |o--o{ job_runs : "再実行の元"
    job_runs |o--o{ daily_closings : "締めた処理"
    job_runs ||--o{ report_files : "作った帳票"
    report_files |o--o{ report_files : "作り直し前"
    stores ||--o{ notifications : "お知らせ"
    report_files |o--o{ notifications : "取り出す帳票"
    job_runs |o--o{ notifications : "失敗の知らせ"
    notifications ||--o{ notification_reads : "既読"
    staffs ||--o{ notification_reads : "読んだ人"

    daily_closings {
        bigint id PK
        bigint store_id FK
        date business_date UK "store_id と組で一意"
        string status "締め済み・作り直し要"
        bigint job_run_id FK
        datetime closed_at
    }
    stock_snapshots {
        bigint id PK
        bigint store_id FK
        date snapshot_date
        string period_type "日末・月末・年末"
        bigint item_id FK
        bigint stock_location_id FK
        decimal quantity
        decimal amount
    }
    month_closings {
        bigint id PK
        bigint store_id FK
        date month "月初の日付"
        string status "未確定・確定"
        bigint locked_by_staff_id FK
        datetime locked_at
    }
    job_runs {
        bigint id PK
        bigint store_id FK
        string job_type "締め・月間在庫表・年末在庫表・作り直し"
        date target_date "対象の日・月・期"
        string status "待ち・実行中・成功・失敗"
        bigint retry_of_job_run_id FK
        bigint started_by_staff_id FK "手動の再実行なら"
        string user_message "画面に出す失敗の説明（内部情報を含めない）"
        datetime started_at
        datetime finished_at
    }
    report_files {
        bigint id PK
        bigint store_id FK
        bigint job_run_id FK
        string report_type "月間時点在庫表・年末時点在庫表"
        date target_date
        string format "csv・pdf"
        int version "作り直すたびに増える"
        bigint replaces_report_file_id FK
        string storage_key "ファイルの保存先"
    }
    notifications {
        bigint id PK
        bigint store_id FK
        string kind "帳票ができた・作り直した・処理の失敗"
        string title
        bigint report_file_id FK
        bigint job_run_id FK
        string required_permission "見られる人の権限"
        datetime expires_at "90日後"
    }
    notification_reads {
        bigint id PK
        bigint notification_id FK
        bigint staff_id FK
        datetime read_at
    }
```

- `stock_snapshots` は（店舗, 日付, 期間の種類, 商品, 保管場所）で一意。同じ処理を何度実行しても上書きで同じ結果になる（冪等）。
- ある時点の在庫 ＝ 直前の `stock_snapshots` ＋ それ以降の `inventory_ledger_entries`。
- `notification_reads` は（お知らせ, スタッフ）で一意。
- `month_closings` は Q-27（月の確定を行うか）が決まるまで仮置き。

## 9. 未確定の点と、図への影響

| 未確定事項 | 図への影響 |
|---|---|
| 営業日の区切り（0時を過ぎた記録の日付） | `business_date` を持つ表すべて。区切りの時刻を店舗の設定として `stores` に持つかを決める |
| 単価のルール（Q-06） | `inventory_ledger_entries.unit_cost` に入れる値の決め方だけが変わる |
| 月の確定（Q-27） | `month_closings` を残すか消すか |
| 年末の基準日（Q-26） | `job_runs.target_date` の決め方。店舗の設定（決算月）を `stores` に持つ可能性 |
| `position_items`・`position_assignments` | 権限の範囲と置き場所で足りれば削除する |

## 10. 拡張フェーズで追加する範囲

- 発注の承認・変更提案・内容版（FR-E02）
- 仕入先カレンダー（FR-E05）
- 売上・予約・メニュー・レシピ（FR-E08〜E11）
- 滞留月数の目安（FR-E12）、標準の歩留まり（商品マスタの列追加）
- Power BI 向けの読み取り専用ビュー（FR-E14）

本ER図は論理設計を確認するための図であり、Migration や DB 構造の完成を意味しない。
第1段の列・制約・インデックスの正本は `tables-phase1.md`。第2段以降の表は Issue #52 で定める。
