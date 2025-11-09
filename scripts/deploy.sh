#!/bin/bash

##
# CloudGaze Deployment Script
# Deploys all components: Cloud Functions, Mobile App, ESP32
##

set -e  # Exit on error

echo "================================"
echo "CloudGaze Deployment Script"
echo "================================"
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}→ $1${NC}"
}

# Check prerequisites
print_info "Checking prerequisites..."

if ! command -v firebase &> /dev/null; then
    print_error "Firebase CLI not found. Install it with: npm install -g firebase-tools"
    exit 1
fi

if ! command -v flutter &> /dev/null; then
    print_error "Flutter not found. Install from: https://flutter.dev"
    exit 1
fi

if ! command -v pio &> /dev/null; then
    print_error "PlatformIO not found. Install from: https://platformio.org"
    exit 1
fi

print_success "All prerequisites found"
echo ""

# Deploy Cloud Functions
print_info "Deploying Cloud Functions..."
cd cloud_functions
firebase deploy --only functions
if [ $? -eq 0 ]; then
    print_success "Cloud Functions deployed"
else
    print_error "Cloud Functions deployment failed"
    exit 1
fi
cd ..
echo ""

# Build Mobile App (optional - usually done separately)
read -p "Build and install mobile app? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_info "Building mobile app..."
    cd mobile_app
    flutter pub get
    flutter build apk --release
    print_success "Mobile app built (APK at: mobile_app/build/app/outputs/flutter-apk/app-release.apk)"
    cd ..
fi
echo ""

# Flash ESP32 (optional - requires connected ESP32)
read -p "Flash ESP32 firmware? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_info "Flashing ESP32..."
    cd esp32_controller
    pio run --target upload
    if [ $? -eq 0 ]; then
        print_success "ESP32 flashed successfully"
    else
        print_error "ESP32 flash failed"
    fi
    cd ..
fi
echo ""

print_success "Deployment complete!"
echo ""
echo "Next steps:"
echo "1. Update mobile app with new Cloud Function URLs (lib/config/firebase_config.dart)"
echo "2. Install mobile app on device"
echo "3. Test end-to-end system"
