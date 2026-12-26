# ZAIKO テーブル定義書（第1段）

- バージョン：0.1
- 対応：[ER図（第1段）](./er-diagram-phase1.md) v0.2、要件定義書 v0.14
- DB：PostgreSQL ／ ORM：Rails 8.1（Active Record）
- 状態：Migration 未実装。旧版のテーブル定義書（26テーブル案）は廃止した。表の定義はこの文書を正とする
- 共通の作り方（ロック・トランザクション・API・エラーの形）：[共通方針](./architecture-policies.md)
- 実装の進め方：[第1段 実装ガイド](./implementation-guide-phase1.md)

## 1. 共通ルール

### 表記

| 項目 | 意味 |
|---|---|
| NULL | `不可` ＝ `null: false` |
| DEFAULT | DB に設定する初期値 |
| 制約 | PK・FK・UNIQUE・CHECK・INDEX |

### すべての表に共通

| ルール | 内容 | 理由 |
|---|---|---|
| 主キー | `id bigint`（Rails 標準） | — |
| 日時 | `created_at`・`updated_at`（`datetime(6)`、UTC で保存） | 画面では店舗のタイムゾーンに直して表示する |
| 店舗 | `stores` 以外のすべての表に `store_id`（NULL 不可） | 店舗境界をすべての表で同じ方法で守るため |
| 店舗境界の外部キー | 親の表に `UNIQUE(store_id, id)` を張り、子は `(store_id, 親_id)` → `(store_id, id)` の**複合外部キー**で参照する | 別の店舗の行を指す外部キーを DB が拒否する（アプリのバグがあっても混ざらない） |
| 削除 | 行は削除しない。マスタは `active` を false にする（無効化） | 過去の記録の参照先が消えないようにする |
| 外部キーの削除時 | すべて `RESTRICT`（参照されている行は削除できない） | 同上 |
| 楽観ロック | 人が同時に直しうる表に `lock_version integer NOT NULL DEFAULT 0` | 後から保存した人が前の人の変更を黙って上書きするのを防ぐ |

### 数値の型

| 用途 | 型 | 例 |
|---|---|---|
| 数量（在庫単位） | `decimal(12,3)` | 1.250 kg、12 本 |
| 仕入単位の入数 | `decimal(12,3)` | 1ケース ＝ 12.000 本 |
| 単価（仕入単位あたり・円） | `decimal(12,2)` | 1,280.00 円 |
| 単価（在庫単位あたり・円） | `decimal(14,4)` | 106.6667 円／本（割り算の端数を残す） |

数量は DB では小数第3位まで持つ。画面の入力・表示だけを、店舗の設定と単位区分の「小数の桁」に合わせる（設定を変えても保存済みの数は変わらない）。

---

## 2. 店舗・人

### 2.1 `stores`（店舗）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `code` | 店舗コード | string(30) | 不可 | — | UNIQUE |
| `name` | 店舗名 | string(150) | 不可 | — | — |
| `time_zone` | タイムゾーン | string(50) | 不可 | `'Asia/Tokyo'` | — |
| `business_day_start` | 営業日の区切り | time | 不可 | `'04:00'` | この時刻より前の記録は前日の業務 |
| `closed_wdays` | 定休日 | integer[] | 不可 | `'{0}'` | 曜日の番号の配列（0 ＝ 日曜）。CHECK 各要素が 0〜6。CHECK 7曜日すべてにはできない（届く日が決まらないため） |
| `decimal_enabled` | 小数を使うか | boolean | 不可 | true | — |
| `decimal_places` | 既定の小数の桁 | smallint | 不可 | 2 | CHECK 0〜3 |
| `active` | 有効 | boolean | 不可 | true | — |
| `lock_version` | — | integer | 不可 | 0 | — |

ER図の `closed_weekdays`（ビット）は、読みやすさを優先して整数の配列 `closed_wdays` にした。

### 2.2 `staffs`（スタッフ）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `name` | 表示名 | string(50) | 不可 | — | ログイン画面のプルダウンに出る |
| `name_kana` | よみがな | string(100) | 不可 | — | 並び替え用 |
| `role` | 役割 | string(20) | 不可 | `'staff'` | CHECK `role IN ('manager','staff')` |
| `password_digest` | パスワード | string | 不可 | — | `has_secure_password` が使う |
| `pin_digest` | PIN | string | 可 | — | 入力担当の切り替え用。数字4〜6桁を bcrypt で保存する。未設定なら NULL |
| `failed_attempts` | 続けて失敗した回数 | integer | 不可 | 0 | パスワードと PIN を合わせて数える。CHECK `>= 0` |
| `locked_until` | ロックの期限 | datetime(6) | 可 | — | 5回続けて失敗したら15分後。過ぎるまで、正しい値でもログイン・切り替えできない |
| `active` | 有効 | boolean | 不可 | true | 無効のスタッフはログインできない |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`store_id`, `id`)（子の複合外部キー用）
- UNIQUE(`store_id`, `name`)（プルダウンで同じ名前が並ばないように）

