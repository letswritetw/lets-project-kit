---
name: lets-project-kit
description: 專案工作底座——掃描目前專案的技術棧和現況，產出讓 Claude Code 能自己驗證、定期維護、照原則做事的檔案：verify skill、例行維護提示詞、PRODUCT／DESIGN／SECURITY 原則文件、REVIEW.md；另可盤點缺少的工具、訂優化目標、做系統說明頁、把小任務放大。用法：/lets-project-kit [verify|routine|context|principles|review|optimize|explain|bigger|all]，不帶參數會先盤點再問要做哪些
argument-hint: "[verify|routine|context|principles|review|optimize|explain|bigger|all] [補充說明] [--out <資料夾>]"
disable-model-invocation: true
---

# 專案工作底座

在任何專案裡執行，依那個專案的實際狀況產出內容。同一個子指令在 .NET Framework 專案和 Vue 專案的產出應該明顯不同；如果把專案名稱換掉內容照樣成立，就是寫得太空泛，要重做。

「第幾點」的編號來自 Boris Cherny 介紹自己怎麼用 Claude Code 的貼文（<https://x.com/bcherny/status/2135821781680509089>），這裡只做能落到專案上的 8 點。

本次參數：`$ARGUMENTS`

| 子指令 | 對應 | 做什麼 | 產出 | 先讀 |
|---|---|---|---|---|
| `verify` | 第 4 點 | 讓 Claude 能把系統跑起來、自己確認改動有效 | `.claude/skills/verify/SKILL.md` | [verify.md](references/verify.md) |
| `routine` | 第 5 點 | 草擬定期維護的提示詞，不建立排程 | `docs/routines/<名稱>.md` | [routine.md](references/routine.md) |
| `context` | 第 7 點 | 找出 Claude 缺的資訊和工具，不做設定 | 對話中的缺口清單 | [context.md](references/context.md) |
| `principles` | 第 8 點 | 把產品、設計、資安原則寫下來 | `docs/PRODUCT.md`、`docs/DESIGN.md`、`docs/SECURITY.md` | [principles.md](references/principles.md) |
| `review` | 第 9 點 | 把重複出現的審查意見寫成規則 | `REVIEW.md`、`.ai-review.md` | [review.md](references/review.md) |
| `optimize` | 第 10 點 | 把「希望快一點」變成可量測的目標，反覆改到達標 | 對話；要留紀錄才寫檔 | [optimize.md](references/optimize.md) |
| `explain` | 第 11 點 | 做一份幫人看懂系統的說明頁 | 本機 HTML | [explain.md](references/explain.md) |
| `bigger` | 第 12 點 | 把手上的任務放大成更完整的版本 | 對話中的提案 | [bigger.md](references/bigger.md) |

只讀這次要做的那幾份 reference，不要全部載入。

## 共用規則

1. **不覆蓋**：目標檔已存在時，先把差異貼給使用者看，得到同意才寫。沒有人可以回答時就不寫，把建議內容放在回報裡。
2. **不外洩機密**：
   - `.env*`、`Web.config`、`appsettings*.json`、`*.pubxml` 這類檔案不要直接 Read 或 `cat`，用會遮掉值的指令讀，例如 `sed -E 's/(value|connectionString|password|userName)="[^"]*"/\1="***"/gI' Web.config`、`sed -E 's/=.*/=***/' .env.DEV`。
   - 產出和對話只寫鍵名，不寫值。內部主機、IP、帳號也算。
   - 舊的 commit 常留著已經從現行程式移除的密碼。看歷史先用 `git show --stat`，需要內容時限定檔案並遮蔽：`git show <sha> -- <檔案> | sed -E 's/"[^"]*"/"***"/g'`。看到憑證留在歷史裡，回報 commit 和檔案，建議更換，不寫出值。
   - 程式碼裡寫死的帳號、密碼、測試後門，只寫檔案和行號，不抄內容。
