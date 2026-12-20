---
name: feature-video
description: 機能を、機能説明動画（フラットなモック画面に動きとナレーションを付けた mp4）にする。機能名・ブランチ・PR のどれかを受け取り、コードから画面の文言・状態・条件を読み取ってモックを作り、AivisSpeech で読み上げ、HyperFrames で書き出して Google Drive に置く。未リリースの機能にも使える。「機能説明動画」「機能紹介の動画」「この機能を動画にして」「この PR を動画にして」「スライド動画」「ナレーション付きの動画」などで使う。
---

# 機能説明動画を作る

実装済みの機能を、フラットなモック画面を並べ、動きとナレーションを付けた 1 本の mp4 にする。実画面のスクショは使わず、レイアウトを簡略化したモックを HTML で描く。ただし文言・ボタン名・ステータス名は実装から写し、本番とずれないようにする。

受け取るのは、次のどれか。

- 機能名（すでにデフォルトブランチに入っている機能）
- ブランチ名・PR 番号（まだリリースしていない機能も含む）

「今週出た機能を動画にして」のように期間を渡されたときは、先にその期間にマージされた PR から機能の一覧を作ってユーザーに選んでもらい、選ばれた機能ごとにこのスキルを回す。

以下、このスキルのフォルダ（この SKILL.md があるフォルダ。例: `~/.claude/skills/feature-video`）を `$SKILL` と書く。コマンドを渡すときは実際のパスに置き換える。

## 前提

| 依存 | 使う工程 |
| --- | --- |
| AivisSpeech（アプリ） | ナレーションの音声。起動しておく |
| ffmpeg / ffprobe | 音声と静止画の組み立て。HyperFrames も使う |
| Google Chrome | シーンを PNG に撮る（`render.sh`）。場所が違えば `CHROME` で指定する |
| Node.js 22 以上 | HyperFrames（`npx` で取ってくる。描画用の Chrome は HyperFrames が管理する） |
| ネットワーク | 書き出しのときに GSAP を jsDelivr から読む |
| Google Drive の MCP | Drive に置く（任意） |

コマンドは対象リポジトリのルートで実行する。作業フォルダは `feature-videos/<機能のスラッグ>/` とする。`feature-videos/` はコミットしないので、.gitignore に入っていなければ `.git/info/exclude` に足す（足す前にユーザーに伝える）。中身は次のとおり。

| ファイル | 中身 |
| --- | --- |
| `scenes.html` | モック画面。1 シーン = `<section class="scene" id="sN">`（1920×1080） |
| `durations.txt` | 1 行に「シーン id 秒数」。ナレーションが無いときの長さ |
| `narration.txt` | 台本。1 行に「シーン id <TAB> 読み上げ文」 |
| `notes.md` | 作業メモ。シーン表と、モックの根拠にした実装ファイル |
| `frames/` | 書き出した PNG、シーンごとの wav と mp4 |
| `durations-narrated.txt` | 音声に合わせて延ばした、シーンごとの長さ |
| `hyperframes/` | HyperFrames のプロジェクト（`hyperframes.py` が毎回作り直す） |
| `<スラッグ>-hyperframes.mp4` | 完成した動画（動き・ナレーション付き） |
| `<スラッグ>-narrated.mp4` / `<スラッグ>.mp4` | 静止画にナレーションを重ねたもの／静止画だけのもの |

## 手順

一度に全部やらず、1 つ終わるごとにユーザーに見せる。

### 1. 機能をコードから洗い出す

- デフォルトブランチ名は `git symbolic-ref --short refs/remotes/origin/HEAD` で確かめる（以下 `<base>`）。
- 機能名なら、`git log --oneline <base> | grep` で関連コミットを探し、`git show --stat` で触ったファイルを掴む。
- PR 番号なら `gh pr view <番号> --json files,body,headRefName`、ブランチなら `git diff <base>...<ブランチ> --stat` で触ったファイルを掴む。まだリリースしていない機能は、`<base>` ではなくそのブランチのコードを読む。
- 読むもの: 画面の view（ボタン名・モーダルの文言）、状態判定（どの状態で使えるか）、ワークフロー（実行後に何が起きるか・エラー条件）、通知の文言（Slack・メール）、ステータス名の定義。
- フィーチャーフラグで出し分けているかも確認し、ユーザーに伝える。未リリースの機能では、動画の中で「リリース予定」などと伝えるかをユーザーに聞く。
- 想像で書いた文言は必ず実装と突き合わせる。確認できないことは「未確認」と書く。

