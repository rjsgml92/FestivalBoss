# 첫 판 공동 테스트

## 단톡에 공유하기

> 첫 판은 `codex/first-playable`에서 같이 해보자. GitHub Desktop에서 내 변경이 있으면 먼저 저장하고 **Fetch origin → Current branch → codex/first-playable**을 선택해 줘. 이미 받았으면 **Pull origin**까지 해 줘. Godot 4.8에서 project.godot 열고 F5! 한 판은 피하면서 패턴 세 개를 보고, 다음 판은 이겨 보자. 각자 맡은 내용을 아래에서 복사해서 자기 AI에 보내 줘. 막히면 화면이나 오류 한 줄을 보내 줘.

## siuai287 · 보스 패턴 검토용 AI 프롬프트

```text
나는 FestivalBoss 보스 담당이야. Windows, Godot 4.8 Standard를 사용해.
먼저 로컬 저장소의 AGENTS.md를 읽고 git status와 현재 커밋을 확인해. 저장소가 없으면 https://github.com/rjsgml92/FestivalBoss 를 GitHub Desktop으로 clone하도록 도와줘. 작업 중인 변경은 보존해. CLI 접근이 없으면 한 번에 한 단계씩 안내해.
첫 판 브랜치 codex/first-playable을 fetch해서 읽어 줘. 아직 원격에 없으면 아래 세 패턴의 예고·회피법·회복 시간을 비교할 표부터 채팅에 만들어 줘.
브랜치를 받았으면 프로젝트 루트에서 .\setup.cmd Check를 실행하고 resources/patterns 안의 세 .tres와 보스 로직을 읽어. F5로 실제 플레이하면서 ① 45도 안경 빔의 양쪽 회전과 대시 회피 ② 코드 전송의 옆걸음 회피와 우클릭 반사 후 보스 정지 ③ 오류 구역의 경고 칸과 실제 판정, 중복 피격을 확인하게 도와줘.
내 관찰과 코드에서 읽은 값, 아직 확인 못 한 점을 구분해. 각 패턴의 실제 수치와 불편한 이유, 다음에 한 가지씩 바꿔 볼 수치를 채팅으로 정리해 줘. 지금은 검토만 해. 첫 판이 main에 병합되고 팀이 합의하면 최신 main에서 codex/boss-tuning을 만들고 resources/patterns/ 안의 합의된 수치만 수정해. push와 PR은 내가 승인한 뒤 진행해.
```

## gaclass384 · 첫 플레이와 아트용 AI 프롬프트

```text
나는 FestivalBoss 플레이테스트 담당이고 개발이 처음이야. 한 번에 한 단계씩 도와줘. 로컬 저장소가 있으면 AGENTS.md부터 읽어 줘. 없으면 GitHub Desktop으로 https://github.com/rjsgml92/FestivalBoss 를 clone하는 것부터 도와줘.
기존 작업을 보존하고 GitHub Desktop에서 Fetch origin → Current branch → codex/first-playable 선택, Godot 4.8 Standard에서 project.godot 열기 → F5까지 안내해. 브랜치가 아직 없으면 아래 테스트표를 채팅으로 먼저 만들어 줘.
① WASD 이동과 Space 대시 ② 좌클릭 조준 공격 ③ 우클릭으로 코드 반사 ④ 빔 35·코드 30·오류 구역 25의 한 번당 HP 감소 ⑤ 보스 HP 0 승리와 내 HP 0 패배 ⑥ 결과에서 Enter 후 양쪽 HP 100, 3분, 남은 공격 없음. 처음엔 공격하지 않고 세 패턴을 관찰해. 매번 내가 직접 본 결과를 물어보고 버전, 재현 순서, 기대, 실제, 미확인 항목을 정리해 줘.
남는 시간에 16×16 픽셀 방패 아이콘을 민트·흰색·남색 세 색과 투명 배경으로 그릴 수 있게 격자 시안 하나를 채팅에 보여 줘. 첫 판이 main에 병합된 후에 내 요청이 있으면 최신 main에서 codex/hud-icon을 만들어 assets/sprites/ui/parry.png만 제작해. 게임 파일 수정, push나 PR은 별도 요청을 기다려. 마지막에 팀 단톡에 보낼 관찰 결과를 세 줄로 정리해 줘.
```

## 팀장 · 합치는 순서

첫 판 PR에서 테스트 결과를 확인하고 수정한 뒤 승인받아 Squash merge한다. 두 팀원 모두 최신 main에서 새 브랜치를 만든다. 패턴 수치와 아이콘은 각자의 PR로 받고, HUD 연결과 게임 동작 확인은 통합 담당이 한다.
