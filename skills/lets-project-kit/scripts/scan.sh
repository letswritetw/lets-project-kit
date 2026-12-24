#!/usr/bin/env bash
# 掃描目前專案，只讀不寫。設定檔只印鍵的數量，不印值。「!」開頭的行需要人工確認。
export LC_ALL=C.UTF-8
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "! 不是 git 專案"; exit 1; }
cd "$root" || exit 1
# vendor/ 和 packages/ 可能是專案自己的程式（廠商後台、monorepo），只排除 NuGet 那種「名稱.版號」的資料夾
SKIP='(^|/)(node_modules|dist|bin|obj|\.yarn|graphify-out)/|(^|/)packages/[^/]+\.[0-9]+(\.[0-9]+)+[^/]*/'
files=$(git -c core.quotepath=off ls-files | grep -vE "$SKIP")
ls_f() { printf '%s\n' "$files" | grep -E "$1"; }
cnt() { printf '%s\n' "$files" | grep -cE "$1"; }
has() { [ -e "$1" ] && echo "有" || echo "無"; }

echo "## 專案"
echo "根目錄：$root"
url=$(git remote get-url origin 2>/dev/null | sed -E 's#//[^@/]*@#//#')
case "$url" in
  "") host="無遠端" ;;
  *github.com[:/]*) host="github.com" ;;
  *gitlab*) host="GitLab" ;;
  *) host="自架（多半是 Gitea，請確認）" ;;
esac
echo "遠端類型：$host"
echo "目前分支：$(git branch --show-current)；origin 預設分支：$(git symbolic-ref -q --short refs/remotes/origin/HEAD || echo 未知)"
echo "未提交變更：$(git status --porcelain | wc -l | tr -d ' ') 個"

echo; echo "## 技術棧"
found=0
while IFS= read -r f; do
  [ -f "$f" ] || continue; found=1
  fw=$(grep -oE '<TargetFrameworks?(Version)?>[^<]+' "$f" | sed 's/.*>//' | paste -sd, -)
  t=""
  grep -qi '349c5851-65df-11da-9384-00065b846f21' "$f" && t=" ASP.NET Web 應用程式（.NET Framework）"
  grep -q 'Microsoft.NET.Sdk.Web' "$f" && t=" ASP.NET Core"
  grep -qiE 'xunit|nunit|mstest' "$f" && t="$t 測試專案"
  port=$(grep -oE '<IISUrl>[^<]+' "$f" | sed 's/.*>//')
  echo "- $f：${fw:-框架未知}$t${port:+ IISUrl=$port}"
done < <(ls_f '\.(cs|vb)proj$')
if [ "$found" = 0 ] && ls_f '(^|/)[Ww]eb\.config$' | grep -q .; then
  found=1; echo "! 有 Web.config 但沒有 csproj：可能是網站專案（Web Site），沒有專案檔可以建置"
fi
while IFS= read -r f; do
  [ -f "$f" ] || continue; found=1
  deps=$(grep -oE '^[[:space:]]*"(vue|react|vite|express|puppeteer|playwright|@playwright/test|cypress|vitest|jest|mocha|typescript|next|nuxt|electron)" *:' "$f" | tr -d '[:blank:]":' | paste -sd, -)
  echo "- $f：${deps:-未辨識到常見框架}"
  # scripts 可能分行，也可能全寫在同一行
  scr=$(tr -d '\r' <"$f" | awk '/"scripts" *:/{on=1; sub(/.*"scripts" *: *\{/,"")} on{t=$0; gsub(/\\./,"",t); gsub(/"[^"]*"/,"",t); end=(t ~ /\}/); if(end)sub(/\}[^"]*$/,""); gsub(/^[ \t]+|,?[ \t]*$/,""); if($0!="")print; if(end)exit}')
  [ -n "$scr" ] && printf '%s\n' "$scr" | sed 's/^/    /'
  printf '%s' "$scr" | grep -qE -- '--fix|--write' && echo "    ! 有指令帶 --fix／--write，執行會改檔，驗證時不能直接用"
  printf '%s' "$scr" | grep -q "'" && echo "    ! 指令用單引號包參數，在 Windows 的 cmd 下可能失效"
done < <(ls_f '(^|/)package\.json$')
while IFS= read -r f; do
  [ -f "$f" ] && grep -q '"manifest_version"' "$f" && { found=1; echo "- $f：瀏覽器擴充功能 MV$(grep -oE '"manifest_version" *: *[0-9]' "$f" | grep -oE '[0-9]$')"; }