### 2. シーン構成を決めて notes.md に書く

基本の並び（機能に合わせて増減する）:

1. タイトル（機能名と、一言で何ができるか）
2. どんなときに使うか
3. 入口（どの画面のどのボタンか。入口が複数あれば 1 シーンずつ）
4. 操作（モーダル・入力）
5. 実行後に起きること（状態の変化・通知）
6. 使える条件／使えない条件
7. まとめ（操作を 3 ステップ程度で）

notes.md には、シーンごとの秒数・画面・字幕の文と、モックの根拠にした実装ファイルの表を書く。外部ツールに貼るプロンプトなどは notes.md に混ぜず、別ファイルにする。

### 3. scenes.html を書く

- `$SKILL/assets/scenes-template.html` をコピーして使う。CSS の部品（`.cap` `.stage` `.win` `.bar` `.btn` `.badge` `.hl` `.card` `.modal` `.slack` `.arrow`）を組み合わせる。色はプロダクトに合わせて `:root` の変数を変えてよい。
- 押す場所は `.hl`（オレンジの枠）で示す。
- 人名・会社名などは架空にする。本番データは使わない。
- 本文以外の細部はグレーのバー（`.ph`）で省略する。
- HyperFrames では、次の要素に順番に動きが付く。字幕（`.cap` の子）→ 画面（`.stage`）→ 一覧の行（`.lrow:not(.th)` `.hc .f` `.card li`）→ ポップアップ（`.menu` `.note` `.hc`）→ 強調枠（`.hl`）。これらの要素には `transform` を書かない（GSAP の動きで上書きされる）。
- シーンの中の要素に `id` を付けない。全シーンを 1 つのページに並べるので、重なると壊れる。
- フォントはヒラギノのままでよい。HyperFrames 化のときに Noto Sans JP（等幅は JetBrains Mono）へ置き換わる。

### 4. 見た目を確認する

- ブラウザで `file://…/scenes.html` を開き、`document.body.style.zoom=0.4` にして 1 シーンずつスクショで確認する。
- 次のスクリプトで、シーンからはみ出した要素がないか数える。

  ```js
  [...document.querySelectorAll('.scene')].map(s => s.id + ':' + [...s.querySelectorAll('*')].filter(e => { const r = e.getBoundingClientRect(), p = s.getBoundingClientRect(); return r.right > p.right + 1 || r.bottom > p.bottom + 1 }).length)
  ```

- バッジやボタンの文字が折り返していないかも見る（`white-space: nowrap` が効いているか）。

### 5. 台本を書く

`narration.txt` に、シーンごとの読み上げ文を 1 行ずつ書く（シーン id とタブで区切る）。

- 1 シーン 1〜2 文。字幕の言い換えでよく、画面に書いていないことは言わない。
- 英字や記号は読み方をカナで書く（例: URL → ユーアールエル、PR → ピーアール、HyperFrames → ハイパーフレームズ）。英字のままだと読み違えやすい。
- 数字は読ませたい形で書く（例: 「直近九十日」）。
- 最後のシーンは「〇〇の説明は、以上です。」のように締める。

### 6. 音声を作り、動画に書き出す

AivisSpeech を起動しておき、ユーザーに手元で次を実行してもらう（Chrome を使うので sandbox では動かない）。

```bash
$SKILL/scripts/narrate.py feature-videos/<スラッグ> && $SKILL/scripts/render-hyperframes.sh feature-videos/<スラッグ>
```