### 2.3 `devices`（登録した端末）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `name` | 端末の名前 | string(50) | 不可 | — | 例: 店内の PC |
| `token_digest` | トークンのハッシュ | string(64) | 不可 | — | SHA-256。トークンそのものは Cookie にだけ入れる |
| `registered_by_staff_id` | 登録した人 | bigint | 不可 | — | 複合 FK → staffs |
| `revoked_at` | 失効させた日時 | datetime(6) | 可 | — | 紛失・売却のとき。入っている端末は使えない |

- UNIQUE(`token_digest`)、UNIQUE(`store_id`, `id`)

### 2.4 `sessions`（端末のログイン）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id`・`device_id`・`staff_id` | 店舗・端末・ログインした人 | bigint | 不可 | — | 複合 FK → devices・staffs |
| `operator_staff_id`・`operator_active_at` | 入力担当・最後に操作した時刻 | bigint・datetime(6) | 可 | — | 複合 FK → staffs。未選択なら両方 NULL（CHECK）。10分で未選択に戻る |
| `token_digest` | トークンのハッシュ | string(64) | 不可 | — | UNIQUE。devices と同じ |
| `last_used_at` | 最後に使った時刻 | datetime(6) | 不可 | — | 4時間使わなければ切れる |
| `expires_at` | 期限 | datetime(6) | 不可 | — | ログインから16時間 |

業務の記録ではないので、「行は削除しない」の例外とする。ログアウト・無効化のときに行を消し、その場で使えなくする。

---

## 3. 基本コード

### 3.1 `code_types`（基本コード）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `code` | 基本コード | string(30) | 不可 | — | 英大文字・数字・`_`。CHECK `code ~ '^[A-Z][A-Z0-9_]*$'` |
| `name` | 基本コード名称 | string(50) | 不可 | — | 単位区分 など |
| `description` | 説明 | string(200) | 可 | — | — |
| `system_reserved` | システムで使用 | boolean | 不可 | false | true の基本コードは削除・コード変更を禁止 |
| `active` | 有効 | boolean | 不可 | true | — |

- UNIQUE(`store_id`, `code`)、UNIQUE(`store_id`, `id`)

### 3.2 `code_values`（選択肢）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `code_type_id` | 基本コード | bigint | 不可 | — | 複合 FK (`store_id`, `code_type_id`) → code_types |
| `parent_id` | 親の選択肢 | bigint | 可 | — | 孫のときだけ。複合 FK (`store_id`, `parent_id`) → code_values |
| `code` | 選択肢コード | string(5) | 不可 | — | 数字5桁、00001 から自動で振る。CHECK `code ~ '^[0-9]{5}$' AND code <> '00000'` |
| `name` | 選択肢名 | string(50) | 不可 | — | — |
| `note` | 補足 | string(100) | 可 | — | — |
| `decimal_places` | 小数の桁 | smallint | 可 | — | 単位区分のときだけ使う。NULL ＝ 店舗の既定、0 ＝ 整数のみ。CHECK 0〜3 |
| `sort_order` | 並び順 | integer | 不可 | 0 | — |
| `system_key` | プログラム用の名前 | string(30) | 可 | — | プログラムが特定の選択肢を見分けるときに使う（例: `live_tank`）。番号を直接書かないため |
| `system_reserved` | システムで使用 | boolean | 不可 | false | — |
| `active` | 有効 | boolean | 不可 | true | — |

- UNIQUE(`code_type_id`, `code`)：子と孫を通して、基本コードの中で一意
- UNIQUE(`code_type_id`, `system_key`) WHERE `system_key IS NOT NULL`
- UNIQUE(`store_id`, `id`)
- 孫の親は同じ基本コードの選択肢であること、孫の下にさらに孫を作らないことは、モデルのバリデーションで守る

---

## 4. 場所・商品

