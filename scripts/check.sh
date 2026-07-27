#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h:h}"

plutil -lint "$project_dir/App/Info.plist"
plutil -lint "$project_dir/App/BiliLiveCaption.entitlements"
plutil -lint "$project_dir/Extension/Info.plist"
plutil -lint "$project_dir/Extension/BiliLiveCaptionExtension.entitlements"
node --check "$project_dir/Extension/Resources/background.js"
node --check "$project_dir/Extension/Resources/caption-logic.js"
node --check "$project_dir/Extension/Resources/content.js"
node --check "$project_dir/Extension/Resources/popup.js"
node "$project_dir/tests/caption-logic.test.mjs"

if command -v xcrun >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1; then
  xcrun swiftc -frontend -parse "$project_dir"/App/*.swift "$project_dir"/Shared/*.swift
  xcrun swiftc -frontend -parse "$project_dir"/Extension/SafariWebExtensionHandler.swift "$project_dir"/Shared/SharedConfig.swift
  print "Swift 源码语法检查通过。"
fi

if command -v xcodegen >/dev/null 2>&1 && command -v xcodebuild >/dev/null 2>&1; then
  cd "$project_dir"
  xcodegen generate
  xcodebuild \
    -project BiliLiveCaption.xcodeproj \
    -scheme BiliLiveCaption \
    -configuration Debug \
    -derivedDataPath "$project_dir/DerivedData" \
    CODE_SIGNING_ALLOWED=NO \
    build
else
  print "已跳过完整 Swift 编译：需要安装 Xcode 与 XcodeGen。"
fi
