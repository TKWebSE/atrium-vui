# 参考URL・参考事例

ATRIUM VUIの企画、UI、接続方式、技術選定に用いる公開資料。事例は実装・対応の保証ではない。引用元の内容・規約・ライセンスを採用前に確認する。

## 企画・UIの着想

| 追加日 | 出典 | 参考にする点 |
| --- | --- | --- |
| 2026-12-26 | [古いスマホをMuseの常設キャラクター秘書端末に再利用した事例（@tetumemo）](https://x.com/tetumemo/status/2136416698408517830) | 本文確認済み。天気・予定・TODO・ニュース・音声会話を表示し、家電操作も行うと紹介。 |
| 2026-12-26 | [パウラちゃんねる：Museさん、アニオタたちの夢を全て実現させてしまうwww](https://www.paurach.com/2026122616709/) | Museの活用事例を紹介する記事。本文の詳細は未確認。 |

| 2026-12-26 | [6社の公式デザインシステムでAI生成UIの一貫性を高める（@blackright0）](https://x.com/blackright0/status/2136452638153589164) | AI生成UIに6つの公式デザインシステムを参照させ、デザイントークン、余白、文字階層、グリッド、アクセシビリティとレスポンシブを一貫した規則にする提案（共有された本文に基づく）。 |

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

## 音声対話・待ち時間の演出（2026-12-26）

- [音声AIの返答待ちを段階的な相づちで埋める設計事例（@tetumemo）](https://x.com/tetumemo/status/2136450647210012978) — iPhone上の対話型AI事例と、返答待ちを段階的な相づちで埋める設計の紹介（本人共有本文に基づく）。
- [iPhone内で動く音声対話型キャラクターの実演（@viva_tweet_x）](https://x.com/viva_tweet_x/status/2135509495522664849/video/1) — 紹介投稿が参照している作成事例の映像。
- 応用候補：短い相づちを事前に合成・キャッシュし、受け止め／処理中／待機の状態に応じて選ぶ。即答できる演出と、実際に回答生成が完了するまでの待ち時間を分離する。発話の重複や騒がしさを防ぎ、割り込み・停止・無音設定を用意する。
- 投稿で提示された各待機時間・分類方式は設計案の例であり、ATRIUM VUIの実測値や保証ではない。実装後は発話開始遅延、割り込み、重複、誤検知、本人による体感評価を分けて検証する。
