# 🧰 lets-project-kit

**幫你的專案寫一本「給 Claude 看的說明書」。**

![你的專案經過 lets-project-kit，變成說明書](docs/images/overview.svg)

## 🤔 為什麼需要？

Claude 很聰明，但每次打開你的專案，都像**第一天上班**。

- 🚪 不知道怎麼把系統跑起來
- 🧨 不知道什麼東西不能碰
- 🧠 不知道你喜歡怎麼做

這個 skill 幫你把這些**寫下來**。

## 🎁 它會做 8 件事

![八件事](docs/images/eight.svg)

| 你打 | 白話 | 你拿到 |
|---|---|---|
| `verify` | 教 Claude 開起系統、自己檢查 | `.claude/skills/verify/SKILL.md` |
| `routine` | 寫好「定期打掃」的指示 | `docs/routines/*.md` |
| `context` | 說出它看不到什麼 | 對話裡的清單 |
| `principles` | 起草產品、設計、資安原則 | `docs/PRODUCT.md`、`DESIGN.md`、`SECURITY.md` |
| `review` | 常犯的錯變成審查規則 | `REVIEW.md` |
| `optimize` | 把「快一點」變成數字，量了再改 | 改好的程式和前後數字 |
| `explain` | 做一頁看得懂系統的說明 | 本機 HTML |
| `bigger` | 小任務，問你要不要做大一點 | 對話裡的提案 |

還有 `all`：依序做 `verify`、`principles`、`review`、`routine`、`context`。

## 📦 安裝

在 PowerShell 打兩行，路徑換成這個資料夾的位置：

```powershell
claude plugin marketplace add "D:\你的路徑\lets-project-kit"
```

```powershell
claude plugin install lets-project-kit@lets-project-kit
```

裝好後**開一個新的對話**再用。

`claude` 跑不起來？把開頭的 `claude` 換成 `& "$env:USERPROFILE\.local\bin\claude.exe"`，後面照打。

如果你的安裝工具吃的是「skill 資料夾」，就給它 `skills/lets-project-kit/`。裡面的 `references/` 和 `scripts/` 要一起帶走。

## ▶️ 第一次怎麼用

1. 打開你的專案（要是 git 專案）
2. **自己**打指令，Claude 不會自動用它
3. 它先看一圈，再問你要做哪幾項
4. 不知道選什麼？選 `verify`

| 安裝方式 | 指令 |
|---|---|
| plugin | `/lets-project-kit:lets-project-kit` |
| skill 資料夾 | `/lets-project-kit` |

指定做某一件，就在後面加名字：

```text
/lets-project-kit:lets-project-kit verify
```

只想看看、不想動到專案？加 `--out`，檔案會寫到別的資料夾：

```text
/lets-project-kit:lets-project-kit principles --out D:\試跑
```

## 🚫 它不該做的事

- 不幫你 commit、push
- 不自己建排程
- 不直接蓋掉你的檔案（先給你看差異）
- 不把密碼寫進產出

> ⚠️ 這些是寫給 Claude 的**規定**，不是程式擋住的。
> 附的機密自檢**抓不到所有東西**，送出前自己再看一眼。

## 🧩 需要什麼

- Claude Code（`review` 的 `REVIEW.md` 要 2.1.333 以上）
- git 專案
- Windows 要有 Git Bash
- 有裝 `ai-code-review`、`ai-rules` 這類 plugin 的話會一起用，沒裝也能跑

## 🧪 還沒試過的事

| ✅ 試過 | ❓ 還沒 |
|---|---|
| plugin 加入與安裝（隔離環境） | 實際打斜線指令 |
| 照步驟走過 Vue、.NET Framework 專案（只讀） | 產出的啟動、檢查步驟實際執行 |
| 掃描腳本從安裝位置執行 | .NET 8、React、Node、瀏覽器擴充功能的完整產出 |

## 💡 靈感來源

[Boris Cherny 介紹自己怎麼用 Claude Code 的貼文](https://x.com/bcherny/status/2135821781680509089)。這裡的內容是改寫與延伸，不是原文。