### 4.1 `stock_locations`（保管場所）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `location_type_code_id` | 保管場所の種類 | bigint | 不可 | — | 複合 FK → code_values（冷蔵・冷凍・棚・倉庫・生け簀） |
| `name` | 名前 | string(50) | 不可 | — | 星崎 冷蔵庫 など |
| `is_main_stock` | 本在庫か | boolean | 不可 | false | 不足時に先に減らす場所 |
| `sort_order` | 並び順 | integer | 不可 | 0 | — |
| `active` | 有効 | boolean | 不可 | true | — |

- UNIQUE(`store_id`, `name`)、UNIQUE(`store_id`, `id`)

### 4.2 `item_categories`（商品カテゴリ）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `parent_id` | 親カテゴリ | bigint | 可 | — | 複合 FK → item_categories。大分類なら NULL |
| `depth` | 階層 | smallint | 不可 | — | CHECK 1〜3。CHECK `(depth = 1) = (parent_id IS NULL)` |
| `name` | 名前 | string(50) | 不可 | — | — |
| `sort_order` | 並び順 | integer | 不可 | 0 | — |
| `active` | 有効 | boolean | 不可 | true | — |

- UNIQUE(`store_id`, `parent_id`, `name`) NULLS NOT DISTINCT（同じ親の下で同じ名前を作らない。大分類どうしも比べる）
- UNIQUE(`store_id`, `id`)
- `depth` が親の `depth + 1` であることはモデルで守る

### 4.3 `items`（商品）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `item_category_id` | カテゴリ | bigint | 不可 | — | 複合 FK → item_categories |
| `base_unit_code_id` | 在庫単位 | bigint | 不可 | — | 複合 FK → code_values（単位区分） |
| `code` | 商品コード | string(10) | 不可 | — | 自動で振る |
| `name` | 商品名 | string(100) | 不可 | — | — |
| `name_kana` | よみがな | string(200) | 不可 | — | 候補検索用 |
| `key_item` | 重点品目 | boolean | 不可 | false | 補充を記録して場所ごとに追う |
| `active` | 有効 | boolean | 不可 | true | — |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`store_id`, `code`)、UNIQUE(`store_id`, `id`)
- INDEX(`store_id`, `name_kana`)（前方一致の候補検索。件数が増えたら `pg_trgm` を検討）

### 4.4 `stock_location_items`（置き場所と定数）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `item_id` | 商品 | bigint | 不可 | — | 複合 FK → items |
| `stock_location_id` | 保管場所 | bigint | 不可 | — | 複合 FK → stock_locations |
| `par_quantity` | 定数 | decimal(12,3) | 不可 | 0 | CHECK `>= 0` |
| `allocation_order` | 入れる順 | integer | 不可 | 0 | 小さいほど先に入れる。不足時は後ろから減らす |
| `active` | 有効 | boolean | 不可 | true | — |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`item_id`, `stock_location_id`)、UNIQUE(`store_id`, `id`)

---

## 5. 仕入先

### 5.1 `suppliers`（仕入先）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `name` | 仕入先名 | string(100) | 不可 | — | — |
| `name_kana` | よみがな | string(200) | 不可 | — | — |
| `addressee` | 発注書の宛名 | string(100) | 不可 | — | — |
| `order_method_code_id` | 発注方法 | bigint | 可 | — | 複合 FK → code_values |
| `fax_number` | FAX 番号 | string(20) | 可 | — | — |
| `phone_number` | 電話番号 | string(20) | 可 | — | — |
| `active` | 有効 | boolean | 不可 | true | — |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`store_id`, `name`)、UNIQUE(`store_id`, `id`)

### 5.2 `supplier_items`（商品仕入時設定）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `supplier_id` | 仕入先 | bigint | 不可 | — | 複合 FK → suppliers |
| `item_id` | 商品 | bigint | 不可 | — | 複合 FK → items |
| `purchase_unit_code_id` | 仕入単位 | bigint | 不可 | — | 複合 FK → code_values（ケース・箱 など） |
| `units_per_purchase` | 入数 | decimal(12,3) | 不可 | 1 | 1仕入単位 ＝ 在庫単位いくつ。CHECK `> 0` |
| `unit_price` | 単価 | decimal(12,2) | 不可 | 0 | 税抜・仕入単位あたり。CHECK `>= 0`。0 ＝ 未設定（手入力で最新にする） |
| `price_updated_by_staff_id` | 単価を変えた人 | bigint | 可 | — | 複合 FK → staffs。最後に変えた人（FR-04） |
| `price_updated_at` | 単価を変えた日時 | datetime(6) | 可 | — | CHECK 人と日時は両方あるか両方 NULL（一度も入れていなければ NULL） |
| `is_primary` | 通常の仕入先 | boolean | 不可 | false | — |
| `active` | 有効 | boolean | 不可 | true | — |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`supplier_id`, `item_id`)、UNIQUE(`store_id`, `id`)
- UNIQUE(`item_id`) WHERE `is_primary`（部分一意インデックス。通常の仕入先は商品ごとに1件）

