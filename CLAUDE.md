# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

個人の環境設定リポジトリ(dotfiles)。macOS・Linux(zsh)とWindows(Git Bash)のシェル、ターミナル、エディタ設定を管理する。

## Setup

```bash
./set.zsh
```

このスクリプトは以下を行う:
- 既存のシェル設定ファイル(`.bash*`, `.zshrc`等)を削除し、シンボリンクを作成
- `.gitconfig`を`[include]`方式で取り込み(ユーザー設定を上書きしない)
- `nvim/` → `~/.config/nvim` のシンボリンク
- `.claude.md` → `~/.claude/CLAUDE.md`、`claude/keybindings.json` → `~/.claude/keybindings.json` のシンボリンク
- Warp/Ghosttyターミナル設定(macOSのみ)
- `kde.zsh`の実行(LinuxのKDE Plasmaのみ)
- git completion/promptスクリプトのダウンロード
- vim-jetpack、nvm、dvmのインストール

Windows(Git Bash)では`set.zsh`ではなく`set.bash`を使う:

```bash
./set.bash
```

このスクリプトは以下を行う(`set.zsh`を参照しない自己完結スクリプト):
- `.bashrc` → `~/.bashrc`、`.inputrc` → `~/.inputrc` のシンボリンク
- `git config --global include.path`をWindows形式のパス(`D:/repos/env/.gitconfig`形式、`cygpath -m`で変換)で設定
- `nvim/` → `~/AppData/Local/nvim` のシンボリンク

KDEの設定だけを適用する場合は`kde.zsh`を単独で実行する(`set.zsh`と違い、シェルの設定ファイルや履歴は消さない):

```bash
./kde.zsh
```

このスクリプトは以下を行う:
- `konsole/`の配色とプロファイル → `~/.local/share/konsole/` のシンボリンク
- `konsole/*.rc`(ショートカット) → `~/.local/share/kxmlgui5/konsole/` にコピー。Konsoleが起動時に書き換えるためリンクにしない。既にあるファイルは上書きしないので、変更を反映するときは消してから再実行する
- `konsolerc`に既定プロファイルと終了確認の省略を書き込む
- KWinスクリプトのkrect(GitHubからダウンロードし、SHA-256を照合)と`kwin/quarters`をインストールし、`Ctrl+Shift`のウィンドウ操作キーを割り当てる
- `Meta+Q`をウィンドウを閉じるキーにする(既定の`Alt+F4`とアクティビティスイッチャーの`Meta+Q`は外す)
- ibusの入力エンジンを英字(`xkb:us::eng`)とひらがな(`mozc-on`)の2つにする。`mozc-jp`は直接入力で始まり、切り替えても英字のままになるため使わない

## Architecture

### シンボリンク管理方式

すべての設定はこのリポジトリからシンボリンクで管理される。`set.zsh`内の`create_symlink`関数が既存ファイルの削除→シンボリンク作成を行う。`.gitconfig`のみ例外で、`[include]`ディレクティブ経由で読み込む。

### NeoVim設定の構造

読み込み順序: `init.lua` → `config.vim`(基本設定) → `plugins.vim`(プラグイン定義 + LSP/補完設定) → `plugin-config.lua` → `keybindings.lua`

- **プラグインマネージャ**: vim-jetpack。プラグイン追加・更新は `:JetpackSync`
- **LSP**: Mason経由。`plugins.vim`内で`vim.lsp.config`/`vim.lsp.enable` APIを使用(nvim 0.11+)
  - `denols`: `deno.json`/`deno.jsonc`がルートにある場合に有効化
  - `ts_ls`: `package.json`がルートにある場合に有効化（single_file_support=false）
  - `gopls`, `intelephense`: 常に有効
- **フォーマッター**: conform.nvim。保存時自動フォーマット。JS/TSはBiome→Prettierの順で試行
- **キーバインド**: VSCode風。Leader=Space。`<D-*>`(Cmd)と`<C-*>`(Ctrl)の両方を設定

### .zshrc クロスプラットフォーム対応

`${OSTYPE}`で`darwin*`/`linux*`を判定し、パッケージマネージャやPATHを切り替える。nvmはlazy-loading方式でシェル起動を高速化（stub関数で初回呼び出し時にロード）。ディレクトリ変更時に`.nvmrc`を検出して自動バージョン切り替え。

### KDEのウィンドウ操作キー

Raycast(Window Management)と同じキーを使う。左・中央・右・最大化・3/4幅・ディスプレイ移動はkrect、1/4幅は`kwin/quarters`が担当する。

