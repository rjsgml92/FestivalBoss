# FestivalBoss · 정보실의 절대자

학교 축제용 1:1 보스 게임입니다. 180초 안에 정보실의 절대자를 이기면 통과입니다. Godot 4.8 Standard, Windows.

**플레이**: `build/windows/FestivalBoss.exe`를 열고 Enter. **개발**: `project.godot`을 Godot으로 열고 F5.

## 처음부터 끝까지

| 순서 | 화면 | 길이 | 하는 일 | 코드 |
| --- | --- | --- | --- | --- |
| 1 | 처음 화면 | | 시작, 조작법, 설정 | `scenes/arena/interface.gd`, `booth_menu.gd` |
| 2 | 정보실 가는 길 | 약 35초 | 걸으며 연습 상대 둘로 공격, 패링, 대시를 익힘. START(Enter)를 길게 눌러 건너뜀 | `scripts/gameplay/hall.gd` |
| 3 | 1페이즈, 밤의 전산실 | | 안경 빔, 코드 전송, 오류 구역, 오류 컴파일(끝나면 FIX 발판), 가까이 붙으면 마이크 음파 | `scenes/boss/boss.gd` |
| 4 | 영역 전개 | | 하이라이트 장면 | `scenes/arena/cinematic.gd` |
| 5 | 2페이즈, 하얀 AI실 | | 십자 삭제, 데이터 낙하, 코드 절단, 연속 참격(벨 때마다 다른 쪽에서), 배후 습격(사라졌다 나타나며 세 번) | `boss.gd`, `phase2_melee.gd` |
| 6 | 마지막 일격 | | 시간이 멈추면 공격 한 번 | `scripts/gameplay/finale.gd` |
| 7 | 결과 | | 등급, 오늘 순위. 2페이즈에서 졌으면 2페이즈부터 다시 | `interface.gd` |

선생님 대사는 입장, 영역 전개, 승리 세 곳에만 있습니다(`scenes/arena/cinematic.gd`의 `ENTRANCE`, `DOMAIN_LINE`과 `scripts/gameplay/finale.gd`의 `LINES`). 배경 이야기는 없습니다. 전체 흐름은 `arena.gd`가 이끕니다. 복도 문 뒤의 정보실은 싸우는 방(`scenes/stage25d/classroom.gd`) 그 자체이고, 문의 위치만 `tools/make_hallway.py`와 맞춥니다.

## 조작

| 키보드와 마우스 | 메이크스틱 미니 | 동작 |
| --- | --- | --- |
| WASD | 스틱 | 이동 |
| 좌클릭 유지 | 버튼 5 | 공격(보스 자동 조준) |
| 우클릭 | 버튼 4 | 패링. 머리 옆에 금색 마름모가 뜬 공격만, 하얀 원이 노래질 때 |
| Space | 버튼 1 | 대시 |
| Enter | 버튼 7(START) | 시작, 재도전 |
| Esc · M · F11 | START | 일시 정지 · 음소거 · 전체 화면 |

버튼 번호는 `joy.cpl` 기준이고 `scripts/gameplay/pad.gd`에서 바꿉니다.
**아드레날린**은 폭주 모드에만 있습니다. 보스 옆에 붙어 있으면 차고, 가득 차면 저절로 터져 10초 동안 빨라지고 강해집니다. 맞으면 사라집니다.

## 부스 운영

처음 화면이나 결과 화면에서 **F2**로 난이도를 바꿉니다.

| 난이도 | 받는 피해 | 보스 체력 | 처음 보는 공격은 느리게 | 2페이즈 |
| --- | --- | --- | --- | --- |
| 연습 | ×0.5 | ×0.65 | 예 | 축제와 같음 |
| 축제(기본) | ×0.75 | ×0.78 | 예 | 위 표 |
| 폭주 | ×1.0 | ×0.5 | 아니요 | 칼 공격 다섯 가지와 번개, 검기, 아드레날린 |

- 등급: S는 피격 1회 이하·130초 이내, A는 3회 이하·155초 이내, B는 6회 이하, 나머지는 C. 이어하기로 이기면 최고 B이고 순위에서 빠집니다.
- 처음 화면에서 25초 동안 입력이 없으면 시연이 나옵니다. 아무 키나 누르면 돌아옵니다.
- 점검용 개발자 모드는 처음 화면에서 F2를 폭주 다음으로 한 번 더 누르거나, 아무 때나 Ctrl+F9입니다. `1` 다음 단계(복도와 입장도 넘김), `2` 무적, `3` 엔딩. 쓴 판은 기록되지 않습니다.
- 끝난 판은 `%APPDATA%/Godot/app_userdata/Festival Boss 2.5D/plays3.csv`에 한 줄씩 쌓입니다(이름 같은 개인 정보는 없음). 게임 중에 Excel로 열어 두면 그동안의 판은 기록되지 않으니 복사해서 여세요.
- 번쩍임이 불편한 참가자는 설정의 **섬광 줄이기**를 켜 주세요. `tools/measure_flash.gd`로 화면의 섬광 횟수를 잴 수 있습니다.
- 부스 PC에서는 `godot --path . --script tools/booth_check.gd --windowed`로 프레임, 재시작, 음량을 먼저 확인하세요.

다른 창으로 전환하면 자동으로 멈춥니다. 돌아와서 Esc를 누르면 이어집니다.

- [지난 제작 기록(옛 수치 포함)](docs/night-lab.md)
- [편집용 원본, 음악, 출처](assets/README.md)
- [팀원용 Windows 환경 설정](docs/setup.md) · [역할 분담과 일정](docs/team-plan.md) · [개발 규칙](AGENTS.md)

이 브랜치의 작업 폴더에서 PowerShell을 열고 `.\setup.cmd Check`로 기본 동작을 검사합니다. `.\setup.cmd Editor`로 편집기를 열고 `.\setup.cmd Export`로 실행 파일을 만듭니다. 빌드와 캡처는 Git에서 제외됩니다.
