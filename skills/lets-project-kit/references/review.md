# review：自動審查（第 9 點）

審查工具已經有了，這裡只補「這個專案反覆出現的審查意見」。

## 誰讀哪個檔

| 工具 | 讀什麼 | 什麼時候生效 |
|---|---|---|
| `ai-code-review` plugin（Gitea，push 時自動審） | 根目錄 `.ai-review.md`，**不讀** `REVIEW.md` | 檔案在工作目錄就生效 |
| 內建 `/code-review` | 根目錄 `REVIEW.md`，和 `CLAUDE.md` | 讀的是 origin **預設分支**上的版本，以上次 fetch 為準，所以合併後才生效。需要 Claude Code v2.1.333 以上 |
| 代管的 GitHub Code Review | `REVIEW.md` | 只支援 GitHub，需要 Team／Enterprise 方案。**Gitea 不適用** |

來源：<https://code.claude.com/docs/en/code-review-local.md>、<https://code.claude.com/docs/en/code-review-customize.md>。

規則只寫在 `REVIEW.md` 一份，`.ai-review.md` 只放指路，避免兩邊不同步：

```markdown
用 Read 讀取 git 根目錄的 `REVIEW.md`，把裡面的規則當成這個專案的審查重點。輸出格式和嚴重度分級仍照 ai-code-review 的規定；`REVIEW.md` 的「重要」對應 `high`。
```

遠端不是 Gitea，或使用者沒用 `ai-code-review` 時，不產 `.ai-review.md`。

## 找規則

規則要來自這個專案真的發生過的事：

1. `git log --format='%h %s' -300`，挑出修正類的 commit（`fix`、`修正`、`調整`、`Revert`）。同一種錯出現兩次以上才算重複，打開 diff 確認原因是同一個（diff 要照 SKILL.md 共用規則 2 遮蔽）。只有訊息沒有說明原因的，看 diff 裡新增的註解。
2. 有工具可以讀 PR 或 issue 時，看留言和自動審查報告。讀不到就寫明來源只有 git 歷史。
3. `AGENTS.md` 的慣例和 `docs/ai-rules/` 的 `note`，找出改錯不容易發現的地方。
4. 已經有 lint、SonarQube、Trivy 會抓的，寫進「不用報」。先看掃描設定排除了哪些路徑，被排除的地方如果有自己寫的程式，反而要寫進「每次都要檢查」。只有**合併前**就會執行的檢查才能列入「不用報」；推上預設分支後才跑的掃描，等於合併前沒人看。機密、權限、個資一律不能放進「不用報」。

歷史太短或 commit 訊息看不出原因時，規則寧可少。3 條有根據的比 15 條通用的有用。`ai-code-review` 內建的清單（SQL 注入、XSS、CSRF、硬寫密碼等）不要重複，除非這個專案有特別的判斷方式。

## REVIEW.md 格式

60 行內。不要放專案介紹，那是 `CLAUDE.md` 的事。

```markdown
# 審查規則

## 什麼算重要
<這個專案裡會造成金錢、個資、主要流程出錯的情況>

## 每次都要檢查
- <改到什麼時，確認什麼>。依據：<commit 或檔案:行號>

## 不用報
- <CI 已經檢查的>
- <自動產生或第三方的路徑>

## 證據要求
- 每一條附檔案和行號，說明在什麼操作下會出錯。
```

每條規則都寫成看 diff 就能判斷的句子。「注意效能」不行；「列表查詢換條件時要把頁碼設回 1」可以。

這個檔會進版控，既有漏洞照 SKILL.md 共用規則 5 只在對話回報。

## 審查結果不能取代人

- 機器人沒有發現問題，只代表它沒發現。專案原本要求人核准的，還是要人核准。
- 不要建議用機器人帳號按核准、或因為審查通過就自動合併。
- 沒有看到分支保護設定時，把「合併前需要幾個人核准」列成待確認，不要自己推定。

## 收尾

告訴使用者：檔案合併到預設分支後 `/code-review` 才會用到；想先試效果，可以開一個故意違反其中一條的小改動，看 `/code-review`（或有裝 `ai-code-review` 的話用它）有沒有抓到。之後每次在審查時講了第二次同樣的話，就加進 `REVIEW.md`。
