#!/bin/zsh
# Builds a universal (Apple silicon + Intel) Battery.app and zips it for a GitHub release.
set -e
cd "$(dirname "$0")"
./build.sh
swift build -c release -j 2 --triple arm64-apple-macosx14.0
swift build -c release -j 2 --triple x86_64-apple-macosx14.0
lipo -create -output build/Battery.app/Contents/MacOS/Battery \
    .build/arm64-apple-macosx/release/Battery \
    .build/x86_64-apple-macosx/release/Battery
codesign --force --sign - build/Battery.app
rm -f build/Battery.zip
ditto -c -k --keepParent build/Battery.app build/Battery.zip
echo "OK: build/Battery.zip"
