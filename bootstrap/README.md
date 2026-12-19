# 共通開発環境をまとめてセットアップする

私物の Windows 11 PCを対象とする。PowerShell 5.1以降、実導入にはApp Installer（WinGet）とネット接続が必要。[初期確認と手作業](../docs/SETUP_FLOW.md)の後に、リポジトリのルートから実行する。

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
