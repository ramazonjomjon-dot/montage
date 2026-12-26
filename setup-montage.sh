#!/usr/bin/env bash
# Установка и проверка: FFmpeg, yt-dlp, Whisper, Remotion, HyperFrames (Ubuntu/Debian)
ROOT="$HOME/montage"; mkdir -p "$ROOT"; cd "$ROOT" || exit 1
LOG="$ROOT/install.log"; : > "$LOG"
RESULT=()
check() { # имя, команда
  echo "Проверяю: $1 ..."
  if bash -c "$2" >>"$LOG" 2>&1; then RESULT+=("OK      $1"); else RESULT+=("ОШИБКА  $1"); fi
}

echo "1/5 Системные пакеты..."
sudo apt-get update >>"$LOG" 2>&1
sudo apt-get install -y ffmpeg python3-venv espeak-ng libnss3 libdbus-1-3 libatk1.0-0 \
  libatk-bridge2.0-0 libgbm-dev libxrandr2 libxkbcommon-dev libxfixes3 libxcomposite1 \
  libxdamage1 libpango-1.0-0 libcairo2 libcups2 >>"$LOG" 2>&1
sudo apt-get install -y libasound2t64 >>"$LOG" 2>&1 || sudo apt-get install -y libasound2 >>"$LOG" 2>&1

echo "2/5 Node.js 22+..."
if [ "$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)" -lt 22 ]; then
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
  [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" && nvm install 22 >>"$LOG" 2>&1
fi

echo "3/5 yt-dlp и Whisper (несколько минут)..."
python3 -m venv "$ROOT/venv" && . "$ROOT/venv/bin/activate"
pip install -U pip yt-dlp >>"$LOG" 2>&1
pip install torch --index-url https://download.pytorch.org/whl/cpu >>"$LOG" 2>&1
pip install openai-whisper >>"$LOG" 2>&1

echo "4/5 Remotion..."
mkdir -p "$ROOT/remotion-test/src" && cd "$ROOT/remotion-test"
[ -f package.json ] || npm init -y >>"$LOG" 2>&1
npm install remotion @remotion/cli react react-dom >>"$LOG" 2>&1
cat > src/index.jsx <<'JSX'
import React from 'react';
import {registerRoot, Composition, AbsoluteFill} from 'remotion';
const Test = () => (
  <AbsoluteFill style={{background: '#111', color: '#fff', fontSize: 70, justifyContent: 'center', alignItems: 'center'}}>
    Remotion работает
  </AbsoluteFill>
);
registerRoot(() => <Composition id="Test" component={Test} width={720} height={1280} fps={30} durationInFrames={60} />);
JSX

echo "5/5 HyperFrames..."
cd "$ROOT"
[ -d hyperframes-test ] || npx -y hyperframes init hyperframes-test --non-interactive --example blank >>"$LOG" 2>&1

check FFmpeg "cd '$ROOT' && ffmpeg -y -f lavfi -i testsrc=size=720x1280:rate=30:duration=2 -pix_fmt yuv420p ffmpeg-test.mp4"
check yt-dlp "yt-dlp --version"
check Whisper "cd '$ROOT' && espeak-ng -w speech.wav 'Hello, this is a test' && whisper speech.wav --model tiny --language en --fp16 False --output_format srt && grep -qi test speech.srt"
check Remotion "cd '$ROOT/remotion-test' && npx remotion render src/index.jsx Test out.mp4 && test -s out.mp4"
check HyperFrames "cd '$ROOT/hyperframes-test' && npx -y hyperframes render -o out.mp4 && test -s out.mp4"

echo; echo "===== ИТОГ ====="; printf '%s\n' "${RESULT[@]}"
echo "Папка: $ROOT   Журнал: $LOG"
