# 共通開発環境をまとめてセットアップする

私物の Windows 11 PCを対象とする。PowerShell 5.1以降、実導入にはApp Installer（WinGet）とネット接続が必要。**Gitの事前導入は不要。**

## Gitがまだない端末から始める

1. ブラウザーで公式リポジトリの `https://github.com/oimus1976/pc-bootstrap/archive/<確認済みの完全なコミットSHA>.zip` を開く。実行する版のSHAに置き換える。Draftの受入試験では試験対象と合意したコミットを使い、変動するブランチのZIPで代用しない。[GitHubのアーカイブ仕様](https://docs.github.com/en/repositories/working-with-files/using-files/downloading-source-code-archives#source-code-archive-urls)
2. エクスプローラーでZIPを展開し、`bootstrap` がある展開先のルートでWindows PowerShellを開く。実導入に進む前に `winget --version` が応答することを確認する。応答しなければ計画までとし、[App Installerの公式案内](https://learn.microsoft.com/ja-jp/windows/package-manager/winget/)を確認する。
3. 下の既定コマンドで計画を確認し、対象を確認してから `-Apply` を実行する。実行ポリシーで止まったら変更せずに、その結果を記録する。

[旧手順](../docs/SETUP_FLOW.md)は個別作業の参考であり、この手順の前提ではない。

```powershell
# 既定：現在のPATH候補だけを確認。WinGetを実行しない
.\bootstrap\setup-dev.ps1

# 実導入：WinGetが正確なIDで未導入と返したものだけ
.\bootstrap\setup-dev.ps1 -Apply

# テスト：WinGetやネット接続を使わずに分岐を確認
.\bootstrap\test-setup-dev.ps1
```

`-Apply -WhatIf` は既定と同じく導入しない。スクリプトは対象の更新・削除、規約の自動同意、認証情報の移行、再起動を要求しない。規約・UACが必要なときは本人が判断する。WinGetがパッケージの依存関係を処理することがある。ポリシーで実行できない場合は変更せず、そこで確認する。

対象：Git、GitHub CLI、Python 3.13系、uv、Node.js LTS、VS Code、PowerShell 7、ripgrep、jq。ChatGPT／Codex CLIのセットアップ、サインインと応答試験、GPU・モデルは別工程。既に実行ファイルがPATHにある場合は、異なる導入経路との二重インストールを避けるため保留・スキップする（Pythonは3.13を保証しない）。

- `PLAN`：未導入とは断定していない。実導入の直前にWinGetで照合する。
- `SKIP_PRESENT`：PATH候補またはインベントリで確認。バージョンや実応答は保証しない。
- `INSTALLED`：導入後にWinGetの登録を確認。新しいターミナルでコマンドとバージョンを確認する。
- `BLOCKED` / `FAIL` / `NOT_RUN`：要確認のまま終了コード1。他の項目は継続し、失敗項目の自動再試行はしない。終了コード0でも本人操作の完了は意味しない。

[MicrosoftのWinGet install](https://learn.microsoft.com/en-us/windows/package-manager/winget/install)／[list](https://learn.microsoft.com/en-us/windows/package-manager/winget/list)

## 素の端末での受入試験（未実施）

- 未導入状態のWindows 11で、GitなしのZIP展開から始める。端末の版、試したコミットSHA、WinGetの版、各項目の出力と終了コードを残す。Windows SandboxはWinGetが標準搭載されないため、同じ初期条件とはみなさない。
- 初回の導入後に新しいターミナルを開き、`git --version`、`gh --version`、`py -3.13 --version`、`uv --version`、`node --version`、`code --version`、`pwsh --version`、`rg --version`、`jq --version` の実応答を記録する。Nodeは実測版がLTSかも確認する。Pythonはランチャーがあるだけでは合格にしない。
- 同じコミットで `-Apply` を再実行し、導入試行が0件、終了コードが0であることを確認する。二度目のログも残す。サインイン、AI応答、GPU・モデルは別工程とする。