---

## 6. 日々の流れ

### 6.1 `inventory_counts`（夜の在庫チェック）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `stock_location_id` | 保管場所 | bigint | 不可 | — | 複合 FK → stock_locations |
| `business_date` | 業務日付 | date | 不可 | — | サーバーで計算する |
| `status` | 状態 | string(20) | 不可 | `'draft'` | CHECK `IN ('draft','confirmed')` |
| `recorded_by_staff_id` | 入力した人 | bigint | 不可 | — | 複合 FK → staffs |
| `confirmed_at` | 確定日時 | datetime(6) | 可 | — | CHECK `(status = 'confirmed') = (confirmed_at IS NOT NULL)` |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`stock_location_id`, `business_date`)、UNIQUE(`store_id`, `id`)

### 6.2 `inventory_count_lines`（在庫チェックの明細）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `inventory_count_id` | 在庫チェック | bigint | 不可 | — | 複合 FK → inventory_counts |
| `stock_location_item_id` | 置き場所の商品 | bigint | 不可 | — | 複合 FK → stock_location_items |
| `book_quantity` | 帳簿の数 | decimal(12,3) | 不可 | — | 下書きを作った時点の台帳の合計（確定時に計算し直す） |
| `counted_quantity` | 残り | decimal(12,3) | 可 | — | 数えていなければ NULL。CHECK `>= 0` |

- UNIQUE(`inventory_count_id`, `stock_location_item_id`)、UNIQUE(`store_id`, `id`)

### 6.3 `purchase_orders`（発注書）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `supplier_id` | 仕入先 | bigint | 不可 | — | 複合 FK → suppliers |
| `business_date` | 発注した業務日付 | date | 不可 | — | — |
| `sequence` | 何枚目か | integer | 不可 | 1 | その仕入先への、その業務日付の何枚目か（取り消したものも数える）。CHECK `> 0` |
| `delivery_date` | 届く日 | date | 不可 | — | 次の営業日（定休日を飛ばす）。CHECK `> business_date` |
| `status` | 状態 | string(20) | 不可 | `'draft'` | CHECK `IN ('draft','issued','received','cancelled')` |
| `issued_by_staff_id` | 発行した人 | bigint | 可 | — | 複合 FK → staffs |
| `issued_at` | 発行日時 | datetime(6) | 可 | — | — |
| `cancelled_by_staff_id` | 取り消した人 | bigint | 可 | — | 複合 FK → staffs |
| `cancelled_at` | 取り消した日時 | datetime(6) | 可 | — | CHECK 取り消した人と日時は、両方あるか両方ない |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`store_id`, `id`)
- UNIQUE(`supplier_id`, `business_date`, `sequence`)（追加の発注書を出せる。二重保存を防ぐ仕組みは共通方針 4章）
- INDEX(`store_id`, `delivery_date`, `status`)（朝の「届く予定」の一覧と、夜の在庫チェックの前に「届く日を過ぎて仕分けが済んでいない発注書」があるかの確認）

### 6.4 `purchase_order_lines`（発注明細）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `purchase_order_id` | 発注書 | bigint | 不可 | — | 複合 FK → purchase_orders |
| `supplier_item_id` | 商品仕入時設定 | bigint | 不可 | — | 複合 FK → supplier_items |
| `quantity` | 発注数 | decimal(12,3) | 不可 | — | 仕入単位。CHECK `> 0` |
| `item_name_snapshot` | 発注時点の商品名 | string(100) | 不可 | — | 発注書の控え。集計には使わない |
| `purchase_unit_name_snapshot` | 発注時点の仕入単位名 | string(50) | 不可 | — | 同上 |
| `units_per_purchase_snapshot` | 発注時点の入数 | decimal(12,3) | 不可 | — | 同上 |
| `unit_price_snapshot` | 発注時点の単価 | decimal(12,2) | 不可 | — | 同上 |

- UNIQUE(`purchase_order_id`, `supplier_item_id`)、UNIQUE(`store_id`, `id`)

