# FestivalBoss · 정보실의 절대자

학교 축제에서 180초 안에 두 번의 실기 시험을 통과하는 1인용 Windows 게임입니다. 이 작업 폴더는 `codex/night-lab` 버전입니다.

**바로 플레이**하려면 `build/windows/FestivalBoss.exe`를 열고 Enter를 누르세요. 빌드가 없는 개발 PC에서는 이 폴더의 `project.godot`을 Godot 4.8 Standard로 열고 F5를 누르세요. 전투는 `arena.tscn`에서 시작합니다.

| 입력 | 동작 |
| --- | --- |
| WASD 또는 방향키 | 8방향 이동 |
| Space | 이동 방향으로 대시. 멈춰 있으면 바라보는 방향으로 대시 |
| 마우스 왼쪽 | 커서 쪽으로 근접 공격. 누르고 있으면 연속 공격 |
| 마우스 오른쪽 | 금색 코드가 닿을 때 패링. 반사된 코드가 보스에 맞으면 1.3초 동안 반격 |
| Esc · M · F11 | 일시 정지 또는 재개 · 음소거 전환 · 전체 화면 전환 |
| Enter | 시작 또는 결과 화면에서 바로 재도전 |

빨간 선이 그어지면 선 사이에 서세요. 세 번의 발사가 끝나면 바닥에 민트색 **FIX** 키가 나타납니다. 2.8초 안에 밟으면 보스에게 200 피해가 들어갑니다. 보스 체력이 500 이하가 되면 같은 전산실이 하얀 AI실로 변합니다. 거기서 체력을 0까지 낮추면 승리합니다.

- [현재 버전의 제작 기록과 플레이테스트](docs/night-lab.md)
- [편집용 원본, 음악, 출처](assets/README.md)
- [팀원용 Windows 환경 설정](docs/setup.md) · [역할 분담과 일정](docs/team-plan.md) · [개발 규칙](AGENTS.md)

이 브랜치의 작업 폴더에서 PowerShell을 열고 `.\setup.cmd Check`로 기본 동작을 검사합니다. `.\setup.cmd Editor`로 편집기를 열고 `.\setup.cmd Export`로 실행 파일을 만듭니다. 빌드와 캡처는 Git에서 제외됩니다.
