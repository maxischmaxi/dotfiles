# ══════════════════════════════════════════════════════════════════════
# 10-env.zsh — Environment-Variablen & Session-Erkennung.
# Loaded before 20-path so $PROJECTS_DIR etc. are set when the PATH
# appends in 20-path read them.
# ══════════════════════════════════════════════════════════════════════

# --- PROJECTS_DIR: wo die Code-Projekte liegen -----------------------
# Single Source of Truth (siehe ~/dotfiles/projects-dir.sh). Muss vor
# allem stehen, was Projektpfade braucht (vault, tmux-sessionizer).
source "$HOME/dotfiles/projects-dir.sh"
# Named dir: `cd ~c/vault`
hash -d c="$PROJECTS_DIR"
[[ -n $WORK_PROJECTS_DIR ]] && hash -d arbeit="$WORK_PROJECTS_DIR"

# --- Locale ----------------------------------------------------------
# Bewusst leer: die System-Locale kommt aus /etc/locale.conf (en_US.UTF-8) und
# gilt damit fuer Terminal- UND GUI-Apps gleich. Frueher hat dieser Block sie
# hier auf de_DE ueberschrieben — Ergebnis waren deutsche CLI-Tools und
# englische GUI-Apps. Das Tastaturlayout haengt NICHT daran, das steht in
# /etc/vconsole.conf und in kb_layout (hypr/hyprland.lua).

# --- NVIDIA / GPU ---
export GBM_BACKEND="nvidia-drm"
export __GLX_VENDOR_LIBRARY_NAME="nvidia"
export __GL_VRR_ALLOWED=1
export LIBVA_DRIVER_NAME="nvidia"
export __VK_LAYER_NV_optimus="NVIDIA_only"

# --- Wayland / Session ---
export XDG_SESSION_TYPE="wayland"
export XDG_DATA_DIRS="/usr/share:/usr/local/share:$HOME/.local/share"

# Compositor-Erkennung: Sway setzt SWAYSOCK, Hyprland setzt HYPRLAND_INSTANCE_SIGNATURE
if [[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]]; then
    export XDG_CURRENT_DESKTOP="Hyprland"
    export HYPRCURSOR_SIZE=24
elif [[ -n "$SWAYSOCK" ]]; then
    export XDG_CURRENT_DESKTOP="sway"
fi

# --- Qt / Cursor ---
export QT_QPA_PLATFORM="wayland;xcb"
export QT_QPA_PLATFORMTHEME="qt6ct"
export QT_STYLE_OVERRIDE="kvantum"
export XCURSOR_SIZE=24

export PNPM_HOME="$HOME/.local/share/pnpm"

export JAVA_HOME="/usr/lib/jvm/java-17-openjdk"
export INSTALL4J_JAVA_HOME="$JAVA_HOME"

# --- Go (env + bin zusammen, damit der Guard nur einmal steht) -------
if [[ -d "$HOME/go" ]]; then
    export GOPATH="$HOME/go"
    export GOPRIVATE=github.com/maxischmaxi/*
    export GOROOT="/usr/lib/go"
    # Go-Cache auf die grosse Platte, wenn es sie gibt — sonst Go-Default
    # (~/.cache/go-build). Ohne Guard wuerde Go auf einer Maschine ohne
    # /stuff bei jedem Build auf ein nicht existierendes Verzeichnis zeigen.
    [[ -d /stuff/cache ]] && export GOCACHE="/stuff/cache/go-build"
    [[ -d /stuff/cache ]] && export GOTMPDIR="/stuff/cache/gotmp"
    export PATH="$PATH:$HOME/go/bin"
fi

export EDITOR="nvim"

# Claude Code: keep tool search on behind a custom ANTHROPIC_BASE_URL
export ENABLE_TOOL_SEARCH="true"

# Rust: share compiled crates between projects
(( $+commands[sccache] )) && export RUSTC_WRAPPER="sccache"
