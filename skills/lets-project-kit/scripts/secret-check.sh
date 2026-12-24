#!/usr/bin/env bash
# 比對產出裡有沒有出現專案設定檔的值。只印鍵名和命中的檔案，不印值。
# 用法：在專案內執行 secret-check.sh <檔案或資料夾>...
# 結束代碼：0 沒有命中、1 有命中、2 用法錯誤或沒有取到任何值
export LC_ALL=C.UTF-8
[ $# -gt 0 ] || { echo "用法：secret-check.sh <檔案或資料夾>..."; exit 2; }
targets=()
for p in "$@"; do [ -e "$p" ] || { echo "找不到 $p"; exit 2; }; targets+=("$(realpath "$p")"); done
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$PWD
cd "$root" || exit 2
conf=(); while IFS= read -r -d '' f; do conf+=("$f"); done < <(
  find . \( -name node_modules -o -name .git -o -name packages -o -name bin -o -name obj -o -name dist \) -prune -o -type f \
    \( -name '.env*' -o -name '.npmrc' -o -iname 'web*.config' -o -iname 'app.config' -o -iname 'appsettings*.json' -o -iname '*.pubxml' \) -size +0c -print0)
out=(); while IFS= read -r -d '' f; do out+=("$f"); done < <(find "${targets[@]}" -type f -print0)
[ ${#conf[@]} -gt 0 ] || { echo "專案裡沒有設定檔可以比對，這次結果不代表安全"; exit 2; }
[ ${#out[@]} -gt 0 ] || { echo "沒有要檢查的檔案"; exit 2; }
awk -v nconf=${#conf[@]} '
function add(k, v,   a, m, i, p, kk, min) {
  m = split(v, a, ";")                       # 連線字串拆成各段
  for (i = 1; i <= m; i++) {
    p = a[i]; kk = k
    if (m > 1 && (e = index(p, "="))) { kk = k "." substr(p, 1, e-1); p = substr(p, e+1) }
    gsub(/^[ \t"\047]+|[ \t"\047]+$/, "", p)
    min = (tolower(kk) ~ /pw|pass|pwd|pd$|secret|token|account|user/) ? 5 : 8
    if (length(p) < min || p ~ /^([Tt]rue|[Ff]alse)$/) continue
    n++; val[n] = p; key[n] = FILENAME " 的 " kk
  }
}
FNR == 1 { fi++; name = "" }
{ sub(/\r$/, "") }
fi <= nconf {
  s = $0
  if (FILENAME ~ /\.env[^\/]*$|\.npmrc$/) {
    if (s !~ /^ *#/ && (e = index(s, "="))) { k = substr(s, 1, e-1); gsub(/ |export /, "", k); add(k, substr(s, e+1)) }
    next
  }
  if (FILENAME ~ /\.json$/) {
    while (match(s, /"[^"]+" *: *"[^"]*"/)) {
      t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
      split(t, q, "\""); add(q[2], q[4])
    }
    next
  }
  while (match(s, /[A-Za-z]+="[^"]*"/)) {      # XML 屬性
    t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
    split(t, q, "\""); at = tolower(q[1]); sub(/=$/, "", at)
    if (at == "key" || at == "name") name = q[2]
    else if (at == "value" || at == "connectionstring") add(name, q[2])
    else if (at == "password" || at == "username") add(at, q[2])
  }
  if (match($0, /<[A-Za-z]*([Uu]ser[Nn]ame|[Pp]assword)>[^<]+/)) { t = substr($0, RSTART, RLENGTH); sub(/^[^>]*>/, "", t); add("帳密元素", t) }
  next
}
{ for (i = 1; i <= n; i++) if (index($0, val[i]) && !((i, FILENAME) in seen)) { seen[i, FILENAME] = 1; hit++; print "命中：" key[i] " → " FILENAME ":" FNR } }
END {
  print "比對 " n+0 " 個值，命中 " hit+0 " 次"
  if (!n) { print "沒有取到任何值，這次結果不代表安全"; exit 2 }
  exit (hit > 0)
}' "${conf[@]}" "${out[@]}"
