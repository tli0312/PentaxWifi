#!/bin/bash
# Launch the tether GUI in USB mode from an already-built dist/ directory.
#
# Note: this expects PentaxWifi.jar and bin/ to sit side by side, which is how
# build.xml's -post-compile target lays out dist/. From a source checkout, use
# ../run.sh instead - it builds if needed and installs the native sidecar.
chmod +x ./bin/usb_interface_macos64
java -jar PentaxWifi.jar usb
