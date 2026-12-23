# 야간 전산실의 그림과 소리

## 그림 원본

`sprites/` 아래의 같은 이름을 가진 `.aseprite`와 PNG가 한 쌍입니다. 도트는 직접 만든 픽셀과 레이어를 프로그램으로 배치해 두 포맷으로 저장했습니다. 좌표는 왼쪽 위를 (0, 0)으로 셉니다.

| 파일명 | 프레임 한 칸 | 레이어와 프레임 | 기준점 |
| --- | --- | --- | --- |
| `instructor` | 64×64 | 5층, 8열. 대기 두 장, 빔, 마이크, 경직, 양손 시전, 타이핑 두 장 | 발 중앙 (32, 60) |
| `duelist` | 48×48 | 4층, 14열 × 3행. 앞, 오른쪽, 뒤. 왼쪽은 좌우 반전. 각 행은 대기 두 장, 걷기 두 장, 첫 베기, 대시, 패링, 피격, 되베기, 내딛는 베기, 무릎 짚기, 누움 A·B, 넘어짐. 누움과 넘어짐은 앞모습을 돌리거나 기울인 셀이라 세 행이 같음 | 발 중앙 (24, 44) |
| `prism_edge` | 64×23 | 검신, 단순한 손잡이 가드, 새김무늬 3층. 게임에서는 손잡이를 중심으로 회전 | 손잡이 (8, 11), 끝 (63, 11) |
| `student` | 40×40 | 초기 학생 시안 3층, 8열 × 3행. 비교용으로만 보존 | 발 중앙 (20, 36) |
| `terminal` | 36×38 | 대표 PC 소품 1층, 한 장 | 소품 시안 |
| `after_hours`, `ai_chamber` | 640×360 | 각각 5층. 바닥, 벽, 모니터와 화분, 조명, 앞쪽 난간 | 왼쪽 위에서 3배 확대 |

학생은 작은 가방, 짙은 교복, 머리, 셔츠와 넥타이를 레이어로 나누었습니다. `tools/draw_duelist.gd`는 도트 배열로 학생과 검의 원본과 PNG를 다시 만듭니다. 수작업 편집본을 보존한 뒤에만 실행하세요. 무기는 `scripts/gameplay/blade_fx.gd`가 손 위치와 방향에 따라 회전시킵니다. 검의 얇은 궤적은 공격 반경 225와 좌우 58도에서 계산합니다.

선생님의 머리카락은 **Side part** 레이어 하나로 분리했습니다. 안경과 눈은 **Face and glasses**에 있습니다. 머리카락을 바꾸면 여덟 프레임을 함께 확인하세요. 편집 후 같은 크기와 열 수로 PNG를 다시 내보냅니다. `tools/check_pixel_art.gd`는 현재 저장한 RGBA 셀 구조를 읽어 레이어를 합성하고 PNG의 각 칸과 일치하는지 비교합니다. Aseprite에서 다시 저장해 구조가 바뀐 경우 실제 에디터로도 확인하세요.

기존 `night_lab`은 초기 시안입니다. `tools/make_night_lab.py`는 그 초기 맵만 다시 만듭니다. 실전 배경은 두 새 맵입니다. `instructor_portrait.png`는 타이틀과 체력 바에 쓰는 별도 일러스트입니다. 원본 인물 사진이나 실명, 목소리는 게임에 넣지 않았습니다.

## 보스 발동음

`python tools/make_boss_audio.py`로 보스 오디오와 학생 피격 WAV 16개를 다시 만듭니다. 안경 빔은 충전, 발사, 지속, 종료를 각자 내보냅니다. 공격 이벤트와 재생 시점은 `scenes/boss/boss.gd`와 `arena.gd`에서 확인할 수 있습니다. 생성 전에 작업 중인 WAV가 있으면 복사해 두세요.

## 학생 효과음 (쓰러짐, 회복)

`python tools/make_player_cues.py`로 영역 전개 충격파에 쓰러질 때의 네 소리와 회복음을 다시 만듭니다. 모두 48 kHz 모노 합성음입니다.

| 파일 | 순간 |
| --- | --- |
| `down_slide` | 3 kHz 크랙 10 ms와 800 → 300 Hz로 내려가는 미끄러짐 |
| `down_thud` | 90 → 50 Hz 몸통 쿵과 옷 소리, 작은 파편 틱 |
| `down_dazed` | 1.8/2.2 kHz 사각파 칩 다섯 번, −24 dBFS |
| `down_rise` | 600/1200 Hz 포먼트 숨소리와 발 딛는 소리 |
| `heal` | D장조로 올라가는 FM 종 네 음, 위로 쓸어 올리는 바람 소리, 고역 반짝임 |

## After the Last Bell

