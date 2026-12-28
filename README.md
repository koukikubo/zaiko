# 飲食店向け在庫・発注管理システム

## 開発背景

飲食店では、食材の在庫確認や発注管理を
紙ベースで行うことが多い。

通常の発注だけでなく、GW・お盆・年末年始など、
仕入先の休業に合わせた変則発注も発生する。

また、スタッフが新しいポジションを担当する際、
過去の在庫数や発注判断を把握しにくく、
先輩スタッフの経験に依存する課題がある。

## 解決したい課題

1. ポジション別の在庫確認を効率化する
2. 在庫数量と食材の状態を毎日記録する
3. 廃棄・破損等のロスを可視化する
4. 過去の繁忙期の発注・在庫実績を参照する
5. 発注案を責任者が承認できるようにする
6. 発注数と実際の納品数の差を把握する
7. 棚卸表を出力し、実在庫との差を分析する

## システムの基本方針

- POSレジとの連携を必須としない
- 食材の在庫と状態は日次で確認する
- ポジション別に担当責任を持つ
- 発注案は承認後に発注する
- 在庫・発注・納品・承認の履歴を保持する
- Coletteとは独立して動き、APIで連携する（予約・日計を受け取る）

## 技術構成

### Backend
- Ruby 3.4
- Ruby on Rails 8.1 (API mode)
- PostgreSQL 17
- RSpec

### Infrastructure
- Docker
- Docker Compose

### Frontend（後日開発）
- Webアプリ（PC中心・レスポンシブ）
- Next.js / React / TypeScript
- Tailwind CSS / shadcn/ui（Colette と同じ構成）

## 開発環境（Docker）

すべて Docker の中で動かす。手元に Ruby・PostgreSQL を入れる必要はない。

1. 環境変数のファイルを作る（`.env` はコミットしない）

   ```bash
   cp .env.example .env
   ```

2. イメージを作る（Gemfile を変えたときも作り直す）

   ```bash
   docker compose build
   ```

3. 初回だけ DB を作る（開発用とテスト用の両方ができる。`docker compose down -v` で DB を消したあとも同じ）

   ```bash
   docker compose run --rm app bin/rails db:prepare
   ```

   店舗と最初の管理者（初期データ）は、`.env` に `SEED_MANAGER_PASSWORD` を書いてから入れる（何度実行してもよい）。

   ```bash
   docker compose run --rm app bin/rails db:seed
   ```

4. 起動する（画面が http://localhost:3001 、API が http://localhost:3000 で動く）

   ```bash
   docker compose up
   ```

5. テストと検査

   ```bash
   docker compose run --rm app bundle exec rspec
   ```

   ```bash
   docker compose run --rm app bin/rubocop
   ```

   ```bash
   docker compose run --rm app bin/brakeman --no-pager
   ```

   ```bash
   docker compose run --rm app bin/bundler-audit check --update
   ```

6. Migration

   ```bash
   docker compose run --rm app bin/rails db:migrate
   ```

   スキーマは `backend/db/structure.sql` に書き出される（CHECK 制約・トリガーを残すため）。

- PostgreSQL のバージョンを 18 から 17 に変えた。以前の DB のデータが残っていると起動できないので、一度だけ `docker compose down -v` で開発用の DB を消してから起動する（開発用のデータも消える）。
- この PC・環境だけの設定は `compose.override.yml` に書く（コミットしない）。

### GitHub Codespaces で開く

自分の PC に Docker がなくても、ブラウザか VS Code から同じ環境で作業できる。

1. GitHub のリポジトリの画面で **Code → Codespaces → Create codespace on main** を押す（VS Code で開くときは、拡張機能「GitHub Codespaces」を入れて、コマンドパレットの「Codespaces: Connect to Codespace」から）
2. 起動したら、ターミナルで上の 1〜5 と同じコマンドを使う（GitHub の標準の環境に Docker が入っている。`.env` は初回に `cp .env.example .env` で作る）
3. `docker compose up` のあと、「ポート」タブの 3000 から API を開ける

- 転送したポートは、既定で自分だけが開ける。**公開（Public）に変えない。**
- 使い終わったら Codespace を**削除せずに停止**する（30分操作がないと自動で止まる）。次に開くときは止めたところから再開でき、イメージ・gem・DB も残る。無料の範囲を超えないよう、GitHub の支払いの上限は 0 円のままにしておく。

## 開発ルール

1. 要件定義・詳細設計を確認してから実装する
2. 先に失敗するテストを作成する（TDD）
3. テストを通すための最小限の実装を行う
4. リファクタリング後に再テストする
5. 仕様追加・変更はIssueで管理する
6. バックエンドのコードは手動で確認する
7. テスト成功後にコミット・プッシュする
8. mainへの統合はレビュー後に行う

## ドキュメント

- docs/requirements : 要件定義
- docs/design       : 詳細設計
- docs/decisions    : 設計判断・変更履歴

## 開発状況

現在はバックエンド開発の準備段階です。
