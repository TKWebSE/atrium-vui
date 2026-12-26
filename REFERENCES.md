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

## 住んでいるように感じるキャラクター・3D操作演出（2026-12-26）

- [ESP32のMuse秘書端末で、時刻・生活モーションの組み合わせにより「住んでる感」を作る事例（@Koki_vr）](https://x.com/Koki_vr/status/2136750855672230347) — 本人共有の投稿本文によると、当初の待機・聞き取り・発話の3動作を生活動作37種類・書き出し99本へ展開し、表情8種類、瞬き、口パク、昼夜の照明、日付・時刻・予定・天気と小物を組み合わせた。投稿者は730日分の流れに重複がないことを検証、ESP32容量制約に対しスマホからクリップ差し替え、PC保管、Quest 3でのインタラクションまで実装したと報告。数値や動作は投稿者報告であり、本プロジェクトでの独立検証・実装は未実施。
- 応用：単なる待機ループではなく、部屋の時刻・状態・生活行動を持つ状態機械。短い独立モーション（読書、移動、手振り、くつろぐ等）、表情、照明、小物の組合せを制御し、会話や操作依頼を中断・再開できるようにする。再生の重複を抑え、現実の作業・予定変更や実際に完了した操作と見せかけの生活演出を区別。端末の容量・電力に合わせて素材管理する。iPad優先、ESP32/VRは将来の候補。
- [Three.jsで物理ボタンの押し込み感を表現した立体的なUI部品（@yu1dot）](https://x.com/yu1dot/status/2136658269804302588) — 投稿本文・映像画面を確認。メニュー・並べ替え・十字キー・カウンター・A/B切替・カルーセルの立体形状と影を操作フィードバックの参考にする。キャラがUIを操作する視覚表現への応用候補。
- [シャオビガの全身ダンスを描いたAIショート動画（@ababadeeeee）](https://x.com/ababadeeeee/status/2136753145716125998) — 投稿と動画の画面を確認、ふわふわの素材感・表情・独立した本体動作を目標にする。Dolaの透かしあり。再利用・模倣や同サービス採用はせず、本人提供のキャラ設定をもとに独自の動きと造形を検討する。

## 同じ3Dアバターを複数場面・操作で再利用する制作手順（2026-12-26）

- [AIキャラクターの一貫性を保つ設定資料の9項目（@ObsidianOtaku）](https://x.com/ObsidianOtaku/status/2136714901225943237) — 頭身、シルエット、表情、手の動き、口形、色指定、顔の角度、視線、目の差分を先に定義する。
- [CodexとBlenderで6方向の設定画から安定した3Dアバターを作り、別の場面や演技に出演させる事例（@UT_Codex）](https://x.com/UT_Codex/status/2136675848187195394) — 本人が「これ！」と指定し、VUIのイメージにも近いと説明。記事本文確認。複数方向・表情の原画を揃え、Blenderをコードで繰り返し操作・比較する、キャラモデルと舞台・演技を独立して再利用する方式。作者の実績は本人PCで未検証。
- ATRIUM VUIへの適用：固定の3Dキャラ（モデル・表情・ボーン）／部屋（背景・家具・時刻の照明）／演技（待機・生活・相づち・操作モーション・音声）／実データ操作（Notion等）を別に管理し、画面内キャラの操作演出が実データの成功・失敗・待機状態を正しく表すようにする。六方向比較・本人の造形確認を先に行い、iPadでGLBや必要なアニメーションを軽量表示できるか実測。動画生成AIを必須としない。詳細は[LifeOSのキャラクター設定・3Dモデル制作の知識](https://github.com/TKWebSE/life-os/blob/daily/2026-12-26/30_Knowledge/AI%E3%82%AD%E3%83%A3%E3%83%A9%E3%82%AF%E3%82%BF%E3%83%BC%E8%A8%AD%E5%AE%9A%E3%83%BB%E5%86%8D%E5%88%A9%E7%94%A8%E5%8F%AF%E8%83%BD%E3%81%AA3D%E3%83%A2%E3%83%87%E3%83%AB%E5%88%B6%E4%BD%9C.md)を参照。

- [Opus 5.6とBlenderでアニメ調3Dアバター「ミオ」を制作し、表情34種類・髪と衣装の揺れ・音声連動の口パクを実演した事例（@8co28）](https://x.com/8co28/status/2136282721236521256) — 本人が重要と指定（2026-12-26）。投稿と冒頭映像の表情を確認。同一モデルの自然な表情、滑らかな独立動作、口パクと会話の一貫性、可愛さの品質目標として参照。34種類は投稿者報告であり、必須の初期数ではなく、基本表情・口形から段階的に増やす。制作過程・全機能の再現は未検証。

- [AIの処理待ちを楽しくする「考え中」アニメーション42種類の事例（@okapi_fukugyo）](https://x.com/okapi_fukugyo/status/2136229007171711323) — 投稿本文確認。軌道、階段、スキャン、チェックリストなど多彩な表示例。実際の処理状態と同期し、終了時間や進捗を捏造しないことを条件に、ATRIUM VUIの相づち・考え中・実行中の視覚フィードバックの着想として扱う。初期42種を必須としない。

## Vmoyou — Unreal Engine製VRMフォトリアル配信ソフト

- [作者の正式版・体験版公開案内](https://x.com/yumetengu26/status/2136515728375488547)／[BOOTH製品ページ](https://yumetengu.booth.pm/items/9422044)（2026-12-26本人共有）。VRMアバター＋独立した3Dステージ、照明と質感の参考。作者は神社など専用ステージを内蔵と説明。iPad対応・制御API・価格・商用条件は未確認。VUIへの導入や購入は未決定。

## AIによるVTuber 3Dモデル・ボーン実装と反復微調整

- [妹尾トマリの3Dモデル制作事例（@rotejin）](https://x.com/rotejin/status/2136673366035796151)（本人共有、2026-12-26）。作者による3方式の比較、顔や髪の修正、骨格で動作可能にした後の微調整の参考。実装詳細や完成品質は未検証。ATRIUMでは独立した骨格、部品位置、表情の整合を視点別に反復確認する。
