#!/usr/bin/env bash
#
# macos.sh — preferências sãs de macOS para uma máquina nova
# --------------------------------------------------------------------
# Conjunto curado (derivado do dotfiles do Vitor Leal, sem os ajustes
# pessoais de teclado). Mexe em PREFERÊNCIAS DO SISTEMA — revise antes.
#
# Uso:
#   bash macos.sh
#
# Quase tudo é "defaults write" reversível. Alguns itens pedem sudo.
set -euo pipefail

echo "==> Aplicando preferências do macOS (pode pedir a senha de admin)"

# Pede a senha de admin uma vez e mantém o sudo vivo durante o script
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

###############################################################################
# Interface (UI/UX)                                                           #
###############################################################################

# Aparência escura
defaults write NSGlobalDomain AppleInterfaceStyle -string "Dark"

# Mostrar barras de rolagem ao rolar
defaults write NSGlobalDomain AppleShowScrollBars -string "WhenScrolling"

# Expandir painel de salvar e de imprimir por padrão
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true

# Salvar no disco (não no iCloud) por padrão
defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false

# Verificar atualizações de software diariamente
defaults write com.apple.SoftwareUpdate ScheduleFrequency -int 1

# Desligar substituições automáticas que atrapalham ao programar
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false   # aspas "inteligentes"
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false    # travessões
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false      # capitalização
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false  # autocorreção
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false  # ponto com 2 espaços

###############################################################################
# Teclado e idioma                                                            #
###############################################################################

# Acesso total via teclado (Tab navega em diálogos)
defaults write NSGlobalDomain AppleKeyboardUIMode -int 3

# Repetição de tecla rápida (ótimo pra editar código). Desliga o "press-and-hold".
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Idioma/região: inglês + português, moeda e unidades BR
defaults write NSGlobalDomain AppleLanguages -array "en" "pt-BR"
defaults write NSGlobalDomain AppleLocale -string "en_US@currency=BRL"
defaults write NSGlobalDomain AppleMeasurementUnits -string "Centimeters"
defaults write NSGlobalDomain AppleMetricUnits -bool true

# Fuso horário
sudo systemsetup -settimezone "America/Sao_Paulo" >/dev/null 2>&1 || true

###############################################################################
# Menu bar / Relógio                                                          #
###############################################################################

defaults write com.apple.menuextra.clock ShowAMPM -bool true
defaults write com.apple.menuextra.clock ShowDayOfWeek -bool true

###############################################################################
# Screenshots                                                                 #
###############################################################################

# Salvar prints numa pasta dedicada (em vez de poluir a Mesa), em PNG, sem sombra
mkdir -p "${HOME}/Screenshots"
defaults write com.apple.screencapture location -string "${HOME}/Screenshots"
defaults write com.apple.screencapture type -string "png"
defaults write com.apple.screencapture disable-shadow -bool true

###############################################################################
# Finder                                                                      #
###############################################################################

defaults write NSGlobalDomain AppleShowAllExtensions -bool true          # mostrar extensões
defaults write com.apple.finder ShowStatusBar -bool true                 # barra de status
defaults write com.apple.finder ShowPathbar -bool true                   # barra de caminho
defaults write com.apple.finder _FXSortFoldersFirst -bool true           # pastas no topo
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"      # buscar na pasta atual
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false # sem aviso ao trocar extensão
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"      # visualização em lista
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true # sem .DS_Store em rede
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true     # sem .DS_Store em USB
chflags nohidden ~/Library                                               # mostrar ~/Library

###############################################################################
# Dock                                                                        #
###############################################################################

defaults write com.apple.dock tilesize -int 42                  # tamanho dos ícones
defaults write com.apple.dock minimize-to-application -bool true # minimizar no ícone do app
defaults write com.apple.dock show-process-indicators -bool true # luzinha de apps abertos
defaults write com.apple.dock mru-spaces -bool false             # não reordenar Spaces sozinho
defaults write com.apple.dock show-recents -bool false           # sem apps recentes no Dock
defaults write com.apple.dock autohide -bool true                # esconder automaticamente
defaults write com.apple.dock autohide-delay -float 0            # sem atraso pra aparecer
defaults write com.apple.dock autohide-time-modifier -float 0.4  # animação rápida

###############################################################################
# Aplica (reinicia os apps afetados)                                          #
###############################################################################

for app in "cfprefsd" "Dock" "Finder" "SystemUIServer"; do
  killall "${app}" >/dev/null 2>&1 || true
done

echo "==> Pronto. Algumas mudanças só valem após logout/reinício."