done < <(ls_f '(^|/)manifest\.json$')
[ "$found" = 0 ] && echo "! 沒有辨識到技術棧"
locks=$(ls_f '(^|/)(yarn\.lock|package-lock\.json|pnpm-lock\.yaml|bun\.lockb?)$' | paste -sd, -)
echo "鎖定檔：${locks:-無}"
case "$locks" in *yarn.lock*package-lock*|*package-lock*yarn.lock*) echo "! 同時有兩種鎖定檔，要確認以哪個套件管理工具為準" ;; esac

echo; echo "## 測試"
spec=$(ls_f '\.(cy|spec|test)\.[cm]?[jt]sx?$|(^|/)__tests__/|Tests?\.cs$')
n=$(printf '%s' "$spec" | grep -c .)
echo "測試檔：$n 個"
printf '%s\n' "$spec" | head -10 | sed '/^$/d;s/^/- /'
[ "$n" = 0 ] && echo "! 沒有測試檔，任何 test 指令都不能當作驗證"
printf '%s\n' "$spec" | while IFS= read -r f; do
  [ -f "$f" ] && grep -qE 'You did it!|My First Test|kitchen sink|learn react' "$f" && echo "! $f 像是框架範本自帶的測試，不是真的測試"
done

echo; echo "## 設定檔（只列鍵的數量）"
{ ls_f '(^|/)(\.env[^/]*|appsettings[^/]*\.json|[Ww]eb[^/]*\.config|[Aa]pp\.config|[^/]*\.pubxml)$'; ls -d .env* 2>/dev/null; } | sort -u | while IFS= read -r f; do
  [ -f "$f" ] || continue
  git ls-files --error-unmatch "$f" >/dev/null 2>&1 && g="已進版控" || g="未進版控"
  k=$(grep -cE '^[A-Za-z_][A-Za-z0-9_]*=|<add |"[^"]+" *:' "$f")
  case "$f" in *sample*|*example*) m="-" ;; *) [ "$g" = "已進版控" ] && m="!" || m="-" ;; esac
  # 範例檔也可能放了真的金鑰：已進版控的檔案一律比對常見憑證格式，只報有沒有，不印值
  w=""
  if [ "$g" = "已進版控" ] && grep -qE 'hooks\.slack\.com/services/T[A-Z0-9]+/B|AIza[0-9A-Za-z_-]{30}|AKIA[0-9A-Z]{16}|gh[pousr]_[0-9A-Za-z]{36}|-----BEGIN [A-Z ]*PRIVATE KEY' "$f"; then
    m="!" w="，含疑似真實金鑰"
  fi
  echo "$m $f：$k 個鍵，$g$w"
done

echo; echo "## CI"
ls_f '^\.(gitea|github)/workflows/|(^|/)(\.gitlab-ci\.yml|azure-pipelines\.yml|Jenkinsfile)$' | sed 's/^/- /'

echo; echo "## 八個點的現況"
echo "4 verify：verify skill $(has .claude/skills/verify/SKILL.md)；run skill $(ls -d .claude/skills/run-*/ 2>/dev/null | paste -sd, - | sed 's/^$/無/')；launch.json $(has .claude/launch.json)"
echo "5 routine：docs/routines $(has docs/routines)"
name=$(basename "$root")
for t in "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/scheduled-tasks/*/SKILL.md; do
  [ -f "$t" ] && grep -qiF -- "$name" "$t" && echo "! 5 routine：既有排程提到這個專案：$t"
done
echo "7 context：.mcp.json $(has .mcp.json)；.codegraph $(has .codegraph)；graphify-out $(has graphify-out)；docs/ai-rules $(has docs/ai-rules)"
echo "8 principles：PRODUCT $(has docs/PRODUCT.md)；DESIGN $(has docs/DESIGN.md)；SECURITY $(has docs/SECURITY.md)"
echo "9 review：REVIEW.md $(has REVIEW.md)；.ai-review.md $(has .ai-review.md)"
echo "既有文件："
ls_f '(^|/)(README|AGENTS|CLAUDE|ARCHITECTURE|CONTRIBUTING)\.md$|^(arc42|docs|doc)/.*\.md$' | grep -v '^docs/ai-rules/' | head -30 | sed 's/^/- /'
