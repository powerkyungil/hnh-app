#!/usr/bin/env bash
# 직원에게 나눠줄 APK를 만든다. 서명 키와 카카오 키는 저장소에 올리지 않는다.
#   android/key.properties  서명 키 정보
#   android/kakao.json      {"KAKAO_KEY": "네이티브 앱 키"}
# 추가 옵션은 flutter에 그대로 전달한다. 예: tool/build-apk.sh --dart-define=API_URL=http://localhost:3000
set -euo pipefail
cd "$(dirname "$0")/.."
for file in android/key.properties android/kakao.json; do
  [ -f "$file" ] || { echo "$file 파일이 필요합니다." >&2; exit 1; }
done
# 카카오맵은 x86_64를 지원하지 않는다.
flutter build apk --release --target-platform android-arm,android-arm64 \
  --dart-define-from-file=android/kakao.json "$@"
version="$(sed -n 's/^version: \(.*\)+.*/\1/p' pubspec.yaml)"
mv build/app/outputs/flutter-apk/app-release.apk "build/hnh-$version.apk"
echo "완료: build/hnh-$version.apk"
