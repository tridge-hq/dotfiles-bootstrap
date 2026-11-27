#!/bin/bash
# 입구 한 줄 명령의 종료코드 회귀 테스트.
# 검증하는 것: (1) curl 영구 실패 시 한 줄 전체가 0이 아닌 코드로 끝난다,
# (2) 성공 시 스크립트가 정상 실행되고 인수(-- --check)가 전달된다.
# bash 3.2·5 및 shellcheck 0.11 통과. 네트워크는 127.0.0.1만 쓴다.
set -u

unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY all_proxy no_proxy NO_PROXY


pass=0 fail=0
ok() { pass=$((pass + 1)); echo "ok - $*"; }
bad() { fail=$((fail + 1)); echo "not ok - $*" >&2; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"; kill "$srv_pid" 2>/dev/null' EXIT

stub=$tmp/stub.sh
{
  # shellcheck disable=SC2016
  echo 'printf %s "$*" >"$MARK_FILE"'
} >"$stub"
mark=$tmp/mark

# 성공 케이스용 로컬 서버 (포트 0 = 임의 할당)
srv_log=$tmp/srv.log
python3 -m http.server 0 --bind 127.0.0.1 --directory "$tmp" >"$srv_log" 2>&1 &
srv_pid=$!
url=
for _ in 1 2 3 4 5 6 7 8 9 10; do
  port=$(sed -n 's/.*port \([0-9]*\).*/\1/p' "$srv_log" | tail -n1)
  [ -n "$port" ] && { url="http://127.0.0.1:$port/stub.sh"; break; }
  sleep 0.2
done
[ -n "$url" ] || { echo "FATAL: 로컬 서버 기동 실패" >&2; exit 1; }

refused=http://127.0.0.1:1/absent.sh  # 접속 거부 → curl exit 7

# 1) 새 형태: curl 영구 실패 → 한 줄 전체가 0이 아님
if c=$(curl -fsSL --retry 1 "$refused") && bash -c "$c"; then
  bad "새 형태가 curl 실패를 성공으로 뭉개었다"
else
  rc=$?
  if [ "$rc" -ne 0 ]; then ok "새 형태 curl 실패 → exit $rc"; else bad "exit 0"; fi
fi

# 2) 구 형태(구멍 문서화): 빈 스크립트 실행으로 exit 0이 된다
if bash -c "$(curl -fsSL --retry 1 "$refused" 2>/dev/null)"; then
  ok "구 형태는 알려진 구멍대로 exit 0 (개선 동기)"
else
  bad "구 형태가 0이 아니다 — 구멍이 이미 막혔으면 헤더/README 갱신"
fi

rm -f "$mark"
if sh -c "c=\$(curl -fsSL --retry 1 '$url') && MARK_FILE='$mark' bash -c \"\$c\" -- --check"; then
  if [ "$(cat "$mark" 2>/dev/null)" = "--check" ]; then
    ok "성공 실행 + 인수 전달(--check)"
  else
    bad "실행됐으나 인수가 전달되지 않음: $(cat "$mark" 2>/dev/null)"
  fi
else
  bad "성공 URL에서 한 줄이 실패"
fi

# 4) 성공 + 인수 없음
rm -f "$mark"
if MARK_FILE=$mark sh -c "c=\$(curl -fsSL --retry 1 '$url') && MARK_FILE='$mark' bash -c \"\$c\""; then
  if [ ! -s "$mark" ]; then ok "성공 실행 + 인수 없음"; else bad "인수 없음인데 인수가 남음: $(cat "$mark")"; fi
else
  bad "성공 URL에서 한 줄이 실패(인수 없음)"
fi

echo "1..4  passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
