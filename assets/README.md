# 야간 전산실 에셋

- `sprites/night_lab.aseprite`는 Aseprite에서 열어 바닥, 벽, 가구, 조명을 따로 편집할 수 있는 원본입니다. 합성한 `night_lab.png`는 Godot에서 3배로 확대합니다.
- `audio/*.wav`의 예고·휘두르기·패링·피격 파일은 44.1 kHz, 모노, 16비트 효과음입니다. Audacity에서 길이와 피크를 편집한 뒤 WAV로 내보내면 같은 파일명으로 게임에서 교체할 수 있습니다.
- `audio/night_lab_bgm.wav`는 128 BPM, 24마디, 45초 길이의 48 kHz 스테레오 반복곡입니다. 예고음과 패링음이 재생될 때 음악이 잠깐 줄어듭니다.
- 이미지와 오디오는 이 프로젝트용으로 새로 제작했습니다.
- 생성 원본은 `tools/make_night_lab.py`에 있습니다. Python과 Pillow가 필요합니다.
- BGM 편집용 트랙을 만들려면 프로젝트 폴더에서 `python tools/make_night_lab_music.py --stems .godot/audacity-stems`를 실행합니다. NumPy가 필요합니다. Audacity에서 네 WAV를 함께 가져오면 리듬, 베이스, 건반, 멜로디가 각각 0초부터 시작합니다. 전체 45초를 48 kHz 스테레오 WAV로 내보내 루프 길이를 유지합니다.
