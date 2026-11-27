#!/bin/bash
# 회사 개발환경 설치기 입구. 본체는 구글 로그인 뒤 회사 버킷에서 내려받아 실행한다.
#   c=$(curl -fsSL --retry 8 https://raw.githubusercontent.com/tridge-hq/dotfiles-bootstrap/main/install.sh) && bash -c "$c" [-- --check|--yes]
set -euo pipefail

BUCKET=${TRIDGE_BOOTSTRAP_BUCKET:-tridge-mono-bootstrap}
export TRIDGE_BOOTSTRAP_BUCKET=$BUCKET
die() { echo "오류: $*" >&2; exit 1; }
# 429·5xx·연결 오류는 curl이 지수 백오프(1,2,4…초, Retry-After가 있으면 그 값)로 8번 재시도한다.
fetch() { curl -fsSL --retry 8 "$@"; }

[ "$(uname -s)" = Darwin ] || die "macOS 전용입니다."

# 1. Homebrew
brew_env() { for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && { eval "$("$b" shellenv)"; return 0; }; done; return 1; }
command -v brew >/dev/null 2>&1 || brew_env || true
if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew가 없어 설치합니다 (Mac 비밀번호를 물을 수 있습니다)."
  /bin/bash -c "$(fetch https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  brew_env || die "Homebrew 설치 후에도 brew를 찾지 못했습니다."
fi

# 2. gcloud
command -v gcloud >/dev/null 2>&1 || brew install --cask gcloud-cli

# 3. 구글 로그인 (@tridge.com)
acct=$(gcloud auth list --format='value(account)' 2>/dev/null | grep '@tridge\.com$' | head -n1 || true)
if [ -z "$acct" ]; then
  echo "브라우저가 열립니다. @tridge.com 계정으로 구글 로그인하세요."
  gcloud auth login
  acct=$(gcloud auth list --format='value(account)' 2>/dev/null | grep '@tridge\.com$' | head -n1 || true)
fi
[ -n "$acct" ] || die "@tridge.com 계정으로 로그인되지 않았습니다. 다시 실행해 @tridge.com 계정으로 로그인하세요."
export CLOUDSDK_CORE_ACCOUNT=$acct

# 4. 본체 내려받아 실행
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
src=gs://$BUCKET/dotfiles-bootstrap
fail="설치 본체를 읽지 못했습니다 ($acct). @tridge.com 계정이 맞는지 확인하고, 계속 안 되면 관리자에게 이 계정의 버킷 읽기 권한을 요청하세요."
gcloud storage cp "$src/latest.txt" "$tmp/latest.txt" >/dev/null 2>&1 || die "$fail"
ver=$(tr -d '[:space:]' <"$tmp/latest.txt")
case "$ver" in ""|*[!A-Za-z0-9._-]*) die "버전 정보가 올바르지 않습니다. 관리자에게 문의하세요." ;; esac
gcloud storage cp "$src/$ver.tar.gz" "$tmp/body.tar.gz" >/dev/null 2>&1 || die "$fail"
tar -xzf "$tmp/body.tar.gz" -C "$tmp" || die "내려받은 본체를 풀지 못했습니다. 다시 실행하세요."
[ -f "$tmp/body/install.sh" ] || die "내려받은 본체가 올바르지 않습니다. 관리자에게 문의하세요."
bash "$tmp/body/install.sh" "$@"