처음 14개 효과음과 1페이즈 음악의 이전 편집본은 `build/After-the-Last-Bell.aup4`와 `build/RedCompile-SFX.aup4`입니다. Audacity 4.0에서 여섯 음악 트랙과 열네 효과음을 각 프로젝트에 불러와 저장했습니다. 효과음 프로젝트는 처음부터 전부 겹쳐 있으므로 재생 전에 듣고 싶은 트랙의 S 버튼으로 솔로를 켜세요. 현재 버전의 새 편곡과 효과음은 `build/After-the-Last-Bell-stems.zip`에 WAV로 모았습니다. Audacity에서 **파일 → 가져오기 → 오디오**로 열어 각 트랙을 0초에 맞추세요. 기존 `NightLab` 이름의 편집본은 이전 시안입니다.

보스전 음악은 `python tools/make_boss_music.py`로 만드는 오리지널 합성곡 두 곡입니다. 샘플이나 다른 게임의 녹음은 쓰지 않았습니다. 모두 48 kHz 스테레오 16비트 WAV이며 Godot 가져오기 설정에 루프 시작점이 들어 있습니다.

| 파일 | 쓰이는 때 | 구성 |
| --- | --- | --- |
| `night_exam.wav` "야간 실기" | 1페이즈 | 128 BPM, D단조(♭2 색채), 64마디 120초, 5마디(360000 샘플)부터 반복. 드롭 D 더블 기타 리프(곡에서 가장 큰 소리), 톱니+사각 베이스, 펄스 리드, "오" 모음 패드, 칩 아르페지오. 인트로 → A ×2 → 하프타임 B → A′ → 브레이크 → 빌드 → 턴어라운드. −16 LUFS |
| `system_override.wav` "SYSTEM OVERRIDE" | 2페이즈 | 앞 3.44초는 영역 전개용 스팅어(저음 드론, 빨라지는 심장 박동, 라이저, 0.14초 정적). 그 뒤 150 BPM D 프리지안 도미넌트 48마디, 9마디(779520 샘플)부터 반복. 더블 기타 갤럽(가장 큰 소리), 영역 전개와 겹치는 첫 박에만 나오는 피킹 하모닉스 "쯔앙"과 밝은 리드(싸우는 동안에는 공격 소리로 들려서 뺌), FM 베이스 갤럽, 사이드체인, FM 리드, 일곱 목소리 "아" 합창, 사이렌 리드, 필터 빌드, 클라이맥스. −15 LUFS |
| `override_final.wav` | 2페이즈 마지막 30초 | 같은 길이와 루프 지점의 추가층: 32분 하이햇과 리드 한 옥타브 아래 겹침 |
| `power_down.wav` | 영역 전개 시작 | 1페이즈 곡이 꺼질 때의 낮은 전원 차단음 |

게임에서는 1페이즈 곡만 재생합니다. 보스의 첫 체력바가 다 닳으면 1페이즈 곡이 0.45초 동안 테이프가 멈추듯 느려지며 사라집니다. 전환 0.5초에 2페이즈 곡이 시작되어 3.94초 영역 전개 충격파와 드롭이 정확히 겹칩니다. 남은 시간이 30초가 되면 다음 마디선에서 클라이맥스(1페이즈는 49마디 빌드, 2페이즈는 33마디)로 건너뜁니다. 이미 브레이크·빌드·클라이맥스 구간이면 건너뛰지 않습니다. 경고와 패링 순간에는 음악을 7 dB 낮추지만 영역 전개 중에는 낮추지 않습니다. 이전 150 BPM E단조 곡 세 개(`night_lab_bgm`, `dual_core`, `overclock`)는 원본 버전(`codex/night-lab`)에 그대로 있습니다.

| 44.1 kHz 모노 효과음 | 게임에서 쓰이는 순간 |
| --- | --- |
| `lock_on`, `rush`, `cut` | 코드 절단의 점점 빨라지는 다섯 번의 금속음, 돌진, 베기 |
| `pulse`, `fall` | 마이크의 낮은 세 박자, 낙하 직전 하행음 |
| `warning`, `beam` | 일반 경고 두 번과 안경 빔 발사 |
| `swing`, `strike`, 각 `_2`, `_3` | 휘두르기 3종을 바꾸어 쓰고 명중한 경우에만 같은 틱에 금속 긁힘을 더함 |
| `hit` | 플레이어 피격 |
| `packet`, `parry` | 금색 코드 예고와 반사 성공 |
| `typing`, `compile` | 빨간 코드 입력과 3회 발사 |
| `fix`, `burst` | 수정 키 등장과 반격 |
| `override`, `clear`, `retry` | 공간 전환, 승리, 재시도 |

