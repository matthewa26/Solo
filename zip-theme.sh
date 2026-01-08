#!/bin/bash

# Script to create a Ghost theme zip file for upload
# Excludes development files and git repository
# Automatically increments build number in version

THEME_NAME="massively-ghost-theme"
PACKAGE_JSON="package.json"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}Creating Ghost theme zip file...${NC}"

# Read current version from package.json
if [ ! -f "$PACKAGE_JSON" ]; then
    echo -e "${YELLOW}✗ Error: $PACKAGE_JSON not found${NC}"
    exit 1
fi

# Extract current version
CURRENT_VERSION=$(grep -o '"version": "[^"]*"' "$PACKAGE_JSON" | cut -d'"' -f4)

if [ -z "$CURRENT_VERSION" ]; then
    echo -e "${YELLOW}✗ Error: Could not read version from $PACKAGE_JSON${NC}"
    exit 1
fi

echo -e "${BLUE}Current version: ${CURRENT_VERSION}${NC}"

# Increment build number (patch version)
# Split version into major.minor.patch
IFS='.' read -ra VERSION_PARTS <<< "$CURRENT_VERSION"
MAJOR=${VERSION_PARTS[0]}
MINOR=${VERSION_PARTS[1]}
PATCH=${VERSION_PARTS[2]}

# Increment patch/build number
NEW_PATCH=$((PATCH + 1))
NEW_VERSION="${MAJOR}.${MINOR}.${NEW_PATCH}"

echo -e "${BLUE}Bumping version to: ${NEW_VERSION}${NC}"

# Update version in package.json
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS uses BSD sed
    sed -i '' "s/\"version\": \"${CURRENT_VERSION}\"/\"version\": \"${NEW_VERSION}\"/" "$PACKAGE_JSON"
else
    # Linux uses GNU sed
    sed -i "s/\"version\": \"${CURRENT_VERSION}\"/\"version\": \"${NEW_VERSION}\"/" "$PACKAGE_JSON"
fi

# Use consistent zip filename (version is in package.json for Ghost to read)
ZIP_FILE="${THEME_NAME}.zip"

# Remove old zip if it exists
if [ -f "$ZIP_FILE" ]; then
    echo -e "${YELLOW}Removing existing $ZIP_FILE...${NC}"
    rm "$ZIP_FILE"
fi

# Create zip file excluding:
# - Git files (.git, .gitignore)
# - Development files (node_modules, .map files, etc.)
# - The zip file itself
# - Shell scripts
# - Any backup files

zip -r "$ZIP_FILE" . \
    -x "*.git*" \
    -x ".gitignore" \
    -x "node_modules/*" \
    -x "*.map" \
    -x "*.sh" \
    -x "*.backup" \
    -x "docker-compose.yml" \
    -x "nginx-ghost.conf" \
    -x "SETUP_INSTRUCTIONS.md" \
    -x "${ZIP_FILE}" \
    -x "*.DS_Store" \
    -x "*.log" \
    > /dev/null 2>&1

if [ $? -eq 0 ]; then
    # Get file size
    FILE_SIZE=$(du -h "$ZIP_FILE" | cut -f1)
    echo -e "${GREEN}✓ Successfully created ${ZIP_FILE}${NC}"
    echo -e "${GREEN}  Build version: ${NEW_VERSION} (in package.json)${NC}"
    echo -e "${GREEN}  File size: ${FILE_SIZE}${NC}"
    echo -e "${GREEN}  Ready to upload to Ghost!${NC}"
    echo -e "${BLUE}  Ghost will display version ${NEW_VERSION} when uploaded${NC}"
else
    echo -e "${YELLOW}✗ Error creating zip file${NC}"
    # Restore original version on error
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s/\"version\": \"${NEW_VERSION}\"/\"version\": \"${CURRENT_VERSION}\"/" "$PACKAGE_JSON"
    else
        sed -i "s/\"version\": \"${NEW_VERSION}\"/\"version\": \"${CURRENT_VERSION}\"/" "$PACKAGE_JSON"
    fi
    exit 1
fi

