#!/bin/bash
set -e

APP_NAME="DeepPet"
APP_DIR="${APP_NAME}.app"
MACOS_DIR="${APP_DIR}/Contents/MacOS"
RESOURCES_DIR="${APP_DIR}/Contents/Resources"

echo "==> Compiling Swift source (Target: macOS 12+ universal compatibility)..."
mkdir -p .cache/clang .cache/swift
swiftc -O -target arm64-apple-macos12.0 -module-cache-path .cache/swift -Xcc -fmodules-cache-path=.cache/clang PluginStore.swift GatewayMonitor.swift AppCore.swift SetupWizardWindow.swift AppDelegate.swift main.swift -o "${APP_NAME}"

echo "==> Creating App Bundle structure..."
mkdir -p "${MACOS_DIR}"
mkdir -p "${RESOURCES_DIR}"

mv "${APP_NAME}" "${MACOS_DIR}/"
cp Info.plist "${APP_DIR}/Contents/"
cp AppIcon.icns "${RESOURCES_DIR}/"
cp cat_frame_*.png "${RESOURCES_DIR}/" 2>/dev/null || true
cp cat_offline.png "${RESOURCES_DIR}/" 2>/dev/null || true

echo "==> Signing App Bundle..."
codesign --force --deep --sign - "${APP_DIR}"

echo "==> Build complete: ${APP_DIR}"
