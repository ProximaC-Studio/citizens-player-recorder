#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${PAPER_API_CLASSPATH:?Set PAPER_API_CLASSPATH to the Paper API, its dependencies, Denizen and Citizens, or use gradle build.}"
rm -rf build/classes
mkdir -p build/classes build/libs
javac --release 21 -encoding UTF-8 -cp "$PAPER_API_CLASSPATH" -d build/classes $(find src/main/java -name '*.java')
cp -R src/main/resources/. build/classes/
jar --create --file "build/libs/citizens-recorder-states-${1:-$(sed -n "s/^version: //p" src/main/resources/plugin.yml)}.jar" -C build/classes .
