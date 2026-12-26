# ZAIKO API 一覧（第1段）

URL はすべて `/api/v1` から始まる。共通の決まりは [共通方針](./architecture-policies.md) 6章、エラーの形は7章。
ログイン・端末の API は [実装ガイド](./implementation-guide-phase1.md) Step 12。項目の意味は [テーブル定義書](./tables-phase1.md)。

- 「だれが」の **全員** はログイン中の人、**入力担当** は PIN で選ばれている人、**管理者** は入力担当が管理者のとき。
- `★` は `lock_version` が必須。なければ 422、古ければ 409 `stale_object`。読み込み直してもらう。
- 一覧は100件ずつ。`?page=2` で続きを読む。続きがあれば `next_page` に番号が入る。
- 数量・金額は文字列（`"2.5"`）。単位の決まりより小数の桁が多い数は 422。
- 入力の誤りは、どれも `error.code` が `validation_failed` で、項目ごとの種類（`too_many_decimals` など）は `error.details[].code` に入る。

## マスタ

どれも `GET /xxx`・`GET /xxx/:id`（全員）、`POST /xxx`・`PATCH /xxx/:id`（管理者）。削除はなく、`active: false` で無効にする。
一覧は有効なものだけを返す。無効のものも見るときは `?include_inactive=true`。

| URL | 要件 | 版 | 補足 |
|---|---|---|---|
| `/store` | FR-23 | ★ | ログイン中の店舗だけ。`GET` と `PATCH` のみ |
| `/staffs` | FR-01 | ★ | 一覧も管理者だけ。役割などは下の操作で変える |
| `/code_types`、`/code_types/:id/code_values` | FR-19 | — | 選択肢のコードは自動で振る |
| `/stock_locations` | FR-05 | — | |
| `/item_categories` | FR-02 | — | 階層は親から決まる |
| `/items` | FR-02 | ★ | `?q=` で、よみがなの先頭か名前の一部を探す。在庫単位は、使った後は変えられない |
| `/stock_location_items` | FR-02・FR-06 | ★ | `?item_id=`・`?stock_location_id=` で絞る。商品と場所の組は変えられない |
| `/suppliers` | FR-03 | ★ | |
| `/supplier_items` | FR-04 | ★ | `?item_id=`・`?supplier_id=` で絞る。商品と仕入先の組は変えられない |

| マスタの操作（管理者） | 内容 |
|---|---|
| `POST /supplier_items/:id/make_primary` ★ | 商品の通常の仕入先を、これに切り替える |
| `POST /staffs/:id/change_role` ★ | 役割を変える（`role`）。自分自身はできない |
| `POST /staffs/:id/reset_password` ★ | パスワードを決め直し、ロックを外す（`password`） |
| `POST /staffs/:id/deactivate`・`/reactivate` ★ | 無効にする・有効に戻す |

## 毎日の流れ

| URL | だれが | 内容 |
|---|---|---|
| `GET /inventory_counts` | 全員 | 今日の在庫チェック（保管場所ごとの進み具合） |
| `POST /inventory_counts` | 入力担当 | 始める（`stock_location_id`）。仕分けが済んでいない納品があれば 422 `precondition_failed` |
| `GET /inventory_counts/:id` | 全員 | 明細つき |
| `PATCH /inventory_counts/:id` ★ | 入力担当 | 途中保存。`lines: [{ id, counted_quantity }]`。空は「数えていない」 |
| `POST /inventory_counts/:id/confirm` ★ | 入力担当 | 確定し、差を台帳に記録する |
| `GET /purchase_order_proposal` | 全員 | 今夜の発注案（すでに発注した分は差し引く）。`items_without_supplier` は通常の仕入先がない商品 |
| `POST /purchase_orders` | 入力担当 | 発注を保存する。`lines: [{ supplier_item_id, quantity, unit_price, allocations: [{ stock_location_item_id, planned_quantity }] }]`。同じ仕入先へ追加で送るときは、今夜すでに出した発注書の ID を `known_order_ids: [1, 2]` に入れる。入っていない発注書があれば 409 |
| `GET /purchase_orders`・`/:id` | 全員 | `?status=issued` などで絞る |
| `GET /purchase_orders/:id/sheet` | 全員 | FAX で送る発注書（PDF）。取り消したものは 409 |
| `POST /purchase_orders/:id/cancel` | 入力担当 | 取り消す。取り消した人と日時（`cancelled_by`・`cancelled_at`）が残る。仕分けを始めた後は 409 |
| `GET /sorting_sheet?delivery_date=2026-12-16` | 全員 | 仕分け表。保管場所ごとの振り分け予定。`/sorting_sheet.pdf` なら印刷用の PDF |
| `GET /receipts/pending` | 全員 | 仕分けが済んでいない納品 |
| `POST /receipts` | 入力担当 | 仕分け画面を開く（`purchase_order_id`） |
| `POST /receipts/off_order` | 入力担当 | 発注外の納品を作る（`supplier_id`、`idempotency_key` は画面が作る UUID、`lines: [{ supplier_item_id, stock_location_item_id, received_quantity, unit_price }]`）。在庫に入るのは仕分完了のとき |
| `POST /receipts/:id/replace_lines` ★ | 入力担当 | 発注外の納品の明細をまるごと入れ替える。やめるときは、数を 0 にして仕分完了する |
| `GET /receipts/:id` | 全員 | 明細つき |
| `GET /receipts/:id/shortage` | 全員 | 不足のときの、場所ごとの数の案（`supplier_item_id`、`received_quantity` は届いた合計） |
| `PATCH /receipts/:id` ★ | 入力担当 | 途中保存。`lines: [{ id, received_quantity, diff_code_id, unit_price }]`。予定と違えば理由が必須 |
| `POST /receipts/:id/complete` ★ | 入力担当 | 仕分完了。仕入を台帳に記録する |
| `GET /proof_list?from=2026-12-01&to=2026-12-31` | 管理者 | 伝票プルーフリスト。31日分まで。`basis=business_date`（伝票日付）か `entered_on`（入力日付）、`history=true` で修正履歴を含める。`/proof_list.pdf`・`.csv` で出力 |
| `GET /stocks` | 全員 | 在庫照会。今の数・定数との過不足（`difference`。足りなければマイナス）・最後に数えた日時。`?item_id=`・`?stock_location_id=`・`?q=` で絞る |
| `GET /inventory_ledger_entries` | 全員 | 受払台帳。`?item_id=`・`?stock_location_id=`・`?business_date=`・`?entry_type=loss` などで絞る |
| `POST /inventory_ledger_entries/record_loss` | 入力担当 | ロスを登録する（`stock_location_item_id`、`quantity` は減った数、`reason_code_id`、`operation_id` は画面が作る UUID）。確かめることがあれば 422 `confirmation_required`（下の表） |
| `POST /inventory_ledger_entries/:id/correct` | 管理者 | 訂正する（`correct_quantity`、`reason_code_id`）。同じ行は1回だけ |

`unit_price` は、マスタの単価が 0 のときだけ使い、マスタにも反映する。確定・仕分完了・取り消し・ロス登録の二度押しは、エラーにせず同じ結果を返す。

| ロス登録で確かめること（`error.details[].code`） | 画面での聞き方 |
|---|---|
| `exceeds_stock` | 帳簿の在庫（`stock_quantity`）より多い。数はまちがいないか |
| `already_counted` | 今日の在庫チェックで数え終わっている。数えた後に出たロスか（数える前のロスなら、もう帳簿に入っている） |

よければ、`acknowledged: ["exceeds_stock"]` のように確かめた項目を足して、同じ `operation_id` で送り直す。
