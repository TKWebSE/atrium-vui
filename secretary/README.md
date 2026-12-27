# ATRIUM VUI / M0

余っているAndroid・iPadを置き型AI秘書の表示端末として再利用するための独立したWeb表示試作。Windowsデスクトップペット本体の実装は置き換えない。個人データ・認証情報・キャラクター原画はリポジトリに含めない。

## 起動

Node.js 24（Viteの要件を満たすもの）とnpmが必要。

```sh
cd secretary
npm ci
npm test
npm run build
npm run dev
```

PC上のブラウザでコンソールに表示されたURLを開く。既定はループバックのみ。別端末での配信は未実装。実データを含むLAN配信は、認証・HTTPS・接続元制限・機器の明示許可・失効手段を実装してから行う。開発サーバーを外部公開しない。

## M0で確認する内容

- 日時、予定、AIタスクのサンプル表示（実サービス取得と区別）。
- メール / Notion / 待機 / 予定通知の演出画面切り替え。模擬カンバンに状態変更操作を用意（手動JSONは閲覧専用）。実際のメールを取得する機能ではない。
- ローカル画像と自己完結GLB v2（20MBまで）の読み込み。GLBが選択されるまで3Dライブラリを遅延読み込み。GLB内の収録アニメーションを再生し、名前が一致する `Idle`、`ReadMail`、`Work`、`Talk` へ切り替え。未収録のシーンは静止表示、外観・動作を勝手に捏造しない。2D画像は簡単な表示演出のみでLive2Dではない。
- 本人が選択した JSON の手動取込（1MB・最大100件/種別、実タスクの保存/同期なし）、端末内日本語音声合成、停止、音量、時刻読み上げ（初回ボタン操作が必須、タブを開いたまま・端末がスリープしない場合のみ。未対応端末はエラー表示、クラウド音声へのフォールバックなし）。音声権限や再生は端末依存。
- 外部モデル参照を含むGLBを拒否、CSPで外部通信・スクリプト/埋込みを制限。画像も端末内のみ。認証や自動操作はまだない。

JSON例（すべて模擬データ）:

```json
{"events":[{"time":"09:00","title":"予定の確認"}],"tasks":[{"agent":"AI A","title":"試作","status":"進行中"}]}
```

## 次の構成

1. 既存のNotion正本とGoogle Calendarから許可された最小項目をPCのローカル仲介アプリが取得。APIトークンはPC管理。表示端末にはトークンを渡さない。時刻や状態が古ければ明示。
2. GPT/Dotは既存の接続や明示許可された仕組みで、通知文章と演出指示を作成。別のOpenAI従量課金APIを初版の必須要件にしない。独自MCP接続は個人Plusにおける対応可否を別途確認。非公開APIやセッション窃取なし。
3. 仲介アプリが固定ループバックの公式VOICEVOX Engineへ `/audio_query` → `/synthesis` を送り、選択話者のWAVを取得。音声とタイミング情報のみ正規の認証済み経路で端末へ配信。指示の重複防止・停止・ミュート・タイムアウト・話者クレジット。音声合成はGPT APIを必要としない。
4. 本人承認済みの実3Dモデル、骨格、表情用モーフターゲットを利用。最初は動作クリップを組み合わせ、それを拡張してAIのJSON演出指示（場面、視線、表情、ジェスチャー、姿勢、速度、タイミング、発話）で同じ素材から様々な動作を生成。複数部位の重ね合わせと補間、関節/動作時間の上限・許可リスト・検証、異常時はIdleへ戻す。任意JavaScriptやシェルコマンドを演出から実行しない。口パクの同期は音素時間やWAV振幅に基づく。毎回の映像生成は不要。
5. Androidの画面操作（ADB）を別工程に分離。本人が選んだ専用実機・USB許可後、まず対象端末名/画面取得だけを確認。操作は許可リスト、画面検証、明示停止、設定変更・外部送信等は別確認。iPadは置き型表示端末を優先し、iPadOSの他アプリ操作は保証しない。PCがオフの場合の自動連携は別途検討。

