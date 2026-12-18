# FestivalBoss — 개발 규칙

## 프로젝트 목표
- 학교 정보 동아리 축제용 오리지널 1:1 보스 도전 게임. 최대 180초, 빠른 재시작, Windows 오프라인 실행.
- 정보실의 스승을 뛰어넘는 가상의 실력 시험. 실제 선생님의 이름·모습·음성 사용 전 동의를 얻고, 유쾌한 비폭력적 연출과 추상적인 판정으로 표현한다.
- 2D 3/4뷰(비스듬히 내려다보는 그림), 픽셀 아트, 8방향 이동. 실제 3D/아이소메트릭 좌표계는 초기 범위에서 제외.
- 적용 전 확정할 기획: 상호 액션 방식과 회피 중심 방식의 비중, 조작키, 보스 패턴, 난이도, 화면 디자인. 기존 코드를 완성품으로 보지 않는다.
- 7일 안에 완성할 한 개 아레나, 한 명의 보스, 두 페이즈를 우선한다. 새 콘텐츠는 핵심 플레이 검증 뒤 추가한다.

## 기술 스택
- 현재 설치 확인된 Godot 4.8 Stable Standard + GDScript, Compatibility 렌더러. 팀원은 동일 버전을 사용한다.
- Codex CLI/앱을 주 개발 에이전트로 사용. Godot CLI로 실행/테스트/빌드. Godot 에디터로 시각적 확인과 아트 튜닝.
- Coding-Solo/godot-mcp는 선택적 어댑터. 패키지와 지원 기능을 공식 저장소에서 확인하고 검토된 버전으로 고정한 다음 연결한다. MCP가 없어도 모든 필수 작업을 CLI로 수행할 수 있어야 한다. 문서는 설치 엔진 버전과 일치하는 Godot 공식 문서를 사용한다.
- Git + 협업 시 GitHub PR/Issues. Aseprite는 스프라이트, Figma는 화면 시안, Audacity는 사운드, Blender는 특별히 필요할 때 배경 시안·렌더링에만 사용.
- 현재 내부 해상도 640x360은 검증용. 960x540과 비교해 캐릭터 크기·경고 표시 가독성·FHD 정수 확대를 검토한다. Nearest 필터, 60Hz 고정 물리 처리. 화면 해상도와 월드 이동 단위는 구분한다.

## 구조 — 구현하면서 필요한 것부터 생성
- scenes/arena: 고정 카메라, 바닥 TileMapLayer, 벽, Actors, VFX, HUD CanvasLayer.
- scenes/player, scenes/boss: 재사용 가능한 개별 씬. CharacterBody2D motion_mode FLOATING, 발 위치가 노드 원점. 이동용 충돌과 도전 피격 영역 분리.
- Actors에 Y Sort Enabled, 동일 정렬 그룹 안에서 발 위치로 정렬. 바닥/경고/효과/HUD는 별도 레이어.
- scripts/gameplay: 플레이어 상태, 보스 상태, 패턴 실행, 판정, 라운드 흐름. 기능별로 작은 책임을 가진 노드/컴포넌트 사용. 불필요한 범용 프레임워크 금지.
- resources/patterns: Custom Resource(.tres)로 준비/활성/회복 시간, 범위, 페이즈, 반복 등의 조절값 저장.
- assets/sprites, assets/audio, assets/fonts: 실제 사용 에셋 및 라이선스 기록. 픽셀 이미지 원본과 내보낸 PNG의 크기/프레임/발 기준점 규격 통일.
- tests/: 빠른 스모크 테스트와 게임 규칙 테스트. 외부 GDScript 테스트 도구는 4.8 호환성을 확인한 후 필요할 때만 추가.
- tools/: 반복 실행/검증 명령을 스크립트로 정리.