- KWinは`Shift+1`を`!`として受け取るため、数字キーは`Ctrl+!`のような記号で登録している。US配列が前提
- krectのキーは`kglobalshortcutsrc`を直接編集せず、D-Bus(`setForeignShortcutKeys`)で割り当てる。直接編集するとKWinに上書きされる

### Konsoleのペインとタブのキー

macOSのWarpに合わせ、`Ctrl+D`で左右分割、`Ctrl+Shift+D`で上下分割する。`Ctrl+W`はペイン・タブを閉じる。新しいタブとウィンドウは既定の`Ctrl+Shift+T`と`Ctrl+Shift+N`を使い、Warpも`Cmd+Shift+T`と`Cmd+Shift+N`にしている。

`Ctrl+D`(EOF、nvimの半画面スクロール)と`Ctrl+W`(単語削除、nvimのバッファを閉じる操作)は、Konsoleが先に受け取るためシェルやnvimに届かない。

### KonsoleとClaude Codeの貼り付けキー

Konsoleが`Ctrl+V`をテキストの貼り付けに使うため、Claude Codeの画像貼り付け(既定は`Ctrl+V`)には`Alt+V`も割り当てている(`claude/keybindings.json`)。

## System Dependencies (NeoVim)

| Package | Used by | Purpose |
|---------|---------|---------|
| `ripgrep` | Telescope | Live grep / content search |
| `fd` | Telescope | File finder |
| `lazygit` | lazygit.nvim | Terminal Git UI |
| `im-select` | keybindings.lua | IME auto-switch on InsertLeave (macOS only) |

## Important Notes

- `set.zsh`は既存のbash/zsh設定ファイルをすべて削除する（バックアップなし）
- テーマは全体的にgruvbox-dark-soft統一（NeoVim、Warp、Ghostty、bat）
- Git設定で`push.default=current`、`fetch.prune=true`
- `.gitconfig`の`core.autocrlf=input`はWindows(Git Bash)向け。コミット時にCRLFをLFへ変換し、チェックアウト時は変換しない。macOSでも共有される
- Gitエイリアス: `a`=add, `b`=branch, `c`=commit, `cm`=commit --message, `sw`=switch, `sc`=switch -c, `ps`/`pu`=push, `pl`=pull

## ブランチ運用

### ブランチ構成

| ブランチ | 対象環境 |
|---|---|
| `main` | メインmacOS + Windows(Git Bash)の共通設定 / 同期元 |
| `release/office` | 業務用macOS。仕事用プロファイルを含む |

`main`はGitHubのルールセット`protect-default-branch`で保護している(PR必須・承認数0、force push禁止、削除禁止、バイパスなし)。マージ済みのheadブランチはGitHub側で自動削除される。

### 同期ルール

- 共通設定の変更(シェル設定、NeoVim設定など)は必ずmainで行う。`release/office`で直接変更しない
- 同期は`main`→`release/office`の一方向のみ。mainの変更をローカルで`release/office`にmergeしてpushする
- `release/office`の変更(仕事用プロファイルなど)はmainへ戻さない
- **`release/office`への同期にPRは不要**。ローカルで`git merge`して直接pushしてよい
- グローバルルールとの関係: **PR必須**はこの同期マージのみ例外。**デフォルトブランチへの直接コミット禁止 / ブランチ作成必須 / rebase禁止**は例外ではない。直接pushしてよいのは`release/office`のみ

### 同期時の注意

- ローカルrefは古いままのことが多い。必ず`git fetch --all --prune`から始める
- `pull`・`merge`には`--no-rebase`を明示する。`pull.rebase`の設定値に左右されずrebase禁止を担保するため
- コンフリクトしたらそこで止める。未解決のままpushしない
- 同期漏れの確認は`origin/release/office..origin/main`のコミット数で見る。ローカルref同士の比較はローカルが古いだけで無意味な値が出る

### 同期時の注意箇所

| ファイル | 方針 |
|---|---|
| `.claude.md` | `release/office`側で業務向けに再編されていると衝突しやすい。行単位の自動マージに任せず、見出し・項目単位で手動マージする |
| `.zshrc` | `release/office`固有の追記(仕事用の設定)はブランチ側を残し、共通部分だけmainを取り込む |
| `.claude/settings.local.json` | ローカル専用設定。mainへ持ち込まない |

`nvim/`配下はOS非依存なので、NeoVim設定の変更はmainで行い`release/office`側では直接触らない。ブランチ側で変更すると以後の同期で衝突源になる。