## 参考実装・仕様
- https://github.com/rsms/esp32-dot — 実際の物理Dot端末（MCPブリッジ必要、スピーカー未対応）
- https://github.com/silarsis/aiembodied — 音声付きの常設GPTマスコット（別API課金は採用しない）
- https://github.com/NeoAgentman/mobile-use-mcp — AndroidのADB経由操作、第三者実装は使用前にコード・ライセンス・対象端末を確認
- https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt — カスタムMCP対応プラン
- https://github.com/VOICEVOX/voicevox_engine
- https://modelviewer.dev/
- https://developer.android.com/tools/adb
- https://support.apple.com/guide/ipad/lock-ipad-to-one-app-ipada16d1374/27/ipados/27

## 検証・制限
Node単体テスト5件、Viteビルド成功。Chromiumヘッドレス1024×768・768×1024・390×844でレイアウト、模擬カンバン操作、シーン切替、JSON正常/異常、音声有効化制御、内蔵アニメーション1件のGLB読込を確認。観測された外部リクエストなし。M0であり、実端末上のWebGL、読み上げ、Notion・VOICEVOX連携、実キャラクターの外観・口パク、Android操作は未検証/未実装。依存ライブラリはロック済み。実機確認・ライセンス確認を追加してから実用品にする。

## UI design system
[DESIGN.md](DESIGN.md) にiPad先行のデザイントークンと受入条件を記録。ブラウザ検証はビルド後ローカル配信を開始し、Python Playwrightで tests/browser_smoke.py --url http://127.0.0.1:8770/ を実行（任意で --chromium 指定）。

## VUI room view (main) — specification correction
The primary entry is now `index.html`, a single room scene with character asset, in-world email / Notion / calendar objects, dialogue overlay and microphone status affordance. Dashboard is `debug.html` for data/GLB testing only. Selecting an object triggers a placeholder point/reach cue and reveals the contextual view; the mock Notion card moves to In Progress and appears on Today's memo. These are visual interaction demonstrations, not actual Notion or calendar writes. The current 2D actor (user-selected, never bundled) is only a temporary visual reference; actual limb animation and proper 3D/Live2D assets are next. Voice recognition and VOICEVOX not connected; microphone button never claims recording, text/tap demo only. Acknowledgement text can be toggled; actual pre-rendered voice acknowledgements not yet implemented. The room view has no network requests or credential storage.

### M0.1の操作演出
- 独自の仮SVGキャラ（正式な星ぐがのモデルではない）の腕・手の軌道でアイコンへのタップと、模擬カンバン内のカードの持ち運びを演出。状態更新は端末内の模擬Notionアダプタの成功後だけ。個人素材・ネットワーク・実データ更新なし。
- マイクボタンは模擬受付ON/OFFで、録音・音声認識は行わない。テスト発話は設定から選択。設定の長い応答待ち（6秒）で0.3/1/2.5/4.5秒の相づちテキストを確認できる（実AIの応答速度ではない）。模擬VOICEVOXは字幕だけ、ミュート/相づちOFF/操作中止に対応。音声の実生成・再生は未実装。
- 正式キャラクターの3Dボーン、口パク、VOICEVOX実音声、端末実機（iPad/Safari）、認証・Notion実データの動作は未検証。

## M0.2 WIP：壁紙／常駐キャラ（優先度引下げにつき保留）

同一の部屋表示を利用する試作を下書き中。通常のiPad用 `index.html` を保持し、`?mode=wallpaper` では部屋・時計・サンプル予定を背景用に表示、`?mode=overlay` は透過背景・小さなキャラのみの表示。壁紙/常駐表示は個人情報を持たず、マイクOFF、操作/録音/実データ更新なし。明示停止と非表示時の停止を分離し、ページの表示復帰でも明示停止を解除しない。