Python에 NumPy와 SciPy가 있는 환경에서 아래 명령으로 작업본을 다시 만들 수 있습니다. 모두 현재 WAV를 덮어쓰므로 수동 편집본은 먼저 보존하세요. 음악을 다시 만든 뒤 루프 지점이 바뀌었다면 각 `.wav.import`의 `edit/loop_begin`도 맞추세요.

```powershell
python tools/make_boss_music.py
python tools/make_round_cues.py
python tools/make_combat_audio.py
python tools/make_player_cues.py
```

효과음은 한 번에 한 트랙만 솔로로 듣습니다. 게임용 WAV는 위 생성기로 만든 합성음이며 레퍼런스 게임의 녹음이나 샘플을 사용하지 않았습니다.

## 출처와 재현 정보

- 한글 글꼴은 [갈무리11 Bold](https://github.com/quiple/galmuri/tree/71e1cacf1437a11220307120e63e30bc275312d4)입니다. 원본과 함께 [SIL OFL 1.1](fonts/OFL.txt)을 보존합니다.
- 배경, 전투 캐릭터, 이펙트, 악보와 합성음은 이 프로젝트에서 제작했습니다. [참고 자료와 실제 반영 내용](../docs/night-lab.md)을 따로 기록했습니다.
- 타이틀 초상화는 사용자가 제공한 참고 자료와 이전의 가상 캐릭터 시안을 바탕으로 내장 image_gen의 투명 배경 편집 기능으로 제작했습니다. 아래는 마지막 수정에 사용한 지시문입니다.

```text
Use case: stylized-concept, character revision. Redraw the character portrait in image 1 for our original Korean school computer lab boss game. Keep its bold low-res pixel art technique, square game portrait composition, red and blue rim lights on the navy instructor jacket with a red ID lanyard. Completely replace the face and hairstyle. Reference 2 gives the soft everyday Korean facial proportions, sleepy kind eyes, ordinary approachable look, rounded cheeks and small natural closed smile. Reference 3 has the schoolteacher's overall face and expression. The new character is an adult teacher around 32. He is gentle, a little shy and endearingly ordinary. Round broad face without a pointed chin, fair very light ivory skin with faint pink cheek pixels and muted natural pink shadows. No tan/orange skin. No cocky smirk, no chiseled features or model jaw, no arched eyebrows. Face nearly straight to camera, upright. MOST important are two striking perfectly circular round dark metal wire rim glasses (Harry-style round geometry, lens height equals width, two full circles, transparent lenses). Both round rims clearly visible, small friendly eyes visible, soft straight eyebrows. Second crucial detail: black short natural Korean hair with an ASYMMETRICAL 7:3 SIDE PART above one eye, one big section swept towards the left and smaller section swept right. A wide area of visible pale forehead from part down to brows, much MORE forehead than either photo. No bangs covering the middle of the forehead, no central hanging locks. Rounded soft fluffy hair silhouette, no gel. Aim for an expressive, cute old-school 16-bit JRPG pixel portrait, with crisp large square stepped pixel clusters, deliberate hard contours and simple flat limited palette. No antialiased airbrush. One bust full hair to chest filling square with both shoulders to bottom edge. Completely transparent background. No text, no labels, no spark over eyes, no extra features.
```

`instructor_rig.png`: `instructor.png`를 몸, 머리, 팔로 나눈 부품입니다. `tools/make_teacher_rig.py`가 만들며, 중간 팔과 든 팔만 같은 색으로 새로 그렸습니다. 스킬별 동작은 `scripts/gameplay/teacher_rig.gd`에 있습니다.

`thunder.wav`, `storm_rise.wav`: 최종 문제의 번개와 고조음입니다. `tools/make_storm_audio.py`로 직접 합성했습니다(고정 시드, 외부 샘플 없음).

`strike_heavy.wav`: 3타의 무게를 더하는 저음입니다(`tools/make_player_cues.py`).

`ending_theme.wav`, `last_breath.wav`, `final_slash.wav`: `tools/make_final_audio.py`로 보스곡과 같은 합성기를 써서 직접 만들었습니다. 엔딩 곡의 마지막 화음은 합격 도장에 맞춰져 있습니다.

`finisher_cut.wav`, `domain_shatter.wav`: `tools/make_ending_audio.py`로 직접 합성한 원본입니다(고정 시드, 외부 샘플 없음).

**정보실 가는 길.** `assets/models/hallway.glb`와 `assets/sprites/hall/*.png`는 `python tools/make_hallway.py`(Blender 5.2, Pillow 필요)가 만듭니다. 손으로 고치려면 `assets/models/source/hallway.blend`를 Blender로 열어 같은 이름의 glb로 내보내세요(이미지 제외). 스크립트를 다시 돌리면 손으로 고친 내용은 덮어씁니다. 학교 복도를 걸으며 찍은 영상을 보고 배치만 참고한 오리지널이고, 영상과 실제 포스터, 사람은 들어 있지 않습니다.