### 6.5 `purchase_order_allocations`（振り分け予定）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `purchase_order_line_id` | 発注明細 | bigint | 不可 | — | 複合 FK → purchase_order_lines |
| `stock_location_item_id` | 入れる先 | bigint | 不可 | — | 複合 FK → stock_location_items |
| `planned_quantity` | 予定数 | decimal(12,3) | 不可 | — | 在庫単位。CHECK `> 0` |
| `from_unchecked` | 数えなかった場所 | boolean | 不可 | false | いつもの量で予定を作ったとき true |

- UNIQUE(`purchase_order_line_id`, `stock_location_item_id`)、UNIQUE(`store_id`, `id`)
- 「予定の合計 ＝ 発注数 × 入数」はサービスで守る。届く数を本在庫以外の場所の不足へ入れる順に配り、残り（本在庫の不足・切り上げの端数）は本在庫にする。場所の不足をそのまま予定にしない（本在庫の余りで埋まる分まで仕入として記録してしまうため）

### 6.6 `receipts`（検品・仕分け）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `purchase_order_id` | 発注書 | bigint | 可 | — | 複合 FK → purchase_orders。発注外の納品（FR-07）は NULL |
| `supplier_id` | 仕入先 | bigint | 不可 | — | 複合 FK → suppliers |
| `business_date` | 業務日付 | date | 不可 | — | — |
| `status` | 状態 | string(20) | 不可 | `'sorting'` | CHECK `IN ('sorting','completed')` |
| `idempotency_key` | 二度押し防止キー | uuid | 不可 | — | 画面が作って送る |
| `completed_by_staff_id` | 仕分完了を押した人 | bigint | 可 | — | 複合 FK → staffs |
| `completed_at` | 完了日時 | datetime(6) | 可 | — | CHECK `(status = 'completed') = (completed_at IS NOT NULL)` |
| `lock_version` | — | integer | 不可 | 0 | — |

- UNIQUE(`idempotency_key`)
- UNIQUE(`purchase_order_id`) WHERE `purchase_order_id IS NOT NULL`
- UNIQUE(`store_id`, `id`)
- INDEX(`store_id`, `business_date`, `status`)（夜の在庫チェックの前に「未完了の仕分け」があるか調べる）

### 6.7 `receipt_lines`（検品の明細）

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `receipt_id` | 検品 | bigint | 不可 | — | 複合 FK → receipts |
| `purchase_order_allocation_id` | 振り分け予定 | bigint | 可 | — | 複合 FK → purchase_order_allocations。発注外なら NULL |
| `stock_location_id` | 入れた場所 | bigint | 不可 | — | 複合 FK → stock_locations |
| `supplier_item_id` | 商品仕入時設定 | bigint | 不可 | — | 複合 FK → supplier_items |
| `planned_quantity` | 予定数 | decimal(12,3) | 不可 | 0 | 在庫単位 |
| `received_quantity` | 入れた数 | decimal(12,3) | 不可 | — | 在庫単位。CHECK `>= 0` |
| `diff_code_id` | 差異の理由 | bigint | 可 | — | 複合 FK → code_values（検品の差異区分） |
| `unit_price` | 単価 | decimal(12,2) | 不可 | — | 仕入単位あたり。マスタ優先 |

- UNIQUE(`purchase_order_allocation_id`) WHERE `purchase_order_allocation_id IS NOT NULL`
- UNIQUE(`store_id`, `id`)
- CHECK `purchase_order_allocation_id IS NULL OR received_quantity = planned_quantity OR diff_code_id IS NOT NULL`（予定と違うなら理由が要る。発注外の行には予定がないので要らない）
- CHECK `purchase_order_allocation_id IS NOT NULL OR planned_quantity = 0`（発注外の行は予定数が 0）

---

## 7. 在庫

### 7.1 `inventory_ledger_entries`（受払台帳）

