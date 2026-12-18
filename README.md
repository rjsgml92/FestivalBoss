# FestivalBoss

학교 정보 동아리 축제용 1페이즈 테스트 버전입니다. F5로 실행하고 WASD로 움직여 시작하세요. 180초 안에 보스 HP를 0으로 만들면 성공입니다.

안경 빔은 Space로 대시하고, 보라색 코드가 닿기 직전에 우클릭하면 반사되어 공격 기회가 길어집니다. 오류 구역은 발밑의 흰 점이 표시된 칸 밖으로 나가면 피할 수 있습니다. 방어막이 꺼지면 보스 쪽으로 마우스를 조준하고 좌클릭을 누르세요. 길게 눌러도 발사됩니다. 결과 화면에서는 Enter로 재시작합니다.

- [단톡 공유 문구와 두 팀원의 AI 프롬프트](docs/first-playable.md)
- [팀원용 Windows 환경 설정](docs/setup.md)
- [역할 분담, 브랜치, 7일 일정](docs/team-plan.md)
- [개발 규칙](AGENTS.md)

프로젝트 폴더의 PowerShell에서 `.\setup.cmd Check`로 기본 동작을 확인하고 `.\setup.cmd Editor`로 Godot 편집기를 엽니다. 설치 경로를 직접 지정하는 방법은 환경 설정 문서에 있습니다.

첫 판 규칙 검사는 기본 검사를 통과한 뒤 아래 명령으로 실행합니다.

```powershell
$engine = .\setup.cmd Path
& $engine --headless --path . --script tests/first_playable.gd --fixed-fps 60
```
