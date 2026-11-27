# dotfiles-bootstrap

새 맥(신규 입사자 포함)에 회사 개발환경을 까는 한 줄 설치기의 **공개 입구**다. 이 레포에는 설치 내용도 비밀값도 없다. 입구는 Homebrew와 gcloud를 확인하고 구글 로그인(@tridge.com)을 시킨 뒤, 회사 버킷에서 본체를 내려받아 실행한다.

## 설치

터미널에서 한 줄을 실행한다.

```bash
c=$(curl -fsSL --retry 3 https://raw.githubusercontent.com/tridge-hq/dotfiles-bootstrap/main/install.sh) && bash -c "$c"
```

직접 다운로드가 실패하면 Git으로 설치기를 받을 수 있다.

새 맥에서 macOS 명령줄 도구 설치 창이 뜨면 설치 완료 후 아래 명령을 실행한다.

```bash
bootstrap_dir=$(mktemp -d) &&
git clone --depth 1 https://github.com/tridge-hq/dotfiles-bootstrap.git "$bootstrap_dir" &&
bash "$bootstrap_dir/install.sh"
```

옵션은 본체로 그대로 전달된다. 미리보기는 끝에 `--check`, 묻지 않고 진행은 `--yes`. 입구 자체는 `--check`에서도 gcloud 설치와 로그인을 한다(본체를 받으려면 필요).

```bash
bootstrap_dir=$(mktemp -d) &&
git clone --depth 1 https://github.com/tridge-hq/dotfiles-bootstrap.git "$bootstrap_dir" &&
bash "$bootstrap_dir/install.sh" --check
```

## 본체를 못 읽을 때

"설치 본체를 읽지 못했습니다" 메시지가 나오면 로그인한 계정이 @tridge.com인지 확인하고, 그래도 안 되면 관리자에게 버킷 읽기 권한을 요청한다.

## 운영자용

이 레포에는 입구(`install.sh`, 이 README)만 있다. 본체 소스와 게시 스크립트는 사내 비공개 레포에서 관리하고, 회사 버킷에 올려 둔 버전을 입구가 내려받는다.