3. **要有證據**：每個論點附 `檔案:行號` 和一小段原文摘句。查不到就寫「來源未涵蓋」；屬於人的決定就寫成問題，不替使用者回答。
4. **只做被要求的點**：不順手修程式、不裝套件、不改設定、不 commit、不 push。
5. **弱點不寫進會進版控的檔案**：盤點時看到的具體漏洞，只在對話回報給使用者，由他決定怎麼處理。`docs/ai-rules/` 的 `note` 已經寫出來的，引用規則編號就好，不要展開。
6. 內容用繁體中文（台灣用語），指令和程式名稱保留原文。

## 步驟一：掃描

用 Bash 工具（Windows 是 Git Bash）在專案內執行，只讀不寫：

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/scan.sh"
```

它列出遠端類型、技術棧和所在子資料夾、指令、測試檔數、設定檔鍵名數、CI，以及八個點的現況。腳本跑不起來時，用 `git ls-files` 自己查同樣的項目。

掃描結果是線索，不是結論。接著一定要看：

- 根目錄的 `AGENTS.md`、`CLAUDE.md`、`README.md`，和掃描列出的既有文件。文件也會過期，要引用的句子先對照程式碼；對不上的記下來，這就是 `routine` 的好題目
- 掃描標 `!` 的每一行，逐項打開檔案確認
- `docs/ai-rules/` 存在時，業務規則先查它。有 `check-stale.sh` 就跑 `bash docs/ai-rules/check-stale.sh`（只讀）：`FRESH` 而且 `verified` 的可以引用，`STALE` 只當線索，要對照程式碼

不是 git 專案、或掃不到任何技術棧：告訴使用者並問這是什麼專案，不要套範本。

## 步驟二：決定要做什麼

**有子指令**：直接做那一項。子指令後面的文字是補充說明，例如 `optimize 首頁載入太慢`。

**沒有參數**：先輸出盤點表，再問要做哪幾項，然後停下來等回答。八個點都要列：

| 點 | 現況 | 判斷 | 理由（附證據） |
|---|---|---|---|
| 4 verify | 有測試指令，但測試檔 0 個 | 建議先做 | `package.json:14`… |

「判斷」只用四種：`已有`、`建議做`、`可以晚點`、`不適用`。最後用一句話講最值得先做的一項和原因。`verify` 缺的時候通常排第一，因為 `optimize`、`routine` 都靠它判斷有沒有改壞。

**`all`**：依序做 `verify` → `principles` → `review` → `routine` → `context`。`optimize`、`explain`、`bigger` 不自動產生檔案，各給一個適合這個專案的具體題目，問使用者要不要做。

## 步驟三：產出

1. 讀對應的 reference，照它的步驟取證。
2. 列出準備寫的檔案，標明新增或修改。已存在的檔案照共用規則 1。
3. 寫檔。有 `--out <資料夾>` 時，全部寫到那個資料夾並保留相對路徑，完全不動專案；原本只在對話呈現的內容（盤點表、缺口清單、題目、回報）存到 `<資料夾>/_對話/`。
4. 機密自檢，把這次寫的檔案或資料夾都帶進去：

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/secret-check.sh" <檔案或資料夾>...
   ```

   它只印命中的鍵名，不印值。有命中就逐一判斷：是機密就移除後重跑，公開值（例如公開網址）就說明為什麼留著。

## 步驟四：回報

- 寫了哪些檔案，哪些因為已存在而等使用者確認
- 需要使用者回答的問題，依重要性排，最多五題，其餘留在檔案的「待確認」
- 沒有實際執行過的指令，明講「未執行」
- 盤點時發現的具體弱點（共用規則 5）
- 下一步建議一項

## 常見錯誤

| 錯誤 | 後果 |
|---|---|
| 看到 `test` 指令就當作有測試 | 驗證步驟跑了零個測試，或永遠失敗，Claude 卻以為驗過了 |
| 只看根目錄判斷技術棧 | 專案在子資料夾時整個判斷錯 |
| 照抄 CI 的建置參數 | CI 主機和本機的 Visual Studio 版本不同，本機建不起來 |
| 只產 `REVIEW.md` | Gitea 的自動審查讀的是 `.ai-review.md`，規則沒有生效 |
| 把推測寫成原則 | 之後每次都照錯的原則做事 |
