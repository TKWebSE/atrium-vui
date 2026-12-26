# 参考URL・参考事例

ATRIUM VUIの企画、UI、接続方式、技術選定に用いる公開資料。事例は実装・対応の保証ではない。引用元の内容・規約・ライセンスを採用前に確認する。

## 企画・UIの着想

| 追加日 | 出典 | 参考にする点 |
| --- | --- | --- |
| 2026-12-26 | [テツメモ（@tetumemo）のX投稿](https://x.com/tetumemo/status/2136416698408517830) | MuseによるAI秘書端末の着想。投稿本文の詳細は未確認。 |
| 2026-12-26 | [パウラちゃんねる：Museさん、アニオタたちの夢を全て実現させてしまうwww](https://www.paurach.com/2026122616709/) | Museの活用事例を紹介する記事。本文の詳細は未確認。 |

| 2026-12-26 | [@blackright0 のX投稿](https://x.com/blackright0/status/2136452638153589164) | AI生成UIに6つの公式デザインシステムを参照させ、デザイントークン、余白、文字階層、グリッド、アクセシビリティとレスポンシブを一貫した規則にする提案（共有された本文に基づく）。 |

## 公開されている技術事例

- [esp32-dot](https://github.com/rsms/esp32-dot) — ChatGPT Dotの物理インターフェース、PC/MCPブリッジ、待機アニメーション、音声入力。スピーカー未実装。
- [aiembodied](https://github.com/silarsis/aiembodied) — 音声付き常設GPTキャラクター（別途AI API利用）。
- [mobile-use-mcp](https://github.com/NeoAgentman/mobile-use-mcp) — Android実機のPC経由ADB操作。導入前にコードと操作範囲を確認。

## 公式デザインシステム（2026-12-26）

- [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/) — iPad先行の主軸候補。[iPadOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-ipados) / [Layout](https://developer.apple.com/design/human-interface-guidelines/layout) / [Typography](https://developer.apple.com/design/human-interface-guidelines/typography) / [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) / [Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- [Google Material Design 3](https://m3.material.io/) — Android・アダプティブレイアウト
- [Microsoft Fluent 2](https://fluent2.microsoft.design/) — Windows・設計トークン
- [IBM Carbon Design System](https://carbondesignsystem.com/) — グリッドと業務データ表示
- [Atlassian Design](https://atlassian.design/) — タスク管理、トークン、アクセシビリティ
- [Ant Design](https://ant.design/) — ダッシュボードの比較資料。実装ライブラリの採用は別途判断

一つの主軸を優先し、他体系のトークン・余白尺度を無秩序に混ぜない。画面生成前に具体的な設計仕様を決め、実装後に実端末・サイズ違い・アクセシビリティをレビューする。

## 公式技術資料

- [Dotsのコンピューター・アプリ連携](https://learn.chatgpt.com/docs/dots/computers-and-apps)
- [ChatGPTのカスタムMCP接続・対応プラン](https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt)
- [VOICEVOX Engine](https://github.com/VOICEVOX/voicevox_engine)
- [Notion API](https://developers.notion.com/reference/intro)
- [iPadアクセスガイド](https://support.apple.com/guide/ipad/lock-ipad-to-one-app-ipada16d1374/27/ipados/27)
- [Android Debug Bridge](https://developer.android.com/tools/adb)
