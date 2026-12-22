#!/bin/bash
# 在任意 Mac 上编译未签名 IPA（用于 iDroid 安装）
# 用法：把整个 iFlowMusic 文件夹拷到 Mac，终端进入该目录，执行：
#       chmod +x build-local.sh && ./build-local.sh
# 产出：iFlowMusic-unsigned.ipa（就在本目录）
set -e
cd "$(dirname "$0")"

echo "==> 1/4 安装 XcodeGen"
if ! command -v xcodegen >/dev/null 2>&1; then
  brew install xcodegen
fi

echo "==> 2/4 生成 Xcode 工程"
xcodegen generate --spec project.yml

echo "==> 3/4 编译（未签名、无加密）"
xcodebuild \
  -project iFlowMusic.xcodeproj \
  -scheme iFlowMusic \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  IPHONEOS_DEPLOYMENT_TARGET=15.0 \
  build

echo "==> 4/4 打包 IPA"
APP=$(find build/Build/Products/Release-iphoneos -name "iFlowMusic.app" -type d | head -1)
if [ -z "$APP" ]; then
  echo "编译失败：未找到 .app"; exit 1
fi
rm -rf Payload
mkdir -p Payload
cp -R "$APP" Payload/
zip -qry iFlowMusic-unsigned.ipa Payload
ls -lh iFlowMusic-unsigned.ipa
echo "完成！把 iFlowMusic-unsigned.ipa 传到手机用 iDroid 安装即可。"
