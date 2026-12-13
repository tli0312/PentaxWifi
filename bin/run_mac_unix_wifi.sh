#!/bin/bash
# Launch the tether GUI in Wi-Fi mode from an already-built dist/ directory.
#
# Note: this expects PentaxWifi.jar to sit alongside it, which is how build.xml's
# -post-compile target lays out dist/. From a source checkout, use ../run.sh instead.
java -jar PentaxWifi.jar
