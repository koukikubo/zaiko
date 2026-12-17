---
description: Codex に別視点のレビュー（読み取り専用）を頼み、結果を検証して日本語でまとめる
argument-hint: "[対象: 空なら main との差分。例: 'backend/app/services' や 'CI の失敗ログ']"
allowed-tools: Bash(codex exec:*), Bash(git diff:*), Bash(git log:*), Read, Grep, Glob
---

Codex CLI に読み取り専用でレビューを頼む。対象: $ARGUMENTS（空なら `git diff main...HEAD`）

1. `<ここに対象を入れる>` を上の対象（空なら「git diff main...HEAD の差分」）に置き換えて実行する。Codex の進捗表示は捨て、最終回答だけ受け取る:

```bash
codex exec --sandbox read-only "AGENTS.md の『レビューの進め方』に従い、次の対象をレビューして。対象: <ここに対象を入れる>。指摘は重大な順に最大10件、各指摘は file:line・問題・理由・直す方向を各1行で。コードは書かない。" 2>/dev/null
```

2. Codex の指摘を**鵜呑みにしない**。各指摘の該当箇所だけを読んで確かめ、「確認済み／疑わしい／誤り」に分ける。
3. 確認済みの指摘を AGENTS.md の形式で日本語で示す。Claude 自身が見つけた追加の指摘があれば別に書く。
4. 実装コードは書かない（AGENTS.md の役割分担）。