## 게임 규칙 및 구현 원칙
- InputMap으로 move_up/down/left/right, dodge, interact/attack(기획 확정 시), heal(채택 시) 등을 정의. 키 직접 검사에 의존하지 않는다. 입력 버퍼와 대시 방향 고정 여부는 플레이테스트로 조정.
- 플레이어는 이동/회피/행동/피격/종료의 명시적 상태 전환. 같은 틱에 양립할 수 없는 행동이 활성화되지 않게 한다.
- 보스는 대기/선택/예고/활성/회복/페이즈 전환/종료 상태. 경고 표시와 실제 판정은 동일한 데이터로 생성. 반복 방지, 시드 기반 난수, 빈틈 보장.
- 판정 활성화와 종료는 고정 물리 틱의 명시적 상태/시간으로 관리. AnimationPlayer는 모션 및 시각적 동기화에 활용. 충돌 속성 변경이 물리 콜백 중 발생할 경우 set_deferred 사용.
- 예시 충돌 레이어: 1 World, 2 PlayerBody, 3 BossBody, 4 PlayerHurtbox, 5 BossHurtbox. 이동 몸체와 판정 센서는 분리. Hitbox는 필요한 상대 Hurtbox만 mask로 감지.
- 한 행동이 동일 대상에 잘못 여러 번 적용되지 않도록 행동 ID/대상 기록 사용. 회피 무적은 피해 처리 함수에서도 상태로 검증. 체력/집중력 수치 상한과 하한 보장.
- 라운드 180초 시간은 명확한 단일 소유자(GameSession)에서 관리. 전역 time_scale로 타이머나 판정을 훼손하지 않는다. 재시작 시 노드·시그널·시간·패턴·입력 상태를 초기화한다.
- HUD는 CanvasLayer에 두고 변경 신호를 통해 반영. 기록 저장은 user://, 오프라인으로 동작.
- 실제 게임 규칙과 시각 연출의 가독성을 우선한다. 과도한 플래시·진동 및 판독이 어려운 효과는 줄인다.

## 검증 및 협업
- 한 작업 내 변경 범위를 작게 유지: 계획 → 변경 → diff 점검 → 리소스 import → headless 실행 → 규칙 테스트 → 화면 수동 확인 → 검증된 변경 커밋.
- 실행 바이너리 경로는 환경에서 검색하고, Windows에서는 Godot console 바이너리를 우선 사용. 현재 설치 경로는 C:/Users/User/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe.
- 기본 CLI: godot --headless --path . --import ; godot --headless --path . --quit-after 120. 실제 명령에는 확인된 exe 경로를 사용. 셸 종료 코드 외에도 SCRIPT ERROR, ERROR 로그를 확인하고 권한 문제와 게임 오류를 구분한다.
- 실제 조작, 충돌, 다중 피격 방지, 페이즈 전환, 재시작, 3분 종료, 오프라인 실행 검증. headless 성공만으로 화면 품질/플레이 완성으로 선언하지 않는다.
- Windows export templates와 preset을 준비하고, 4일 차 이전 첫 배포 빌드 테스트를 목표로 한다. 느린 학교 PC 또는 실제 부스 PC에서 60FPS 및 반복 실행 확인. 최종일에는 콘텐츠를 고정한다.
- Git에 .godot/, build/ 및 비밀 설정 제외. .gd/.tscn/.tres/.uid 등 필요 원본 파일 보존. 커밋 전에 변경 diff 검토. 원격 push, 저장소 공개 및 충돌하는 동료 변경 덮어쓰기는 별도 합의 없이 하지 않는다.
- 여러 AI가 같은 파일을 동시에 수정하지 않게 하고, 팀 작업은 독립된 씬/브랜치에 배정한다. 최종 상태와 남은 결함을 정확히 보고한다.

## 마일스톤
1. 기획 확정 및 입력/조작 프로토타입, Git 기준 버전 확보.
2. 가상 도전 판정, 회피, 상태 시스템과 테스트용 아레나 완성.
3. 보스 핵심 패턴 2~3개, 1페이즈, 결과 및 재시작 루프.
4. 버티컬 슬라이스(아트/음향/UI 일부 완성), Windows 첫 배포 검증.
5. 2페이즈와 조절값, 최종 캐릭터·교실 배경 적용.
6. 외부 플레이테스트, 난이도 조정, 성능 및 접근성 확인.
7. 버그 수정, 최종 빌드와 백업, 실제 부스의 반복 운영 테스트.
