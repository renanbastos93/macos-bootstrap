#!/usr/bin/env bash
#
# macos.sh — sane macOS preferences for a new machine
# --------------------------------------------------------------------
# Curated set (derived from Vitor Leal's dotfiles, without the personal
# keyboard tweaks). It changes SYSTEM PREFERENCES — review it first.
#
# Usage:
#   bash macos.sh
#
# Almost everything is a reversible "defaults write". Some items need sudo.
set -euo pipefail

echo "==> Applying macOS preferences (may ask for your admin password)"

# Ask for the admin password once and keep sudo alive while the script runs
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

###############################################################################
# Interface (UI/UX)                                                           #
###############################################################################

# Dark appearance
defaults write NSGlobalDomain AppleInterfaceStyle -string "Dark"

# Show scroll bars when scrolling
defaults write NSGlobalDomain AppleShowScrollBars -string "WhenScrolling"

# Expand the save and print panels by default
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true

# Save to disk (not iCloud) by default
defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false

# Check for software updates daily
defaults write com.apple.SoftwareUpdate ScheduleFrequency -int 1

# Turn off automatic substitutions that get in the way when coding
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false   # smart quotes
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false    # smart dashes
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false      # auto-capitalization
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false  # autocorrect
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false  # period on double space

###############################################################################
# Keyboard and language                                                       #
###############################################################################

# Full keyboard access (Tab moves through dialog controls)
defaults write NSGlobalDomain AppleKeyboardUIMode -int 3

# Fast key repeat (great for editing code). Turns off "press-and-hold".
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Language/region: English + Portuguese, BRL currency and metric units
defaults write NSGlobalDomain AppleLanguages -array "en" "pt-BR"
defaults write NSGlobalDomain AppleLocale -string "en_US@currency=BRL"
defaults write NSGlobalDomain AppleMeasurementUnits -string "Centimeters"
defaults write NSGlobalDomain AppleMetricUnits -bool true

# Time zone
sudo systemsetup -settimezone "America/Sao_Paulo" >/dev/null 2>&1 || true

###############################################################################
# Menu bar / Clock                                                            #
###############################################################################

defaults write com.apple.menuextra.clock ShowAMPM -bool true
defaults write com.apple.menuextra.clock ShowDayOfWeek -bool true

###############################################################################
# Screenshots                                                                 #
###############################################################################

# Save screenshots to a dedicated folder (instead of cluttering the Desktop), as PNG, no shadow
mkdir -p "${HOME}/Screenshots"
defaults write com.apple.screencapture location -string "${HOME}/Screenshots"
defaults write com.apple.screencapture type -string "png"
defaults write com.apple.screencapture disable-shadow -bool true

###############################################################################
# Finder                                                                      #
###############################################################################

defaults write NSGlobalDomain AppleShowAllExtensions -bool true          # show file extensions
defaults write com.apple.finder ShowStatusBar -bool true                 # status bar
defaults write com.apple.finder ShowPathbar -bool true                   # path bar
defaults write com.apple.finder _FXSortFoldersFirst -bool true           # folders on top
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"      # search the current folder
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false # no warning when changing an extension
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"      # list view
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true # no .DS_Store on network volumes
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true     # no .DS_Store on USB drives
chflags nohidden ~/Library                                               # show ~/Library

###############################################################################
# Dock                                                                        #
###############################################################################

defaults write com.apple.dock tilesize -int 42                  # icon size
defaults write com.apple.dock minimize-to-application -bool true # minimize into the app icon
defaults write com.apple.dock show-process-indicators -bool true # dot under open apps
defaults write com.apple.dock mru-spaces -bool false             # don't auto-rearrange Spaces
defaults write com.apple.dock show-recents -bool false           # no recent apps in the Dock
defaults write com.apple.dock autohide -bool true                # auto-hide
defaults write com.apple.dock autohide-delay -float 0            # no delay to show
defaults write com.apple.dock autohide-time-modifier -float 0.4  # fast animation

###############################################################################
# Apply (restart the affected apps)                                           #
###############################################################################

for app in "cfprefsd" "Dock" "Finder" "SystemUIServer"; do
  killall "${app}" >/dev/null 2>&1 || true
done

echo "==> Done. Some changes only take effect after logging out or restarting."
