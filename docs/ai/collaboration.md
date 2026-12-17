# Claude Code と Codex の連携ガイド

目的：2つのAIを**同じルールで**動かし、**同じ調査を二度させない**ことで、トークンの消費を減らす。

## 1. しくみ（どのファイルが何をするか）

```
AGENTS.md  ──────────────┬─→ Codex が自動で読む（共通ルールの正本）
   ↑ @AGENTS.md で読み込む  │
CLAUDE.md（Claude だけの追記）─→ Claude Code が自動で読む
.claude/settings.json      … Claude が読まないファイル（秘密・ログ）と許可するコマンド
.claude/commands/codex-review.md … Claude から Codex にレビューを頼む `/codex-review`
docs/ai/handoff-template.md … 交代するときの引き継ぎメモの型
.ai/handoff.md（コミットしない）… 作業中の引き継ぎメモ。両方のAIが読む・書く
```

- ルールを変えるときは **AGENTS.md だけ**直す。CLAUDE.md に同じことを書かない（両方に書くと、Claude は毎回2倍読むことになる）。
- AGENTS.md・CLAUDE.md は**毎回の会話で全文が読み込まれる**。短く保つ（目安 5KB 以内）。詳しい話は `docs/` に置き、AGENTS.md からは場所だけ示す。

## 2. 分担（得意なことを任せる）

| 担当 | 任せること |
|---|---|
| 開発者本人 | バックエンドAPIの実装（学習目的）、最終判断 |
| Claude Code | 設計レビュー（業務ルール・整合性・認可）、サービスのアルゴリズム解説、要件定義書・決定記録の更新、PR レビュー |
| Codex | 機械的で範囲がはっきりした作業：CI 失敗ログの原因探し、RuboCop・Brakeman の指摘の整理、テスト観点の洗い出し、別視点のレビュー |

どちらも「実装コードを書かない」ルールは同じ（AGENTS.md）。

## 3. 初回の設定（自分の PC で1回だけ）

1. Codex CLI を入れてログインする。

```bash
npm install -g @openai/codex
```

```bash
codex login
```

2. リポジトリのルートで一度 `codex` を起動し、このフォルダを信頼する（AGENTS.md が読み込まれる）。
3. Claude Code をこのリポジトリで起動し、`/codex-review` が候補に出ることを確かめる。

### （任意）MCP でつなぐ

`/codex-review` は `codex exec` を呼ぶだけなので、追加設定はいらない。会話の中で Claude から Codex を道具として何度も呼びたいときだけ、MCP（AIが外部の道具を呼ぶための共通の口）でつなぐ。

```bash
claude mcp add codex -- codex mcp-server
```

逆向き（Codex から Claude を呼ぶ）は `~/.codex/config.toml` に書く。

```toml
[mcp_servers.claude]
command = "claude"
args = ["mcp", "serve"]
```

注意：MCP の道具の説明は毎回の会話に読み込まれるので、つなぐだけで少しトークンを使う。**両方向を同時につなぐと、AI同士が呼び合って消費が増えやすい**。使うなら片方向だけにする。

## 4. ふだんの流れ

```
本人が実装 ─→ Claude: /codex-review ─→ Codex が一次レビュー（読み取り専用）
                         │
                         └→ Claude が指摘を検証・解説 ─→ 本人が直す
```

- CI が落ちたとき：Codex に「CI のログから原因を3行で」と頼む（`codex exec --sandbox read-only "..."`）。
- 作業を途中で他方に渡すとき：`docs/ai/handoff-template.md` を `.ai/handoff.md` にコピーして埋める。受け取った側は最初にそれを読む。

## 5. トークンを減らすコツ

| やること | 効果 |
|---|---|
| ルールは AGENTS.md に一本化 | 同じ指示を二重に読まない |
| 要件定義書（80KB）は節単位で読む（AGENTS.md の表） | 1回の調査で数万トークンの差 |
| 引き継ぎメモで「分かったこと」を渡す | 交代後の再調査をなくす |
| Codex には `codex exec` で最終回答だけ返させる | Claude 側に途中経過が入らない |
| 指摘件数・行数に上限をつけて頼む | 長い出力を防ぐ |
| 会話が長くなったら区切る（Claude は `/compact` か `/clear`、Codex は新しいセッション） | 古い文脈を毎回読み直さない |
| 秘密・ログ・`vendor` を読ませない（`.claude/settings.json`） | 無駄読みと漏えいの両方を防ぐ |
