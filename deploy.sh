#!/usr/bin/env bash
# 탄핵소추 지도 사이트 → GitHub Pages 배포 (저장소가 만들어진 뒤 실행)
set -uo pipefail
cd "$(dirname "$0")"

REPO="leeier9700-commits/impeachment-declaration-map"
URL="https://leeier9700-commits.github.io/impeachment-declaration-map/"

git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/${REPO}.git"

echo "[1/4] push main"
git push -u origin main || { echo "PUSH FAILED"; exit 1; }

echo "[2/4] enable Pages (main, /)"
gh api -X POST "repos/${REPO}/pages" -f 'source[branch]=main' -f 'source[path]=/' 2>&1 \
  || gh api -X PUT "repos/${REPO}/pages" -f 'source[branch]=main' -f 'source[path]=/' 2>&1 \
  || gh api -X POST "repos/${REPO}/pages" -H "Accept: application/vnd.github+json" \
       --input - <<< '{"source":{"branch":"main","path":"/"}}' 2>&1

echo "[3/4] build status"
for i in $(seq 1 20); do
  st=$(gh api "repos/${REPO}/pages/builds/latest" --jq '.status' 2>/dev/null)
  echo "  build: ${st:-pending}"
  [ "$st" = "built" ] && break
  sleep 15
done

echo "[4/4] verify ${URL}"
curl -sS -o /tmp/page.html -w "HTTP %{http_code} · %{size_download} bytes\n" "${URL}"
grep -o "<title>[^<]*</title>" /tmp/page.html || true
