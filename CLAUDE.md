# ZAIKO（Claude Code 用）

共通ルールは AGENTS.md（Codex と共有）にまとめている。ここには Claude Code だけの指示を書く。

@AGENTS.md

## Claude Code だけの指示

- 機械的な作業（CI ログの原因探し、RuboCop 指摘の整理、テスト観点の洗い出し、別視点のレビュー）は、
  `/codex-review` などで Codex に任せ、Claude は結果の確認と解説に集中してよい。
- サブエージェントは、ユーザーが求めたときだけ使う（起動のたびに文脈を読み直すため高くつく）。
