# 야간 전산실 에셋

- `sprites/night_lab.aseprite`는 Aseprite에서 열어 바닥, 벽, 가구, 조명을 따로 편집할 수 있는 원본입니다. 합성한 `night_lab.png`는 Godot에서 3배로 확대합니다.
- `audio/*.wav`는 이 프로젝트를 위해 합성한 44.1 kHz, 모노, 16비트 효과음입니다. Audacity에서 각각을 별도 트랙으로 가져와 길이와 피크를 비교한 뒤 WAV로 내보내면 같은 파일명으로 게임에서 교체할 수 있습니다.
- 이미지와 효과음은 팀 제작물로, 외부 게임에서 가져온 파일은 없습니다.
- 생성 원본은 `tools/make_night_lab.py`에 있습니다. Python과 Pillow가 필요합니다.
