# 팀원용 Windows 환경 설정

## 1. 도구 설치

| 도구 | 누가 쓰나요? | 왜 쓰나요? |
|---|---|---|
| Godot 4.8 Stable Standard (Windows x86_64) | 전원 | 같은 버전이어야 씬을 열고 저장했을 때 결과가 일치합니다. |
| Git 또는 GitHub Desktop | 전원 | 각자의 작업을 브랜치에 저장하고 GitHub에서 합칩니다. CLI가 처음이면 GitHub Desktop으로 시작하세요. |
| Codex CLI 또는 Codex 앱 | 개발 담당, 필요할 때 팀원 2 | 변경을 검토하고 로그를 확인합니다. 각자 로그인합니다. |
| GitHub CLI `gh` | 저장소 관리자에게 권장 | 로그인과 저장소 상태를 터미널에서 확인합니다. |
| Node.js 22 LTS | npm 방식으로 Codex CLI나 Godot MCP를 설치하는 사람 | 두 도구의 설치와 MCP 실행에 사용합니다. |
| Figma, Audacity, 픽셀 편집기 | 맡은 작업에 따라 | 화면 시안, 효과음, 그림을 만들 때 설치합니다. |

설치 링크는 [Godot 4.8 Stable Standard](https://godotengine.org/download/archive/4.8-stable/), [Git for Windows](https://git-scm.com/install/windows), [GitHub Desktop](https://desktop.github.com/), [GitHub CLI](https://cli.github.com/), [Node.js](https://nodejs.org/en/download), [Codex CLI](https://developers.openai.com/codex/cli/)입니다. Godot ZIP을 풀 때 일반 실행 파일과 이름이 `_console.exe`로 끝나는 파일을 같은 폴더에 둡니다.

## 2. GitHub 초대를 수락하고 프로젝트 받기

1. GitHub 계정을 만들거나 로그인하고, 저장소 소유자가 보낸 초대를 수락합니다.
2. **GitHub Desktop**에서 **File → Clone repository**를 선택하고 `FestivalBoss`를 내려받습니다. 처음 한 번 로컬 폴더를 지정하면 됩니다.
3. **PowerShell을 쓰는 경우** 아래 예시의 `OWNER`를 저장소 주소의 소유자명으로 바꾸세요.

   ```powershell
   git clone https://github.com/OWNER/FestivalBoss.git
   cd FestivalBoss
   git status
   ```

4. Git에서 작성자 정보가 필요하면 프로젝트 폴더에서 `git config user.name "GitHub 사용자명"`과 `git config user.email "GitHub 설정에 나오는 noreply 주소"`를 실행합니다. GitHub Desktop 사용자는 계정 설정에서 확인할 수 있습니다. 이 정보가 있어야 커밋 작성자가 표시됩니다.

## 3. Godot 실행과 기본 검사

1. Godot 프로젝트 관리자에서 **Import**를 누르고 내려받은 폴더의 `project.godot`을 선택합니다.
2. 편집기에서 **F5**로 첫 판을 실행합니다. WASD 이동, Space 대시, 좌클릭 조준 공격, 우클릭 코드 패링을 시험하세요. 방어막이 꺼지면 공격하고 결과 화면에서 Enter로 재시작합니다. [친구별 테스트 안내](first-playable.md)
3. 터미널에서 점검하려면 프로젝트 폴더에서 아래 명령을 실행합니다.

   ```powershell
   .\setup.cmd Check
   .\setup.cmd Editor
   ```

   `Check`는 에셋을 가져오고 화면을 띄우지 않은 채 프로젝트를 120프레임 실행합니다. 종료 코드와 Godot 로그의 오류를 확인합니다. `Editor`는 화면과 조작을 직접 확인할 수 있게 에디터를 엽니다. `Check`가 실패하면 메시지에 나온 `.godot/festival-*.log`를 함께 확인하세요.

4. ZIP으로 직접 설치한 Godot를 찾지 못하면 같은 PowerShell에서 실제 경로를 지정하고 다시 실행합니다.

   ```powershell
   $env:GODOT_PATH = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
   .\setup.cmd Path
   .\setup.cmd Check
   ```

   이 경로 설정은 현재 PowerShell에 적용됩니다. CLI 동작은 [Godot 4.8 명령줄 문서](https://docs.godotengine.org/en/4.8/tutorials/editor/command_line_tutorial.html)를 참고하세요.

## 4. Codex CLI와 선택 도구인 Godot MCP

Codex는 프로젝트 폴더에서 실행하면 `AGENTS.md`의 팀 규칙을 참고할 수 있습니다. Godot MCP는 Codex가 Godot 버전과 씬 목록 등을 직접 조회할 수 있게 돕습니다. 에디터, 기본 검사, Windows 빌드는 Godot만으로 실행할 수 있습니다.

```powershell
npm.cmd install -g @openai/codex
codex.cmd --version
codex.cmd login
```

MCP가 필요한 사람은 프로젝트 폴더에서 아래를 실행합니다. Godot 설치 경로가 자동으로 잡히지 않으면 먼저 위의 `GODOT_PATH`를 지정하세요.

```powershell
$engine = .\setup.cmd Path
if ($LASTEXITCODE -ne 0) { throw 'Godot 경로를 먼저 설정하세요.' }
npm.cmd install --prefix .godot/mcp --ignore-scripts --no-audit --no-fund --save-exact @coding-solo/godot-mcp@0.1.1
if ($LASTEXITCODE -ne 0) { throw 'MCP 설치가 실패했습니다.' }
$server = (Resolve-Path '.godot/mcp/node_modules/@coding-solo/godot-mcp/build/index.js').Path
$node = (Get-Command node.exe).Source
codex.cmd mcp add festival-godot --env "GODOT_PATH=$engine" -- $node $server
codex.cmd mcp list
```

Codex를 새로 열고 `/mcp`에서 연결 상태를 확인하세요. 이어서 “`festival-godot`의 `get_godot_version`과 `get_project_info`로 현재 프로젝트를 읽어 줘”를 실행해 Godot 4.8과 프로젝트 이름 `FestivalBoss`를 확인합니다. `.godot` 폴더를 지웠거나 프로젝트 경로를 옮겼다면 MCP도 다시 설치하고 등록합니다. 같은 이름의 등록 항목을 교체할 때는 `codex.cmd mcp remove festival-godot` 후 다시 추가하세요. [Coding-Solo 저장소](https://github.com/Coding-Solo/godot-mcp) · [Codex MCP 문서](https://learn.chatgpt.com/docs/extend/mcp?surface=cli)

## 5. Windows 실행 파일 만들기

1. 빌드를 담당할 PC의 Godot에서 **Editor → Manage Export Templates**를 열고 4.8 Stable용 Standard 템플릿을 설치합니다. 수동 설치가 필요하면 [4.8 다운로드 페이지](https://godotengine.org/download/archive/4.8-stable/)의 Export templates → Standard로 받은 `.tpz`를 선택합니다.
2. 프로젝트 폴더에서 `.\setup.cmd Export`를 실행합니다. 또는 에디터의 **Project → Export**에서 **Windows Desktop**을 선택하고 Export Project를 누릅니다.
3. `build/windows/FestivalBoss.exe`를 실행합니다. 부스 PC에서는 빈 폴더에 EXE를 복사하고 인터넷을 끈 상태에서 실행과 재시작을 확인합니다. `build/`는 로컬 빌드 폴더입니다. [Godot 4.8 Windows 내보내기](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_windows.html)

## 저장소 관리자용 첫 설정

- GitHub에서 `FestivalBoss`를 **Private**으로 만들고 빈 저장소로 시작합니다. 기본 브랜치는 `main`입니다. 팀 합의 후 검증한 첫 커밋을 연결하고 push합니다.
- **Settings → Collaborators**에서 두 팀원의 사용자명을 각각 추가합니다. 수락을 확인한 뒤 각 팀원이 GitHub Desktop에서 clone하고 연습 브랜치를 올려 봅니다. [공동 작업자 초대](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository)
- **Settings → General → Pull Requests**에서 Squash merging을 사용합니다. 비공개 저장소에서 브랜치 보호가 지원되는 요금제라면 `main`에 PR과 승인 1개를 요구합니다. GitHub Free 개인 비공개 저장소라면 같은 흐름을 팀 규칙으로 운영합니다. [브랜치 보호 지원 범위](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)
- 터미널에서 로그인 문제를 점검할 때는 `gh auth status`를 사용합니다. 다시 로그인해야 하면 `gh auth login --hostname github.com --git-protocol https --web`로 본인 브라우저에서 인증합니다.
