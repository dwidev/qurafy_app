#!/bin/sh

# Tentukan flavor berdasarkan Configuration (Debug-uat, Release-uat, etc)
if [ -z "$FLAVOR" ]; then
    if echo "$CONFIGURATION" | grep -iq "uat"; then
        FLAVOR="uat"
    else
        FLAVOR="prod"
    fi
fi

SOURCE_PLIST="${SRCROOT}/Firebase/${FLAVOR}/GoogleService-Info.plist"
TARGET_PLIST="${BUILT_PRODUCTS_DIR}/${PRODUCT_NAME}.app/GoogleService-Info.plist"

if [ -f "$SOURCE_PLIST" ]; then
    echo "Copying Firebase config for flavor: $FLAVOR"
    cp "$SOURCE_PLIST" "$TARGET_PLIST"
    cp "$SOURCE_PLIST" "${SRCROOT}/Runner/GoogleService-Info.plist"
else
    echo "Warning: $SOURCE_PLIST not found. Fallback to Runner/GoogleService-Info.plist if exists."
fi
