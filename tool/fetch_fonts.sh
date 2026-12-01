#!/usr/bin/env bash
# 고운바탕·고운돋움 글꼴(SIL OFL)을 Google Fonts 저장소에서 받아 assets/fonts 에 둡니다.
set -euo pipefail
mkdir -p assets/fonts
base=https://raw.githubusercontent.com/google/fonts/main/ofl
curl -fsSL "$base/gowunbatang/GowunBatang-Regular.ttf" -o assets/fonts/GowunBatang-Regular.ttf
curl -fsSL "$base/gowunbatang/GowunBatang-Bold.ttf" -o assets/fonts/GowunBatang-Bold.ttf
curl -fsSL "$base/gowundodum/GowunDodum-Regular.ttf" -o assets/fonts/GowunDodum-Regular.ttf
curl -fsSL "$base/gowunbatang/OFL.txt" -o assets/fonts/OFL.txt
ls -l assets/fonts