- `narrate.py` は、AivisSpeech（`http://127.0.0.1:10101`）でシーンごとの wav を作る。シーンの長さは「間 0.4 秒 ＋ 読み上げ ＋ 間 0.8 秒」と `durations.txt` の長い方。文・声・速さが変わったシーンだけ作り直す。PNG が無ければ `render.sh` で撮り、静止画にナレーションを重ねた `-narrated.mp4` も作る。
- 声は `AIVIS_SPEAKER`（スタイル ID）、速さは `AIVIS_SPEED` で変えられる。未指定なら `/speakers` の先頭の声を使う。
- `NARRATE_DRY=1` を付けると、エンジンを呼ばずに文字数から見積もった無音で組み立てる。sandbox の中で長さの見当を付けるのに使える。
- `render-hyperframes.sh` は、`hyperframes.py` でプロジェクトを作り直してから `hyperframes@0.9.56` で書き出す。複数のフォルダを並べて渡すと、まとめて書き出す。
- 書き出す前に、sandbox の中で書き方の検査だけはできる（Chrome を使う実行時の検査は sandbox では失敗するので、`lint` の結果だけを見る）。

  ```bash
  python3 $SKILL/scripts/hyperframes.py feature-videos/<スラッグ>
  env -u NODE_USE_SYSTEM_CA npm_config_cache="$TMPDIR/npm-cache" npx -y hyperframes@0.9.56 check feature-videos/<スラッグ>/hyperframes --json
  ```

- 書き出した後、`ffprobe` で長さ・解像度・音声があるかを確かめ、シーンごとに 1 コマ切り出して見た目を確認する。

### 7. Drive に置く

ユーザーが動画を確認し、Drive に置くよう頼まれたら、Google Drive のコネクタでアップロードする。

- 置き場所を聞く。指定が無ければ、マイドライブに「機能紹介動画 <日付や期間>」のフォルダを作る（`create_file` に `contentMimeType: application/vnd.google-apps.folder`）。
- mp4 は base64 に直さず、ファイル参照で渡す。`shasum -a 256 <絶対パス>` でハッシュを取り、`base64Content` に `sha256:<ハッシュ>:<絶対パス>` を入れる。`contentMimeType: video/mp4`、`disableConversionToGoogleType: true` を付ける。
- アップロード後、Drive 上の `fileSize` が手元のファイルと同じか確かめる。
- 共有設定は変えない。共有するかどうかはユーザーが決める。

### 静止画だけの動画を書き出す（ナレーションなし）

```bash
$SKILL/scripts/build.sh feature-videos/<スラッグ>
```

- `render.sh` が Chrome のヘッドレスモードで `scenes.html#<id>` を 1 シーンずつ開いて PNG を撮り、`build.sh` がシーンごとに秒数ぶんの mp4 を作ってからつなぐ。`build-all.sh feature-videos` で、そろっているフォルダをまとめて書き出せる。
- 1 シーンだけ表示されるのは、テンプレートの CSS（URL に `#sN` があるとき、そのシーン以外を隠す）による。テンプレートを使わずに書いた scenes.html には、この CSS を足す。
- Chrome は `/Applications/Google Chrome.app` を使う。別の場所なら `CHROME` にパスを入れる。
- Chrome は画面のない状態で動かすと `CVDisplayLinkCreateWithCGDisplay failed` などの警告を大量に出すが、撮影には影響しない。`render.sh` は警告を捨て、PNG ができたかどうかだけ見る。
- Claude Code の sandbox ではブラウザが起動できない。`build.sh` はユーザーに手元で実行してもらう。PNG ができていれば、`SKIP_RENDER=1` で動画の組み立てだけを sandbox の中で実行できる。
- 書き出した後、`ffprobe` で長さが `durations.txt` の合計と合うか確かめ、途中の秒数で 1 コマ切り出してシーンの順番を確認する。

## 気をつけること

- 静止画を ffmpeg の concat demuxer で直接つながない。ffmpeg 8 では尺がずれる。シーンごとに mp4 にしてからつなぐ（`build.sh` はそうしている）。
- `while read` のループで ffmpeg を呼ぶときは `-nostdin` を付ける。付けないと ffmpeg が入力を読み込んでループが壊れる。
- Gemini などの動画生成にモックを渡さない。画面の文字が描き直されて崩れやすい。
- `npx` が「either --use-openssl-ca or --use-system-ca」で止まるときは、`env -u NODE_USE_SYSTEM_CA` を付ける。sandbox の中で `~/.npm` に書けないときは `npm_config_cache="$TMPDIR/npm-cache"` を付ける。
