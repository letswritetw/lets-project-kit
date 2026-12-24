# verify：讓 Claude 能自己驗證（第 4 點）

目標是一份 `.claude/skills/verify/SKILL.md`：照著做就能把這個專案跑起來、實際操作改到的功能、判斷對不對。通過編譯或型別檢查不算驗證。

## 先用內建的

Claude Code 內建 `/run-skill-generator`（實際跑起來後，把啟動方式存成 `.claude/skills/run-<名稱>/`）和 `/verify`（沒有配方時會自己找出方法，寫進 `.claude/skills/verify/SKILL.md`）。官方說明：<https://code.claude.com/docs/en/skills.md>。

它們會真的建置並啟動系統，所以得到的配方比只讀程式碼可靠。

1. 看這個 session 的可用 skill 清單有沒有 `run-skill-generator` 或 `verify`。
2. 有：先完成下面的「取證」，把連線環境和禁止動作告訴使用者，確認可以啟動後再呼叫它，最後用「必備內容」檢查它寫的檔案，缺的補上。
3. 清單裡沒有：請使用者自己輸入 `/run-skill-generator` 試試，同時用下面的手動做法。文件沒寫最低版本，不要宣稱一定有或一定沒有。

使用者不想啟動系統、環境缺東西，或使用者指定只讀時，直接走手動做法，並在檔案開頭標「尚未實際執行」。

## 手動做法：取證

1. **測試是真的還是空殼**：對每個測試指令，找它的檔案比對規則，數實際符合幾個檔，再打開內容看。符合 0 個，或只有框架範本的測試，就寫明「目前沒有可用的自動測試」，不要把那個指令列進驗證步驟。
2. **指令的副作用**：
   - `lint` 帶 `--fix`、`format` 帶 `--write` 會改檔。改寫成不寫檔的形式，例如 `eslint .`、`prettier --check src/`。
   - 測試指令如果跑的是 `preview` 或既有的 `dist`，要先重新建置，不然驗到的是舊程式。
3. **連到哪個環境**：找出 API 網域、資料庫連線、金流、寄信設定的**鍵名**和讀取它的程式位置。指向測試機還是正式機看不出來，就列成待確認，在得到答案前只能做唯讀操作。登入通常也會寫資料（登入紀錄、失敗計數、最後登入日），不算唯讀。
4. **不能碰的動作**：搜尋付款、寄信、簡訊、刪除、審核、上傳、排程觸發、對外推播。逐一列出頁面或 API 名稱。
5. **登入**：找出登入方式、角色、驗證碼。帳密請使用者自己登入或指定存放位置，不寫進檔案。發現測試後門時不使用，也不寫進產出的 skill，只在對話回報。
6. **改到哪裡要看哪裡**：從路由、頁面、Handler 整理出「改了 A，就打開 B 做 C，應該看到 D」的對照表，挑 5 到 8 條主要流程。寫不出 D 的那一條就刪掉。

### 各技術棧

以專案實際內容為準，下面只是找的方向。

- **.NET Framework 4.x（Web.config）**
  - 用 `vswhere` 找本機的 MSBuild，不要寫死路徑：`"/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe" -latest -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe'`。
  - CI 腳本是很好的線索（還原方式、缺檔處理），但 CI 主機的 Visual Studio 版本可能不同，`/p:VisualStudioVersion` 之類的參數不要照抄。
  - `packages.config` 的專案用 `/t:Restore /p:RestorePackagesConfig=true`，`dotnet restore` 不適用。
  - 用 IIS Express 執行，連接埠看 csproj 的 `IISUrl`。`iisexpress.exe /path:` 只接受 Windows 絕對路徑，在 Git Bash 要避免路徑被轉換，建議用 PowerShell 執行。
  - 用 Visual Studio 開過的專案，方案資料夾有 `.vs/<方案>/config/applicationhost.config`，裡面的站台名稱和連接埠可以直接用：`iisexpress.exe /config:<絕對路徑> /site:<名稱>`。這個檔通常不進版控，別台電腦沒有時才用 `/path:`。
  - `requireSSL`、`CookieSecure` 這類設定開著、站台卻只有 HTTP 時，登入可能失敗，各瀏覽器對 localhost 的處理也不同。列成待確認，第一次執行就先測登入，不要叫人改 `Web.config`。
  - 沒有 csproj 的網站專案不能用 MSBuild 建置專案檔，改用 `aspnet_compiler` 檢查語法。
  - 建置會覆寫 `bin/`。Visual Studio 正在偵錯時會鎖檔，先請使用者停止。
  - 編譯通過不代表 `.aspx` 沒錯，頁面標記要打開頁面才會編譯。
- **.NET 8／10**：`dotnet build`，再用 `dotnet run --project <路徑>`，連接埠看 `launchSettings.json`。前後端分離的專案要兩邊都啟動，寫明順序。
- **Vue／React + Vite**：連接埠和 `strictPort` 看 `vite.config`。`.claude/launch.json` 已有設定就沿用。用瀏覽器工具打開頁面，看畫面、console 錯誤、失敗的請求。
- **Node／Express／Puppeteer**：用一個實際請求驗證。Puppeteer 要確認 Chromium 來源和輸出檔，產出圖片或 PDF 時打開檔案看，不能只看結束代碼。
- **瀏覽器擴充功能**：載入未封裝的資料夾（有建置步驟就載入輸出資料夾）。自動化瀏覽器不一定能載入擴充功能，做不到就列出人工步驟。

## 必備內容

```markdown
---
name: verify
description: 啟動 <專案名稱> 並實際操作改到的功能，確認改動有效。改完程式、準備 commit 或回報完成之前使用
---

# 驗證 <專案名稱>

> 狀態：<尚未實際執行｜YYYY-MM-DD 執行過，commit xxxxxxx>

## 環境
<需要的工具、設定檔鍵名、連到哪個環境>

## 啟動
<一行一個指令，註明在 PowerShell 或 Git Bash 執行；怎樣算啟動成功>

## 靜態檢查
<不會改檔的指令>

## 改了什麼就看什麼
| 改到 | 打開／操作 | 應該看到 |
|---|---|---|

## 不能做的事
<會付款、寄信、寫入共用資料的動作，寫出名稱>

## 回報方式
列出實際操作的步驟、看到的結果、截圖或輸出；沒驗到的部分直接說沒驗。

## 已知限制與待確認
```

產出的 skill **不要**加 `disable-model-invocation: true`，否則 Claude 改完程式不會自己用它，排程也叫不動它。

## 完成標準

- 每個指令都來自專案內的檔案或這次的查證，附出處
- 沒執行過就保留「尚未實際執行」，並請使用者找一個小改動實跑一次來修正
- 對照表的每一列都是這個專案才有的頁面或 API