**追記のみ。** 更新・削除をしないので `updated_at` と `lock_version` は持たない。

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `business_date` | 業務日付 | date | 不可 | — | — |
| `item_id` | 商品 | bigint | 不可 | — | 複合 FK → items |
| `stock_location_id` | 保管場所 | bigint | 不可 | — | 複合 FK → stock_locations |
| `entry_type` | 種類 | string(20) | 不可 | — | CHECK `IN ('receive','return','nightly_count','loss','transfer_out','transfer_in','adjust','reversal')` |
| `quantity` | 数量 | decimal(12,3) | 不可 | — | 在庫単位。入はプラス、出はマイナス。CHECK `<> 0` |
| `unit_cost` | 単価 | decimal(14,4) | 不可 | — | 記録時点の在庫単位あたりの単価。仕入先が決まらない記録（在庫チェックの差・ロスなど）は通常の仕入先のマスタ単価。なければ、最後に単価を変えた有効な仕入先のもの、それもなければ 0 |
| `estimated` | 推定 | boolean | 不可 | false | — |
| `operation_id` | 操作ID | uuid | 不可 | — | 同じ操作で作った行をまとめる |
| `receipt_line_id` | 元: 検品の明細 | bigint | 可 | — | 複合 FK → receipt_lines |
| `inventory_count_line_id` | 元: 在庫チェックの明細 | bigint | 可 | — | 複合 FK → inventory_count_lines |
| `reason_code_id` | 理由 | bigint | 可 | — | 複合 FK → code_values（ロス理由・訂正理由・差異区分） |
| `reverses_entry_id` | 打ち消す元の記録 | bigint | 可 | — | 複合 FK → inventory_ledger_entries |
| `recorded_by_staff_id` | 記録した人 | bigint | 不可 | — | 複合 FK → staffs |
| `created_at` | 記録日時 | datetime(6) | 不可 | — | サーバー時刻 |

制約・インデックス:

- UNIQUE(`reverses_entry_id`) WHERE `reverses_entry_id IS NOT NULL`（1つの記録を2回打ち消さない）
- CHECK `entry_type <> 'receive' OR receipt_line_id IS NOT NULL`
- CHECK `entry_type <> 'nightly_count' OR inventory_count_line_id IS NOT NULL`
- CHECK `entry_type NOT IN ('loss','return','adjust','reversal') OR reason_code_id IS NOT NULL`
- CHECK `(entry_type = 'reversal') = (reverses_entry_id IS NOT NULL)`
- CHECK `entry_type NOT IN ('receive','transfer_in') OR quantity > 0`、CHECK `entry_type NOT IN ('loss','return','transfer_out') OR quantity < 0`
- UNIQUE(`receipt_line_id`, `entry_type`) WHERE `receipt_line_id IS NOT NULL AND entry_type = 'receive'`（同じ検品の明細から仕入を2回記録しない）
- UNIQUE(`inventory_count_line_id`) WHERE `inventory_count_line_id IS NOT NULL AND entry_type = 'nightly_count'`
- INDEX(`store_id`, `item_id`, `stock_location_id`, `business_date`)（在庫数の合計）
- INDEX(`store_id`, `business_date`)（日・月の集計）
- INDEX(`operation_id`)
- **UPDATE・DELETE を拒否するトリガー**（追記のみを DB で守る）

### 7.2 `audit_events`（操作の記録）

**追記のみ。** 台帳と同じくトリガーで UPDATE・DELETE を拒否する。

| カラム | 日本語名 | 型 | NULL | DEFAULT | 制約・説明 |
|---|---|---|---|---|---|
| `store_id` | 店舗 | bigint | 不可 | — | FK → stores |
| `event` | 操作 | string(50) | 不可 | — | 登録・変更・確定・取り消しなど |
| `subject_type`・`subject_id` | 対象の種類・ID | string(50)・bigint | 可 | — | 両方あるか両方ない（CHECK）。種類ごとに表が違うので外部キーはない |
| `business_date` | 伝票日付 | date | 可 | — | 伝票の操作だけに入る |
| `staff_id`・`login_staff_id`・`device_id` | 操作した人・ログインした人・端末 | bigint | 可 | — | 複合 FK → staffs・devices。初期データなど、人の操作でなければ NULL |
| `changed_values` | 変更の前後 | jsonb | 不可 | `{}` | `{ 項目: [前, 後] }`。パスワードなどの値は入れない |
| `created_at` | 入力日時 | datetime(6) | 不可 | — | サーバー時刻 |

- INDEX(`store_id`, `created_at`)、INDEX(`store_id`, `business_date`) WHERE `business_date IS NOT NULL`、INDEX(`subject_type`, `subject_id`)

---

## 8. 表を作る順番（Migration の順）

外部キーの参照先を先に作る。

```
1. stores
2. staffs
3. code_types → code_values
4. stock_locations, item_categories → items → stock_location_items
5. suppliers → supplier_items
6. inventory_counts → inventory_count_lines
7. purchase_orders → purchase_order_lines → purchase_order_allocations
8. receipts → receipt_lines
9. inventory_ledger_entries
10. devices → sessions
11. audit_events
```