- Windows壁紙：ビルド後にループバック限定のWeb配信を行い、[Lively Wallpaper](https://github.com/lively-community/lively/wiki/Web-Player)で `http://127.0.0.1:<port>/?mode=wallpaper` をWeb壁紙に設定する方向。Lively側でも停止・フルスクリーン時停止を設定する。Lively実機未検証。
- Windows常駐：`desktop/` に同じビルドを読むElectron透過ウィンドウの初期コード。クリック・キーボードを奪わず、表示/非表示・停止・左右下配置・終了はトレイ操作。権限要求、外部通信、外部遷移の拒否を意図した設計。Electron依存ロック未作成、インストール/起動未検証。WPF/軽量方式との性能比較は次工程。
- Android：全画面のWeb表示、[WallpaperService](https://developer.android.com/reference/android/service/wallpaper/WallpaperService)（ライブ壁紙）、[SYSTEM_ALERT_WINDOW](https://developer.android.com/reference/android/Manifest.permission#SYSTEM_ALERT_WINDOW)（常駐オーバーレイ）の3方式を比較予定。本人の明示許可・停止、バックグラウンドマイク禁止、[foreground service制限](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start)を遵守。Androidネイティブ実装未着手、SDK/端末ビルド未検証。
- iPad：従来通り全画面モード。任意の動く壁紙/他アプリ上の常駐は保証しない。

2026-12-27の本人優先度変更により一時停止。Node単体11/11・構文確認・diffチェック合格、Vite再ビルド・ブラウザ・Windows/Android/iPad実機は未検証。次回は依存の整合・ビルド・ブラウザ回帰・Windows実機の順に確認。

## M0.3：Windows 常駐キャラを先行（12/27）
保全した M0.2 の壁紙／Electron 試作を維持。優先順位を変更し、追加インストール不要の Windows PowerShell 5.1 + WPF による静止画常駐表示を `windows-pet/` に追加。正式な既存星ぐがちゃんの待機PNGは本人専用パッケージにだけ同梱し、公開リポジトリへコミットしない。クリック透過、非アクティブ、トレイから非表示/表示、四隅配置、画面切替、最前面解除、終了。明示起動以外は何も開始しない。ネットワーク・録音なし。自動起動登録、壁紙変更、インストールは行わない。実機負荷・混在DPI・常駐表示の使用感は未確認。iPad/Androidの仕様や3D/実音声/Notionの未検証項目は前節どおり。


## M0.4：正式既存ペットの待機アニメーション
本人が静止版をWindowsで起動し実表示を確認、動作希望により、既存ChatGPTペットの所有v2アトラスから6コマの待機行をそのまま再生する機能を追加。画像は公開Gitへ入れず本人限定キットだけ。非表示・停止・終了時はDispatcherTimer停止。トレイでAnimate idle切替、静止モードも選択可。実Windowsの非表示検証で6コマの相違、進行・折返し、タイマー停止、クリック透過を確認。可視アニメの使用感、CPU/RAM等は未検証。3D、音声、実操作は続編。


## M0.5：Notionを開く演出
正式所有ペットの既存手振り4コマと独立Nカードを使い、右羽の位置からカードを持ち上げ→差し出し→模擬Notionパネルを開く約1.82秒の動作。字幕「ノーションっ！」、音声未接続、実データ未接続。トレイのPreviewは演出のみ。Open Notion (browser)を本人が選んだ場合のみ固定https://www.notion.so/ を既定ブラウザへ、-NoLaunch時は禁止。非表示/終了中止はブラウザ発火せず、待機アニメも停止。実Windows非表示NoLaunch・各段階のWPFオフスクリーン画像で確認し、文字切れを修正。可視操作は本人未確認。正式キャラクター画像は本人限定キットのみ、公開Gitなし。3D、VOICEVOX、音声指示、Notion APIは未実装。
