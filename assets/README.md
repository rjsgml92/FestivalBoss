# 야간 전산실의 그림과 소리

## 그림 원본

`sprites/` 아래의 같은 이름을 가진 `.aseprite`와 PNG가 한 쌍입니다. 도트는 직접 만든 픽셀과 레이어를 프로그램으로 배치해 두 포맷으로 저장했습니다. 좌표는 왼쪽 위를 (0, 0)으로 셉니다.

| 파일명 | 프레임 한 칸 | 레이어와 프레임 | 기준점 |
| --- | --- | --- | --- |
| `instructor` | 64×64 | 5층, 8열. 대기 두 장, 빔, 마이크, 경직, 양손 시전, 타이핑 두 장 | 발 중앙 (32, 60) |
| `student` | 40×40 | 3층, 8열 × 3행. 앞, 오른쪽, 뒤. 왼쪽은 좌우 반전. 각 행은 대기 두 장, 걷기 두 장, 공격, 대시, 패링, 피격 | 발 중앙 (20, 36) |
| `terminal` | 36×38 | 대표 PC 소품 1층, 한 장 | 소품 시안 |
| `after_hours`, `ai_chamber` | 640×360 | 각각 5층. 바닥, 벽, 모니터와 화분, 조명, 앞쪽 난간 | 왼쪽 위에서 3배 확대 |

선생님의 머리카락은 **Side part** 레이어 하나로 분리했습니다. 안경과 눈은 **Face and glasses**에 있습니다. 머리카락을 바꾸면 여덟 프레임을 함께 확인하세요. 편집 후 같은 크기와 열 수로 PNG를 다시 내보냅니다. `tools/check_pixel_art.gd`는 현재 저장한 RGBA 셀 구조를 읽어 레이어를 합성하고 PNG의 각 칸과 일치하는지 비교합니다. Aseprite에서 다시 저장해 구조가 바뀐 경우 실제 에디터로도 확인하세요.

기존 `night_lab`은 초기 시안입니다. `tools/make_night_lab.py`는 그 초기 맵만 다시 만듭니다. 실전 배경은 두 새 맵입니다. `instructor_portrait.png`는 타이틀과 체력 바에 쓰는 별도 일러스트입니다. 원본 인물 사진이나 실명, 목소리는 게임에 넣지 않았습니다.

## After the Last Bell

이 PC의 편집본은 `build/After-the-Last-Bell.aup4`와 `build/RedCompile-SFX.aup4`입니다. Audacity 4.0에서 여섯 음악 트랙과 열네 효과음을 각 프로젝트에 불러와 저장했습니다. 효과음 프로젝트는 처음부터 전부 겹쳐 있으므로 재생 전에 듣고 싶은 트랙의 S 버튼으로 솔로를 켜세요. WAV만 필요하면 `build/After-the-Last-Bell-stems.zip`을 쓰세요. 기존 `NightLab` 이름의 편집본은 이전 시안입니다.

팀용으로 만든 오리지널 전투곡입니다. 150 BPM, 4/4, 32마디, 51.2초입니다. 48 kHz 스테레오 16비트 WAV 두 개를 같은 시점에 시작합니다. `night_lab_bgm.wav`가 기본곡이고 `overclock.wav`는 AI실에서 더하는 기타, 타악기와 화음입니다. 두 파일의 전체 길이와 반복 지점을 같게 유지하세요. 경고와 패링 순간에 음악을 7 dB 낮춥니다.

| 44.1 kHz 모노 효과음 | 게임에서 쓰이는 순간 |
| --- | --- |
| `warning`, `beam` | 일반 경고 두 번과 안경 빔 발사 |
| `swing`, `strike`, `hit` | 휘두르기, 공격이 닿은 순간, 플레이어 피격 |
| `packet`, `parry` | 금색 코드 예고와 반사 성공 |
| `typing`, `compile` | 빨간 코드 입력과 3회 발사 |
| `fix`, `burst` | 수정 키 등장과 반격 |
| `override`, `clear`, `retry` | 공간 전환, 승리, 재시도 |

Python에 NumPy와 SciPy가 있는 환경에서 아래 명령으로 작업본을 다시 만들 수 있습니다. 첫 두 명령은 현재 WAV를 덮어쓰므로 수동 편집본은 먼저 보존하세요.

```powershell
python tools/make_night_lab_music.py --stems .godot/bell-stems
python tools/make_round_cues.py
python tools/check_round_audio.py
```

Audacity에서 `.godot/bell-stems`의 여섯 파일을 모두 0초에 맞춥니다. 기본곡을 내보낼 때 `overclock`만 음소거하고, 추가 트랙은 `overclock`을 솔로로 내보냅니다. 전체 길이는 각각 2,457,600 샘플입니다. 효과음은 한 번에 한 트랙만 솔로로 듣습니다. 게임용 WAV는 위 생성기로 만든 합성음이며 레퍼런스 게임의 녹음이나 샘플을 사용하지 않았습니다.

## 출처와 재현 정보

- 한글 글꼴은 [갈무리11 Bold](https://github.com/quiple/galmuri/tree/71e1cacf1437a11220307120e63e30bc275312d4)입니다. 원본과 함께 [SIL OFL 1.1](fonts/OFL.txt)을 보존합니다.
- 배경, 전투 캐릭터, 이펙트, 악보와 합성음은 이 프로젝트에서 제작했습니다. [참고 자료와 실제 반영 내용](../docs/night-lab.md)을 따로 기록했습니다.
- 타이틀 초상화는 사용자가 제공한 참고 자료와 이전의 가상 캐릭터 시안을 바탕으로 내장 image_gen의 투명 배경 편집 기능으로 제작했습니다. 아래는 마지막 수정에 사용한 지시문입니다.

```text
Use case: stylized-concept, character revision. Redraw the character portrait in image 1 for our original Korean school computer lab boss game. Keep its bold low-res pixel art technique, square game portrait composition, red and blue rim lights on the navy instructor jacket with a red ID lanyard. Completely replace the face and hairstyle. Reference 2 gives the soft everyday Korean facial proportions, sleepy kind eyes, ordinary approachable look, rounded cheeks and small natural closed smile. Reference 3 has the schoolteacher's overall face and expression. The new character is an adult teacher around 32. He is gentle, a little shy and endearingly ordinary. Round broad face without a pointed chin, fair very light ivory skin with faint pink cheek pixels and muted natural pink shadows. No tan/orange skin. No cocky smirk, no chiseled features or model jaw, no arched eyebrows. Face nearly straight to camera, upright. MOST important are two striking perfectly circular round dark metal wire rim glasses (Harry-style round geometry, lens height equals width, two full circles, transparent lenses). Both round rims clearly visible, small friendly eyes visible, soft straight eyebrows. Second crucial detail: black short natural Korean hair with an ASYMMETRICAL 7:3 SIDE PART above one eye, one big section swept towards the left and smaller section swept right. A wide area of visible pale forehead from part down to brows, much MORE forehead than either photo. No bangs covering the middle of the forehead, no central hanging locks. Rounded soft fluffy hair silhouette, no gel. Aim for an expressive, cute old-school 16-bit JRPG pixel portrait, with crisp large square stepped pixel clusters, deliberate hard contours and simple flat limited palette. No antialiased airbrush. One bust full hair to chest filling square with both shoulders to bottom edge. Completely transparent background. No text, no labels, no spark over eyes, no extra features.
```
