#!/bin/bash
# duo installer — two clean sessions (sway on Wayland, i3 on X11) sharing one Quickshell shell and one theme.
#
#   sudo ./install.sh                  install or update (safe to run again: unchanged things are skipped)
#   sudo ./install.sh --quick          only what changed in duo itself: no system update, no boot changes, no reboot ("duo update")
#   sudo ./install.sh --dry-run        print every step, change nothing
#   sudo ./install.sh --rollback       undo the most recent install, from its backup
#   sudo ./install.sh --rollback STAMP undo a specific install (see /var/backups/duo/)
#   options: --user NAME               the account to set up (default: the user who ran sudo)
#            --reset-config            replace your edited settings in ~/.config with duo's (a backup is kept)
#
# Safety: saves the package list and a timestamped copy of every file it touches first (/var/backups/duo/STAMP),
# logs everything (/var/log/duo/), stops at the first error with a clear message, never touches the Windows
# partitions or the UEFI boot entries (only the GRUB menu), keeps text logins on Ctrl+Alt+F2..F6, and removes
# packages only after showing the list and getting a "yes".
set -Eeuo pipefail
shopt -s nullglob dotglob

REPO=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
ROOT=${DUO_TEST_ROOT:-}                       # tests only: run against a fake root
STAMP=$(date +%Y%m%d-%H%M%S)
BKROOT="$ROOT/var/backups/duo"
LOGDIR="$ROOT/var/log/duo"
DRY=0; RESET=0; QUICK=0; NEED_FULL=""; MODE=install; TARGET_USER=""; WANT_STAMP=""
STEP="start"
FULL_REV=1        # raise this when the boot, service or removal steps change: --quick then asks for a full install

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY=1 ;;
        --reset-config) RESET=1 ;;
        --quick) QUICK=1 ;;
        --rollback) MODE=rollback; if [ -n "${2:-}" ] && [ "${2#--}" = "$2" ]; then WANT_STAMP=$2; shift; fi ;;
        --user) TARGET_USER=${2:?--user needs a name}; shift ;;
        -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done

# ------------------------------------------------------------------ output, logging, errors
c_dim=$'\e[2m'; c_bold=$'\e[1m'; c_red=$'\e[31m'; c_grn=$'\e[32m'; c_yel=$'\e[33m'; c_off=$'\e[0m'
[ -t 1 ] || { c_dim=; c_bold=; c_red=; c_grn=; c_yel=; c_off=; }
mkdir -p "$LOGDIR"
LOG="$LOGDIR/$MODE-$STAMP.log"
: > "$LOG"
log()  { printf '%s\n' "$*" >> "$LOG"; }
say()  { printf '%s\n' "$*"; log "$*"; }
step() { STEP=$*; printf '\n%s==> %s%s\n' "$c_bold" "$*" "$c_off"; log "==> $*"; }
ok()   { printf '  %s✓%s %s\n' "$c_grn" "$c_off" "$*"; log "  ok: $*"; }
note() { printf '  %s·%s %s\n' "$c_dim" "$c_off" "$*"; log "  note: $*"; }
warn() { printf '  %s!%s %s\n' "$c_yel" "$c_off" "$*"; log "  warn: $*"; }
die()  { printf '\n%sStopped:%s %s\n' "$c_red" "$c_off" "$*" >&2; log "STOPPED: $*"; exit 1; }

on_error() {
    local rc=$? line=$1 cmd=$2
    printf '\n%sStopped during "%s"%s (line %s, exit %s)\n  command: %s\n' "$c_red" "$STEP" "$c_off" "$line" "$rc" "$cmd" >&2
    printf '  log: %s\n' "$LOG" >&2
    if [ "$MODE" = install ] && [ -s "${BK:-/nonexistent}/manifest" ]; then
        printf '  Nothing after this step ran. Your system still boots as before up to this point.\n' >&2
        printf '  Undo everything this run changed:  sudo %s --rollback %s\n' "$0" "$STAMP" >&2
    fi
    log "ERROR line $line exit $rc: $cmd"
    exit "$rc"
}
trap 'on_error $LINENO "$BASH_COMMAND"' ERR

# run CMD...: log it, and run it unless this is a dry run
run() {
    if [ "$DRY" = 1 ]; then printf '  %s[dry-run]%s %s\n' "$c_dim" "$c_off" "$*"; log "[dry-run] $*"; return 0; fi
    log "+ $*"
    "$@" >> "$LOG" 2>&1
}
# like run, but the output also shows on screen (long steps: downloads, initramfs, GRUB)
run_shown() {
    if [ "$DRY" = 1 ]; then printf '  %s[dry-run]%s %s\n' "$c_dim" "$c_off" "$*"; log "[dry-run] $*"; return 0; fi
    log "+ $*"
    "$@" 2>&1 | tee -a "$LOG" | sed -u 's/^/      /'
}
ask() { # ask "question" → 0 for yes
    local a
    if [ "$DRY" = 1 ]; then note "[dry-run] would ask: $1"; return 1; fi
    [ -n "${DUO_TEST_YES:-}" ] && [ -n "$ROOT" ] && return 0           # tests only
    printf '  %s?%s %s [y/N] ' "$c_yel" "$c_off" "$1"
    read -r a < /dev/tty || a=n
    log "  asked: $1 -> $a"
    [[ "$a" =~ ^[Yy]([Ee][Ss])?$ ]]
}

# ------------------------------------------------------------------ backup manifest (read back by --rollback)
BK="$BKROOT/$STAMP"
declare -A SAVED=()
manifest() { [ "$DRY" = 1 ] && return 0; mkdir -p "$BK"; printf '%s\n' "$*" >> "$BK/manifest"; }

# save PATH: keep a copy before the first change in this run; remember if it did not exist (rollback deletes it)
save() {
    local p=$1
    [ -n "${SAVED[$p]:-}" ] && return 0
    SAVED[$p]=1
    if [ -e "$p" ] || [ -L "$p" ]; then
        [ "$DRY" = 1 ] && return 0
        mkdir -p "$BK/files$(dirname "${p#"$ROOT"}")"
        cp -a "$p" "$BK/files${p#"$ROOT"}"
        manifest "file ${p#"$ROOT"}"
    else
        manifest "new ${p#"$ROOT"}"
    fi
}
# create DIR and any missing parents, owned by OWNER (so folders made in your home are yours, not root's)
mkdir_owned() {
    local dir=$1 owner=$2 todo=()
    while [ ! -d "$dir" ]; do todo=("$dir" "${todo[@]}"); dir=$(dirname "$dir"); done
    for dir in "${todo[@]}"; do run install -d -o "${owner%%:*}" -g "${owner##*:}" "$dir"; manifest "newdir ${dir#"$ROOT"}"; done
}
# put SRC at DST (mode, owner). Skips identical files.
put() {
    local src=$1 dst=$2 mode=${3:-644} owner=${4:-root:root}
    if [ -f "$dst" ] && cmp -s "$src" "$dst"; then return 0; fi
    mkdir_owned "$(dirname "$dst")" "$owner"
    save "$dst"
    run install -m "$mode" -o "${owner%%:*}" -g "${owner##*:}" "$src" "$dst"
    log "  put $dst"
    case "${dst#"$ROOT"}" in /etc/dracut*|/etc/modprobe.d/*|/etc/systemd/*|/etc/nftables.conf|/etc/X11/*) NEED_FULL="$NEED_FULL ${dst#"$ROOT"}" ;; esac
    CHANGED=$((CHANGED + 1))
}
# copy a whole folder (files only), with put()
put_tree() {
    local src=$1 dst=$2 owner=${3:-root:root} f rel mode
    while IFS= read -r -d '' f; do
        rel=${f#"$src"/}
        mode=644; [ -x "$f" ] && mode=755
        put "$f" "$dst/$rel" "$mode" "$owner"
    done < <(find "$src" -type f -print0 | sort -z)
}
# true if FILE is exactly what some earlier version of the repo installed as config/REL (so you never changed it)
was_default() {
    local rel=$1 file=$2 c
    command -v git >/dev/null || return 1
    while read -r c; do
        git -c safe.directory="$REPO" -C "$REPO" show "$c:config/$rel" 2>/dev/null | fill_in "$rel" | cmp -s - "$file" && return 0
    done < <(git -c safe.directory="$REPO" -C "$REPO" log --format=%H -- "config/$rel" 2>/dev/null)
    return 1
}
# per-user values in a config file: stdin → stdout
fill_in() {
    case "$1" in
        qt6ct/qt6ct.conf) sed "s|@HOME@|${UHOME#"$ROOT"}|g" ;;
        duo/shell.json) sed 's|"wallpaperDir": "~/Pictures/Wallpapers"|"wallpaperDir": "~/Pictures/Wallpapers/duo"|' ;;
        *) cat ;;
    esac
}
# Your settings: like put_tree, but a file you edited stays yours. BASE holds what duo installed last time, to tell the
# two apart. If duo's own version changed too, it is saved next to yours as NAME.duo-new.
put_config() {
    local src=$1 dst=$2 f rel d b
    while IFS= read -r -d '' f; do
        rel=${f#"$src"/}; d="$dst/$rel"; b="$BASE/config/$rel"
        if [ "$FIRST" = 1 ] || [ "$RESET" = 1 ] || [ ! -f "$d" ] || cmp -s "$f" "$d" || { [ -f "$b" ] && cmp -s "$b" "$d"; } || { [ ! -f "$b" ] && was_default "$rel" "$d"; }; then
            put "$f" "$d" 644 "$OWN"
            if [ -f "$d.duo-new" ]; then save "$d.duo-new"; run rm -f "$d.duo-new"; fi
        elif [ -f "$b" ] && cmp -s "$b" "$f"; then
            note "kept your version: .config/$rel"
        else
            put "$f" "$d.duo-new" 644 "$OWN"
            warn "kept your version: .config/$rel (duo's version is next to it: ${rel##*/}.duo-new)"
        fi
        put "$f" "$b" 644
    done < <(find "$src" -type f -print0 | sort -z)
}
# remove files in DST that are not in SRC (after backing them up), so an updated shell has no stale QML files
prune_tree() {
    local src=$1 dst=$2 f
    [ -d "$dst" ] || return 0
    while IFS= read -r -d '' f; do
        [ -e "$src/${f#"$dst"/}" ] && continue
        save "$f"
        run rm -f "$f"
        log "  pruned $f"
    done < <(find "$dst" -type f -print0)
}
# set KEY=VALUE in a shell-style config file (adds the line if missing). Value is written as given.
set_kv() {
    local file=$1 key=$2 val=$3 tmp
    tmp=$(mktemp)
    if grep -qE "^[#[:space:]]*${key}=" "$file" 2>/dev/null; then
        awk -v k="$key" -v v="$val" 'BEGIN{done=0} { if (!done && $0 ~ "^[#[:space:]]*" k "=") { print k "=" v; done=1 } else if ($0 ~ "^[#[:space:]]*" k "=" && done) { next } else print }' "$file" > "$tmp"
    else
        { [ -f "$file" ] && cat "$file"; printf '%s=%s\n' "$key" "$val"; } > "$tmp"
    fi
    if [ -f "$file" ] && cmp -s "$tmp" "$file"; then rm -f "$tmp"; return 0; fi
    save "$file"
    if [ "$DRY" = 1 ]; then note "[dry-run] $file: $key=$val"; rm -f "$tmp"; return 0; fi
    cat "$tmp" > "$file"; rm -f "$tmp"
    log "  set $file: $key=$val"
    CHANGED=$((CHANGED + 1))
}
# move PATH out of the way into the backup (never deletes user data)
move_aside() {
    local p=$1
    [ -e "$p" ] || [ -L "$p" ] || return 0
    if [ "$DRY" = 1 ]; then note "[dry-run] move aside: ${p#"$ROOT"}"; return 0; fi
    mkdir -p "$BK/moved$(dirname "${p#"$ROOT"}")"
    mv "$p" "$BK/moved${p#"$ROOT"}"
    manifest "moved ${p#"$ROOT"}"
    log "  moved aside ${p#"$ROOT"}"
}
svc_state() { systemctl is-enabled "$1" 2>/dev/null || true; }
svc() { # svc enable|disable UNIT
    local want=$1 unit=$2 now
    systemctl cat "$unit" >/dev/null 2>&1 || { note "$unit: not installed, skipped"; return 0; }
    now=$(svc_state "$unit")
    case "$want:$now" in
        enable:enabled|enable:static|enable:alias|disable:disabled|disable:static|disable:masked) return 0 ;;
    esac
    manifest "svc $unit ${now:-disabled}"
    run systemctl "$want" "$unit"
    ok "$want $unit"
}

# ------------------------------------------------------------------ who and where
need_root() { [ "$(id -u)" = 0 ] || [ -n "$ROOT" ] || die "Run with sudo: sudo $0"; }
pick_user() {
    [ -n "$TARGET_USER" ] || TARGET_USER=${SUDO_USER:-}
    if [ -z "$TARGET_USER" ] || [ "$TARGET_USER" = root ]; then
        TARGET_USER=$(awk -F: '$3 >= 1000 && $3 < 60000 { print $1; exit }' "$ROOT/etc/passwd")
    fi
    id "$TARGET_USER" >/dev/null 2>&1 || [ -n "$ROOT" ] || die "No such user: $TARGET_USER (use --user NAME)"
    UHOME=$(getent passwd "$TARGET_USER" | cut -d: -f6 || true)
    [ -n "$ROOT" ] && UHOME="$ROOT/home/$TARGET_USER"
    [ -d "$UHOME" ] || die "Home folder of $TARGET_USER not found"
    UGRP=$(id -gn "$TARGET_USER" 2>/dev/null || echo "$TARGET_USER")
    OWN="$TARGET_USER:$UGRP"
}
as_user() { run runuser -u "$TARGET_USER" -- "$@"; }

pkgs() { grep -vE '^\s*(#|$)' "$REPO/packages/$1" | awk '{print $1}'; }
installed() { pacman -Qq "$1" >/dev/null 2>&1; }

# build one AUR package as your user, after you have seen its build script (AUR scripts are not checked by Arch)
aur_build() {
    local p=$1 b f files=()
    if [ "$DRY" = 1 ]; then note "[dry-run] would show the AUR build script of $p, ask, then build and install it"; return 0; fi
    b=$(mktemp -d); chown "$OWN" "$b"
    as_user git clone --depth 1 "https://aur.archlinux.org/$p.git" "$b/$p"
    printf '\n  Build script of %s (from the AUR, last change %s):\n\n' "$p" "$(runuser -u "$TARGET_USER" -- git -C "$b/$p" log -1 --format='%cs by %an')"
    for f in "$b/$p/PKGBUILD" "$b/$p"/*.install; do printf '  --- %s\n' "${f##*/}"; sed 's/^/      /' "$f"; done
    ask "Build and install $p? Check that source= points to the project's own site" || die "$p is needed (window manager or lock screen). Run the installer again when you are ready."
    manifest "pkg-installed $p"
    say "  building $p (it may ask for your password to install build tools)"
    runuser -u "$TARGET_USER" -- sh -c "cd '$b/$p' && makepkg -s --noconfirm" 2>&1 | tee -a "$LOG" | tail -3
    files=("$b/$p"/*.pkg.tar.zst)
    [ ${#files[@]} -gt 0 ] || die "$p did not build (see $LOG)"
    if [ "$p" = swayfx ] && installed sway; then run pacman -Rdd --noconfirm sway; fi   # swayfx replaces sway
    run pacman -U --noconfirm "${files[@]}"
    rm -rf "$b"
}

# ------------------------------------------------------------------ boot loaders
# add kernel options to a command line (each only once)
cmdline_add() {
    local cmd=$1 p
    for p in quiet loglevel=3 rd.udev.log_level=3 udev.log_level=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 fbcon=nodefer zswap.enabled=0 nvidia_drm.fbdev=0; do
        case " $cmd " in *" ${p%%=*}="*|*" $p "*) ;; *) cmd="$cmd $p" ;; esac
    done
    echo "$cmd" | xargs
}
detect_boot() {
    if [ -n "$ROOT" ]; then BOOT=${DUO_TEST_BOOT:-grub}; ESP=${DUO_TEST_ESP:-/boot/efi}; return 0; fi
    ESP=$(bootctl --print-esp-path 2>/dev/null || true)
    if pacman -Qq grub >/dev/null 2>&1 && [ -f /etc/default/grub ] && [ -f /boot/grub/grub.cfg ]; then BOOT=grub
    elif bootctl is-installed >/dev/null 2>&1 && [ -n "$ESP" ] && [ -f "$ESP/loader/loader.conf" ]; then BOOT=sdboot
    else die "Boot loader not recognised: neither GRUB (/boot/grub/grub.cfg) nor systemd-boot (bootctl) is set up."; fi
}
# ESP: mount on first use instead of at boot (was 1.1 s on the boot path). Mount options only; the ESP itself is untouched.
esp_automount() {
    local fs="$ROOT/etc/fstab" tmp mp
    for mp in /boot/efi /efi; do
        awk -v m="$mp" '$2 == m && $4 !~ /x-systemd.automount/ { found=1 } END { exit !found }' "$fs" || continue
        tmp=$(mktemp)
        awk -v m="$mp" '$2 == m && $4 !~ /x-systemd.automount/ { $4 = $4 ",noauto,x-systemd.automount,x-systemd.idle-timeout=60" } { print }' OFS='\t' "$fs" > "$tmp"
        if [ -z "$ROOT" ] && ! findmnt --verify --tab-file "$tmp" >> "$LOG" 2>&1; then
            rm -f "$tmp"; warn "fstab check failed; $mp mount left as it was"; continue
        fi
        save "$fs"
        if [ "$DRY" = 1 ]; then note "[dry-run] fstab: $mp gets noauto,x-systemd.automount"; else cat "$tmp" > "$fs"; fi
        rm -f "$tmp"; ok "$mp now mounts on demand"
    done
}
# No graphics driver in the initramfs. The start waits there until each one is ready: NVIDIA took about 1.6 s, and Intel takes
# over 5 s on an HP Victus 15 (it waits for a second built-in screen that does not exist). Loaded from disk instead, they get
# ready while the rest starts; the firmware's own screen mode shows the console meanwhile, and duo-greeter waits for Intel.
# EndeavourOS writes force_drivers+=" i915 " and " nvidia ... ", and dracut lets that win over omit_drivers in
# 90-duo.conf, so the names are taken out of those lines.
dracut_without_gpu() {
    local f re='^[[:space:]]*(add|force)_drivers\+?=.*\b(nvidia|i915|xe)\b'
    for f in "$ROOT/etc/dracut.conf" "$ROOT"/etc/dracut.conf.d/*.conf; do
        [ -f "$f" ] && grep -qE "$re" "$f" || continue
        save "$f"
        if [ "$DRY" = 1 ]; then note "[dry-run] take the graphics drivers out of ${f#"$ROOT"}"; continue; fi
        sed -i -E '/^[[:space:]]*(add|force)_drivers\+?=/ s/\b(nvidia([_-][a-z]+)?|i915|xe)\b//g' "$f"
        ok "graphics driver no longer forced into the initramfs (${f#"$ROOT"})"
    done
}
check_initramfs() {
    local f n
    [ "$DRY" = 1 ] && return 0
    for f in /boot/initramfs-*.img; do
        n=$(lsinitrd "$f" 2>/dev/null | grep -cE '/(nvidia(-[a-z]+)?|i915|xe)\.ko' || true)
        if [ "$n" = 0 ]; then ok "${f##*/}: $(du -h "$f" | cut -f1), no graphics drivers"
        else warn "${f##*/} still contains a graphics driver: boot will be slower. Look in /usr/lib/dracut/dracut.conf.d"; fi
    done
}
boot_grub() {
    local g="$ROOT/etc/default/grub" cmd f k
    set_kv "$g" GRUB_TIMEOUT "'2'"
    set_kv "$g" GRUB_TIMEOUT_STYLE menu
    # one Linux entry instead of "Advanced options" (no submenu, no recovery, no fallback initramfs)
    set_kv "$g" GRUB_DISABLE_SUBMENU "'y'"
    set_kv "$g" GRUB_DISABLE_RECOVERY "'true'"
    set_kv "$g" GRUB_DISABLE_OS_PROBER true
    set_kv "$g" GRUB_DISABLE_BOOTNEXT true          # no duplicate "EFI BootNext" entries
    # plain look: black, white text, GRUB's own menu, in a fixed-width font twice the default size.
    # It must be fixed-width: GRUB gives every console letter the width of the widest one ("L o a d i n g").
    set_kv "$g" GRUB_GFXMODE "1920x1080x32,auto"
    set_kv "$g" GRUB_TERMINAL_OUTPUT gfxterm
    set_kv "$g" GRUB_FONT /boot/grub/fonts/simple.pf2
    set_kv "$g" GRUB_COLOR_NORMAL '"white/black"'
    set_kv "$g" GRUB_COLOR_HIGHLIGHT '"black/white"'
    for k in GRUB_THEME GRUB_BACKGROUND; do
        grep -q "^$k=" "$g" || continue
        save "$g"; [ "$DRY" = 1 ] || sed -i "s/^$k=/#$k=/" "$g"
    done
    cmd=$(sed -n "s/^GRUB_CMDLINE_LINUX_DEFAULT=['\"]\{0,1\}\([^'\"]*\)['\"]\{0,1\}$/\1/p" "$g" | tail -1)
    set_kv "$g" GRUB_CMDLINE_LINUX_DEFAULT "'$(cmdline_add "$cmd")'"
    move_aside "$ROOT/boot/grub/themes/duo"
    # the EndeavourOS installer leaves a fixed Windows entry behind; switch it off once Windows is gone
    f="$ROOT/etc/grub.d/45_eos_windows"
    if [ -x "$f" ] && [ -z "$(find "$ROOT/boot/efi" "$ROOT/efi" -maxdepth 4 -iname bootmgfw.efi 2>/dev/null)" ]; then
        save "$f"; run chmod -x "$f"; ok "old Windows entry switched off"
    fi
    [ -n "$ROOT" ] && return 0
    run mkdir -p /boot/grub/fonts
    save /boot/grub/fonts/simple.pf2
    run grub-mkfont -s 32 -r 0x20-0x7e,0xa0-0xff,0x2013-0x2026,0x2190-0x2193,0x2500-0x257f,0x25b2-0x25c4 \
        -o /boot/grub/fonts/simple.pf2 /usr/share/fonts/TTF/DejaVuSansMono.ttf
    for f in /boot/initramfs-*-fallback.img; do manifest "fallback-removed"; save "$f"; run rm -f "$f"; done
    manifest "boot-rebuilt grub"
    run_shown dracut-rebuild
    ok "initramfs rebuilt (host-only, no fallback image, console font included)"
    check_initramfs
    save /boot/grub/grub.cfg
    run_shown /usr/local/bin/duo-grub
    ok "GRUB menu: 2 s, plain black, one entry per system"
}
# systemd-boot (EndeavourOS default): menu timeout in loader.conf, options in /etc/kernel/cmdline, entries by kernel-install.
# systemd-boot cannot be themed; it shows Linux, Windows (found on the ESP by itself) and firmware setup.
boot_sdboot() {
    local lc="$ROOT$ESP/loader/loader.conf" kc="$ROOT/etc/kernel/cmdline" tmp f
    tmp=$(mktemp)
    { grep -vE '^\s*(timeout|console-mode|editor)\b' "$lc" 2>/dev/null; printf 'timeout 2\nconsole-mode keep\neditor no\n'; } > "$tmp"
    if ! cmp -s "$tmp" "$lc"; then save "$lc"; [ "$DRY" = 1 ] || cat "$tmp" > "$lc"; ok "boot menu: 2 s"; fi
    rm -f "$tmp"
    if [ -f "$kc" ]; then
        tmp=$(mktemp); cmdline_add "$(cat "$kc")" > "$tmp"
        if ! cmp -s "$tmp" "$kc"; then save "$kc"; [ "$DRY" = 1 ] || cat "$tmp" > "$kc"; fi
        rm -f "$tmp"
    else
        warn "/etc/kernel/cmdline not found: kernel options left as they are"
    fi
    # remove the fallback entries and images (the switch above stops new ones)
    for f in "$ROOT$ESP"/loader/entries/*fallback*.conf "$ROOT$ESP"/*/*/initrd-fallback; do
        manifest "fallback-removed"; save "$f"; run rm -f "$f"
    done
    [ -n "$ROOT" ] && return 0
    run_shown reinstall-kernels
    manifest "boot-rebuilt sdboot"
    [ "$DRY" = 1 ] || bootctl list --no-pager 2>/dev/null | grep -E '^\s*title:' | sed 's/^/      /' | tee -a "$LOG"
    ok "systemd-boot: 2 s, Linux + Windows, entries rebuilt with the new options and initramfs"
}

# =================================================================== INSTALL
install_all() {
    CHANGED=0
    need_root
    pick_user
    say "${c_bold}duo${c_off}  user: $TARGET_USER   backup: /var/backups/duo/$STAMP   log: $LOG$([ "$DRY" = 1 ] && echo '   (dry run: nothing changes)')"

    # ---------------------------------------------------------- 1. checks (no changes)
    step "1/9  Checks"
    [ -f "$ROOT/etc/arch-release" ] || die "This is not Arch Linux (no /etc/arch-release)."
    [ -d "$REPO/shell" ] && [ -f "$REPO/packages/repo.txt" ] || die "Run this from the duo repo folder (shell/ or packages/ missing)."
    command -v pacman >/dev/null || die "pacman not found."
    local missing=() p
    if [ "$QUICK" = 1 ]; then
        [ -f "$ROOT/usr/local/bin/duo-session" ] || die "duo is not installed yet. Run a full install first: sudo $0"
        for p in $(pkgs aur.txt); do installed "$p" || die "$p is missing. Run a full install: sudo $0"; done
    else
        while read -r p; do pacman -Si "$p" >/dev/null 2>&1 || installed "$p" || missing+=("$p"); done < <(pkgs repo.txt)
        [ ${#missing[@]} -eq 0 ] || die "Not in your repositories: ${missing[*]}. Is [multilib] enabled? Then run: sudo pacman -Sy  and try again."
        ok "all packages exist in your repositories"
    fi
    if [ -z "$ROOT" ] && [ "$DRY" = 0 ] && [ "$QUICK" = 0 ]; then
        if systemctl is-active -q display-manager.service; then
            warn "A display manager is still running. Best: switch to a text console (Ctrl+Alt+F3), run: sudo systemctl stop display-manager, then run this again."
            ask "Continue anyway?" || die "Stopped as asked. Nothing was changed."
        fi
        ping -c1 -W3 archlinux.org >/dev/null 2>&1 || warn "No network? Packages may fail to download. Connect with: nmtui"
    fi
    ok "user $TARGET_USER, home $UHOME"
    [ "$QUICK" = 1 ] || detect_boot
    [ "$QUICK" = 1 ] || ok "boot loader: $([ "$BOOT" = grub ] && echo GRUB || echo systemd-boot)${ESP:+, ESP at $ESP}"
    NVIDIA=0
    for p in "$ROOT"/sys/bus/pci/devices/*; do
        [ "$(cat "$p/vendor" 2>/dev/null)" = 0x10de ] && case "$(cat "$p/class" 2>/dev/null)" in 0x03*) NVIDIA=1 ;; esac
    done
    [ "$NVIDIA" = 1 ] && ok "NVIDIA GPU found: its driver and prime-run are installed too"

    # ---------------------------------------------------------- 2. save state
    step "2/9  Saving the package list and current settings"
    if [ "$DRY" = 0 ]; then
        mkdir -p "$BK/state"
        pacman -Qqe > "$BK/state/packages-explicit.txt"
        pacman -Qq > "$BK/state/packages-all.txt"
        pacman -Qqm > "$BK/state/packages-foreign.txt" || true
        systemctl list-unit-files --state=enabled --no-legend > "$BK/state/services-enabled.txt" 2>/dev/null || true
        { systemd-analyze 2>/dev/null; systemd-analyze critical-chain 2>/dev/null; } > "$BK/state/boot-before.txt" || true
        free -m > "$BK/state/memory-before.txt" || true
        cp "$LOG" "$BK/state/" 2>/dev/null || true
        # copies from your home folder: only root may read them
        mkdir -p "$BK/files" "$BK/moved"
        chmod 700 "$BKROOT"/*/files "$BKROOT"/*/moved "$LOGDIR"
        manifest "stamp $STAMP"
        manifest "user $TARGET_USER"
    fi
    ok "saved to /var/backups/duo/$STAMP/state"
    if [ "$QUICK" = 1 ]; then :
    elif [ -z "$ROOT" ] && command -v timeshift >/dev/null && timeshift --list >/dev/null 2>&1; then
        run timeshift --create --comments "before duo $STAMP" --tags O && ok "Timeshift snapshot made (full system restore point)" || warn "Timeshift snapshot failed; continuing with file backups only"
    else
        note "Timeshift is not set up: relying on the file backups (rollback restores them)"
    fi

    # ---------------------------------------------------------- 3. packages
    step "3/9  Packages (system update + what both sessions need)"
    if [ "$QUICK" = 1 ]; then quick_packages; else
        # keep the next initramfs build lean before pacman may rebuild it
        [ -f "$ROOT/etc/eos-dracut.conf" ] && set_kv "$ROOT/etc/eos-dracut.conf" NO_DRACUT_FALLBACK '"true"'
        [ -f "$ROOT/etc/kernel-install-for-dracut.conf" ] && set_kv "$ROOT/etc/kernel-install-for-dracut.conf" NO_DRACUT_FALLBACK '"true"'
        local want=() new=()
        mapfile -t want < <(pkgs repo.txt)
        # swayfx replaces sway: asking pacman for sway again would be a conflict and stop a second run
        if pacman -Qq swayfx >/dev/null 2>&1; then for p in "${!want[@]}"; do [ "${want[$p]}" = sway ] && unset "want[$p]"; done; fi
        if pacman -Qq libreoffice-fresh >/dev/null 2>&1; then for p in "${!want[@]}"; do [ "${want[$p]}" = libreoffice-still ] && unset "want[$p]"; done; fi
        if [ "$NVIDIA" = 1 ]; then
            want+=(nvidia-utils lib32-nvidia-utils nvidia-prime)
            if installed nvidia-open || installed nvidia-open-dkms || installed nvidia || installed nvidia-dkms; then :
            elif [ "$(pacman -Qq linux linux-lts linux-zen linux-hardened 2>/dev/null | wc -l)" = 1 ] && installed linux; then want+=(nvidia-open)
            else want+=(nvidia-open-dkms); for p in linux linux-lts linux-zen linux-hardened; do installed "$p" && want+=("$p-headers"); done; fi
        fi
        for p in "${want[@]}"; do installed "$p" || new+=("$p"); done
        [ ${#new[@]} -gt 0 ] && note "new: ${new[*]}"
        [ ${#new[@]} -gt 0 ] && manifest "pkg-installed ${new[*]}"
        # a full -Syu: installing after only -Sy would be a partial upgrade, which Arch does not support
        run_shown pacman -Syu --needed --noconfirm "${want[@]}"
        ok "repository packages ready"
        for p in $(pkgs aur.txt); do
            installed "$p" || aur_build "$p"
        done
        ok "AUR packages ready"
    fi

    # ---------------------------------------------------------- 4. system files
    step "4/9  System files (login screen, shell, power, GPU, firewall, console)"
    local before=$CHANGED
    put_tree "$REPO/system/etc" "$ROOT/etc"
    local sys_changed=$((CHANGED - before))
    put_tree "$REPO/system/usr" "$ROOT/usr"
    put_tree "$REPO/shell" "$ROOT/usr/local/share/duo/shell"
    prune_tree "$REPO/shell" "$ROOT/usr/local/share/duo/shell"
    put "$REPO/bin/duo" "$ROOT/usr/local/bin/duo" 755
    put "$REPO/bin/duo-session" "$ROOT/usr/local/bin/duo-session" 755
    put "$REPO/bin/duo-greeter" "$ROOT/usr/local/bin/duo-greeter" 755
    put "$REPO/bin/duo-grub" "$ROOT/usr/local/bin/duo-grub" 755
    put "$REPO/bin/duo-media-awake" "$ROOT/usr/local/bin/duo-media-awake" 755
    put "$REPO/bin/duo-usb" "$ROOT/usr/local/bin/duo-usb" 755
    put_tree "$REPO/theme/wallpapers" "$ROOT/usr/local/share/duo/wallpapers"
    put "$REPO/theme/wallpapers/01-mist.png" "$ROOT/usr/local/share/duo/wallpapers/greeter.png"
    # login screen: your account, both sessions (the greeter user cannot read your home folder)
    local gj; gj=$(mktemp)
    cat > "$gj" <<EOF
{
    "user": "$TARGET_USER",
    "sessions": [
        { "id": "sway", "name": "Sway", "command": ["/usr/local/bin/duo-session", "sway"],
          "env": ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=sway", "XDG_CURRENT_DESKTOP=sway"] },
        { "id": "i3", "name": "i3 (X11, games)", "command": ["/usr/local/bin/duo-session", "i3"],
          "env": ["XDG_SESSION_TYPE=x11", "XDG_SESSION_DESKTOP=i3", "XDG_CURRENT_DESKTOP=i3"] }
    ]
}
EOF
    put "$gj" "$ROOT/etc/duo/greeter.json"; rm -f "$gj"
    # your wallpaper and clock format for the login screen are written here by "duo look"; other accounts can read it
    if [ ! -d "$ROOT/var/lib/duo/look" ]; then
        run install -d "$ROOT/var/lib/duo"
        run install -d -m 755 -o "$TARGET_USER" -g "$UGRP" "$ROOT/var/lib/duo/look"
        manifest "new /var/lib/duo/look"
    fi
    local rp; rp=$(mktemp); echo "$REPO" > "$rp"; put "$rp" "$ROOT/var/lib/duo/repo"; rm -f "$rp"      # "duo update" looks here
    if [ -z "$ROOT" ] && { [ "$QUICK" = 0 ] || [ "$sys_changed" -gt 0 ]; }; then
        run systemd-tmpfiles --create /etc/tmpfiles.d/duo.conf
        run systemctl daemon-reload
        run udevadm control --reload
        run udevadm trigger --subsystem-match=drm --action=add
        run udevadm trigger --subsystem-match=hwmon --action=add
    fi
    ok "installed (shell in /usr/local/share/duo/shell, commands duo / duo-session / duo-greeter)"

    if [ "$QUICK" = 0 ]; then
        # ---------------------------------------------------------- 5. boot
        step "5/9  Boot: boot menu, kernel options, initramfs, mounts, journal"
        # no fallback initramfs (both EndeavourOS initramfs tools read this switch)
        [ -f "$ROOT/etc/eos-dracut.conf" ] && set_kv "$ROOT/etc/eos-dracut.conf" NO_DRACUT_FALLBACK '"true"'
        [ -f "$ROOT/etc/kernel-install-for-dracut.conf" ] && set_kv "$ROOT/etc/kernel-install-for-dracut.conf" NO_DRACUT_FALLBACK '"true"'
        # console: Terminus 22 px bold (readable at 141 PPI), palette colors
        set_kv "$ROOT/etc/vconsole.conf" FONT ter-v22b
        dracut_without_gpu
        esp_automount
        [ -z "$ROOT" ] && run journalctl --vacuum-size=100M
        case "$BOOT" in
            grub) boot_grub ;;
            sdboot) boot_sdboot ;;
        esac

        # ---------------------------------------------------------- 6. services
        step "6/9  Services (login manager, firewall, power, on-demand docker/libvirt/WARP)"
        if [ -z "$ROOT" ]; then
            svc disable sddm.service
            svc enable greetd.service
            svc disable firewalld.service
            if [ "$DRY" = 0 ] && systemctl is-active -q firewalld.service; then run systemctl stop firewalld.service; fi
            svc enable nftables.service
            [ "$DRY" = 0 ] && { run systemctl restart nftables.service || die "nftables rules failed to load (see log)"; }
            # start only when used: docker on its socket, libvirt on its sockets, WARP from the control center
            svc disable docker.service
            svc enable docker.socket
            svc disable containerd.service
            svc disable libvirtd.service
            svc enable libvirtd.socket
            svc disable warp-svc.service
            svc enable NetworkManager.service
            svc enable bluetooth.service
            svc enable duo-power.service
            run systemctl reenable duo-power.service     # its [Install] target changed: drop the old link
            svc enable duo-vtrgb.service
            svc enable power-profiles-daemon.service
            svc enable upower.service
            # text logins stay available on tty2-6
            systemctl is-enabled -q getty@.service 2>/dev/null || svc enable getty@.service
            ok "services set"
        fi

    fi
    # ---------------------------------------------------------- 7. your settings
    step "7/9  Your settings (both sessions, theme, apps)"
    local C="$UHOME/.config" stage tmp BASE FIRST d
    # fill in the per-user values first, so a second run finds identical files and changes nothing
    stage=$(mktemp -d)
    cp -a "$REPO/config/." "$stage/"
    for d in qt6ct/qt6ct.conf duo/shell.json; do fill_in "$d" < "$REPO/config/$d" > "$stage/$d"; done
    # the first install takes over the old settings (backed up); later runs respect your changes
    BASE="$ROOT/var/lib/duo/$TARGET_USER"; FIRST=1
    if [ -f "$BASE/done" ] || { [ ! -d "$BASE" ] && [ -f "$C/duo/keys.conf" ]; }; then FIRST=0; fi
    put_config "$stage" "$C"
    rm -rf "$stage"
    # fresh wallpapers in their own folder; your other pictures stay where they are
    put_tree "$REPO/theme/wallpapers" "$UHOME/Pictures/Wallpapers/duo" "$OWN"
    if [ "$DRY" = 0 ]; then
        if [ ! -e "$C/duo/wallpaper" ] && [ ! -L "$C/duo/wallpaper" ]; then
            manifest "new /${C#"$ROOT"/}/duo/wallpaper"
            ln -s "${UHOME#"$ROOT"}/Pictures/Wallpapers/duo/01-mist.png" "$C/duo/wallpaper"
            chown -h "$OWN" "$C/duo/wallpaper"
        fi
    fi
    # app settings that lived in the old per-session config folders move to the shared one
    local old name
    for old in "$UHOME/.config-awesome" "$UHOME/.config-xfce"; do
        [ -d "$old" ] || continue
        for d in "$old"/*; do
            name=${d##*/}
            [ -L "$d" ] && continue
            case "$name" in awesome|mango-x|picom|alacritty|rofi|xfce4|autostart|scripts|dconf|gtk-3.0|gtk-4.0|qt6ct|fontconfig|user-dirs.*|mimeapps.list|QtProject.conf|pulse|yay|pavucontrol.ini|Thunar|btop|micro|libreoffice) continue ;; esac
            [ -e "$C/$name" ] && continue
            if [ "$DRY" = 1 ]; then note "[dry-run] keep app settings: ${d#"$UHOME"/} -> .config/$name"; continue; fi
            cp -a "$d" "$C/$name"; manifest "new /${C#"$ROOT"/}/$name"; ok "kept app settings: $name (from ${old##*/})"
        done
        move_aside "$old"
    done
    # the old sessions' own configs (kept in the backup, not deleted)
    # only the first time: anything there later is something you installed yourself
    if [ "$FIRST" = 1 ]; then
        for d in mango waybar rofi mako foot swaylock xfce4 awesome quickshell; do move_aside "$C/$d"; done
        # Thunar is still the file manager, and keeps its settings in the xfce4 folder
        d=xfce4/xfconf/xfce-perchannel-xml/thunar.xml
        if [ -f "$BK/moved${C#"$ROOT"}/$d" ]; then put "$BK/moved${C#"$ROOT"}/$d" "$C/$d" 644 "$OWN"; fi
    fi
    move_aside "$UHOME/.local/share/dbus-1/services/org.freedesktop.Notifications.service"
    move_aside "$UHOME/.local/bin/notify-daemon"
    move_aside "$UHOME/.local/share/notch-backup"
    if [ -f "$UHOME/.bash_profile" ] && grep -qE '^[^#]*\b(exec +)?(mango|startx|awesome|startxfce4|sway)\b' "$UHOME/.bash_profile"; then
        save "$UHOME/.bash_profile"
        [ "$DRY" = 0 ] && sed -i -E 's/^([^#]*\b(mango|startx|awesome|startxfce4|sway)\b.*)$/# duo: sessions start from the login screen now\n# \1/' "$UHOME/.bash_profile"
        ok ".bash_profile: an old session autostart was commented out (text consoles stay plain shells)"
    fi
    # audio: forget the HDMI output that was remembered as default (the speakers or headphones take over)
    local wpd="$UHOME/.local/state/wireplumber/default-nodes"
    if [ -f "$wpd" ] && grep -q 'default.configured.audio.sink=.*HDMI' "$wpd"; then
        save "$wpd"; [ "$DRY" = 0 ] && sed -i '/default.configured.audio.sink=.*HDMI/d' "$wpd"; ok "default audio output: no longer HDMI"
    fi
    # Minecraft (Prism): NVIDIA GPU and GameMode for every instance that does not override them
    local prism="$UHOME/.local/share/PrismLauncher/prismlauncher.cfg"
    if [ ! -f "$prism" ]; then          # fresh install: Prism keeps these and fills in the rest on first start
        tmp=$(mktemp); printf 'UseDiscreteGpu=true\nEnableFeralGamemode=true\n' > "$tmp"
        put "$tmp" "$prism" 644 "$OWN"; rm -f "$tmp"
    fi
    if [ "$FIRST" = 1 ] || [ "$RESET" = 1 ]; then
        set_kv "$prism" UseDiscreteGpu true
        set_kv "$prism" EnableFeralGamemode true
        ok "Prism Launcher: discrete GPU + GameMode on"
    fi
    getent group gamemode >/dev/null 2>&1 && ! id -nG "$TARGET_USER" | grep -qw gamemode && { manifest "group-added gamemode"; run gpasswd -a "$TARGET_USER" gamemode; }
    # Bitwarden (Flatpak, Electron) runs natively on Wayland
    if [ -z "$ROOT" ] && flatpak info com.bitwarden.desktop >/dev/null 2>&1; then
        manifest "flatpak-override com.bitwarden.desktop"
        run flatpak override --socket=wayland --env=ELECTRON_OZONE_PLATFORM_HINT=auto com.bitwarden.desktop
    fi
    # GTK 4 / portals read the dark preference and fonts from dconf
    if [ -z "$ROOT" ] && { [ "$FIRST" = 1 ] || [ "$RESET" = 1 ]; }; then
        as_user dbus-run-session sh -c 'gsettings set org.gnome.desktop.interface color-scheme prefer-dark
            gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
            gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark
            gsettings set org.gnome.desktop.interface cursor-theme Adwaita
            gsettings set org.gnome.desktop.interface cursor-size 24
            gsettings set org.gnome.desktop.interface font-name "Atkinson Hyperlegible 11"
            gsettings set org.gnome.desktop.interface monospace-font-name "JetBrainsMono Nerd Font 11"' || warn "gsettings failed (GTK 4 apps may start light until next login)"
        as_user fc-cache -f
    fi
    if [ "$DRY" = 0 ]; then tmp=$(mktemp); echo "settings installed once" > "$tmp"; put "$tmp" "$BASE/done"; rm -f "$tmp"; fi
    ok "settings in place for $TARGET_USER"

    if [ "$QUICK" = 0 ]; then
        # ---------------------------------------------------------- 8. remove the old sessions
        step "8/9  Removing the other sessions"
        local f
        for f in /usr/share/wayland-sessions/mango-custom.desktop /usr/share/xsessions/awesome-mango.desktop /usr/share/xsessions/xfce-isolated.desktop \
                 /usr/local/bin/startawesome-isolated /usr/local/bin/startxfce4-isolated /etc/sddm.conf.d/10-mango.conf /etc/sddm-weston.ini; do
            [ -e "$ROOT$f" ] || continue
            if [ -z "$ROOT" ] && pacman -Qo "$f" >/dev/null 2>&1; then continue; fi
            move_aside "$ROOT$f"
        done
        remove_packages
        ok "only sway and i3 are left"
        if [ "$DRY" = 0 ]; then tmp=$(mktemp); echo "$FULL_REV" > "$tmp"; put "$tmp" "$ROOT/var/lib/duo/full-rev"; rm -f "$tmp"; fi
    fi

    # ---------------------------------------------------------- 9. check
    step "9/9  Checks"
    verify_install
    finish_install
}

# --quick: install only packages that are new in the list. No system update, so nothing else changes under a running session.
quick_packages() {
    local p new=()
    for p in $(pkgs repo.txt); do
        if [ "$p" = sway ] && installed swayfx; then continue; fi
        if [ "$p" = libreoffice-still ] && installed libreoffice-fresh; then continue; fi
        installed "$p" || new+=("$p")
    done
    [ ${#new[@]} -gt 0 ] || { ok "nothing new to install"; return 0; }
    note "new: ${new[*]}"
    manifest "pkg-installed ${new[*]}"
    run_shown pacman -S --needed --noconfirm "${new[@]}" || die "Could not install ${new[*]}: your package list is probably old. Run the full install once: sudo $0"
    ok "installed: ${new[*]}"
}

# remove packages from packages/remove.txt that are installed, and that nothing we keep still needs
remove_packages() {
    [ -n "$ROOT" ] && { note "test root: package removal skipped"; return 0; }
    local cand=() keep=() rm=() p r changed=1
    while read -r p; do installed "$p" && cand+=("$p"); done < <(pkgs remove.txt)
    [ ${#cand[@]} -gt 0 ] || { ok "nothing left to remove"; return 0; }
    rm=("${cand[@]}")
    while [ $changed = 1 ]; do                # drop any package still required by something that stays
        changed=0; keep=()
        for p in "${rm[@]}"; do
            for r in $(pactree -ru -d1 "$p" 2>/dev/null | tail -n +2); do
                if ! printf '%s\n' "${rm[@]}" | grep -qx "$r"; then note "keeping $p (needed by $r)"; changed=1; continue 2; fi
            done
            keep+=("$p")
        done
        rm=("${keep[@]}")
    done
    [ ${#rm[@]} -gt 0 ] || { ok "nothing removable"; return 0; }
    printf '\n  These packages belong to the old sessions and tools the new shell replaces:\n'
    printf '    %s\n' "${rm[@]}" | column -c 100 2>/dev/null || printf '    %s\n' "${rm[@]}"
    printf '  Their dependencies that nothing else uses are listed next.\n'
    if ask "Remove these ${#rm[@]} packages?"; then
        manifest "pkg-removed ${rm[*]}"
        run_shown pacman -Rns --noconfirm "${rm[@]}"
        ok "removed ${#rm[@]} packages"
    else
        note "kept them (the login screen only offers sway and i3 anyway)"
        return 0
    fi
    local orph
    for _ in 1 2 3; do
        mapfile -t orph < <(pacman -Qdtq 2>/dev/null || true)
        [ ${#orph[@]} -gt 0 ] || break
        printf '\n  Left-over dependencies nothing needs any more:\n'
        printf '    %s\n' "${orph[@]}" | column -c 100 2>/dev/null || printf '    %s\n' "${orph[@]}"
        ask "Remove these ${#orph[@]} orphaned packages?" || break
        manifest "pkg-removed ${orph[*]}"
        run_shown pacman -Rns --noconfirm "${orph[@]}"
    done
}

verify_install() {
    [ -n "$ROOT" ] && { ok "test root: checks skipped"; return 0; }
    [ "$DRY" = 1 ] && { note "dry run: checks skipped"; return 0; }
    local bad=0
    local xr out; xr=$(mktemp -d); chown "$OWN" "$xr"; chmod 700 "$xr"
    out=$(runuser -u "$TARGET_USER" -- env XDG_RUNTIME_DIR="$xr" WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
          sway -C -c "$UHOME/.config/sway/config" 2>&1 || true); rm -rf "$xr"; log "$out"
    if grep -qiE 'error on line|unknown command|invalid' <<< "$out"; then warn "sway config has errors (see log)"; bad=1; else ok "sway config valid"; fi
    runuser -u "$TARGET_USER" -- i3 -C -c "$UHOME/.config/i3/config" >> "$LOG" 2>&1 && ok "i3 config valid" || { warn "i3 config has errors (see log)"; bad=1; }
    nft -c -f /etc/nftables.conf >> "$LOG" 2>&1 && ok "firewall rules valid" || { warn "firewall rules invalid"; bad=1; }
    findmnt --verify >> "$LOG" 2>&1 && ok "fstab valid" || { warn "fstab check reported problems (see log)"; bad=1; }
    [ -e /dev/dri/igpu ] && ok "Intel GPU found (/dev/dri/igpu)" || { warn "/dev/dri/igpu missing: sway will also open the NVIDIA GPU"; }
    systemctl is-enabled -q greetd.service && ok "login screen enabled (greetd)" || { warn "greetd not enabled"; bad=1; }
    pacman -Qq xorg-xwayland >/dev/null 2>&1 && warn "xorg-xwayland is still installed (kept because something needs it)" || ok "XWayland not installed"
    grep -qE '^\s*NAutoVTs\s*=\s*0' /etc/systemd/logind.conf 2>/dev/null && warn "logind NAutoVTs=0: text consoles are off" || ok "text logins on Ctrl+Alt+F2..F6"
    [ $bad = 0 ] || warn "Some checks failed. You can still reboot (text login works), or undo: sudo $0 --rollback $STAMP"
}

finish_install() {
    [ "$DRY" = 0 ] && cp "$LOG" "$BK/" 2>/dev/null
    printf '\n%sDone.%s %s\n' "$c_grn" "$c_off" "$([ "$DRY" = 1 ] && echo '(dry run: nothing was changed)')"
    [ "$DRY" = 1 ] && { printf '  Run without --dry-run to apply.\n'; return 0; }
    if [ "$QUICK" = 1 ]; then
        local rev; rev=$(cat "$ROOT/var/lib/duo/full-rev" 2>/dev/null || echo "$FULL_REV")
        [ "$rev" = "$FULL_REV" ] || NEED_FULL="$NEED_FULL (new boot or service steps)"
        printf '  %s file(s) changed.\n' "$CHANGED"
        [ -z "$NEED_FULL" ] || warn "Part of this update needs a full install and a reboot, when it suits you: sudo $0   ($NEED_FULL )"
        printf '  Undo:  sudo %s --rollback %s && duo reload\n' "$0" "$STAMP"
        return 0
    fi
    cat <<EOF

  Next:   sudo reboot
  Login:  pick Sway or i3 at the login screen (Tab switches).
  Check:  ~/duo/tools/verify.sh   (boot time, idle RAM per session, XWayland, NVIDIA asleep, contrast)
  Undo:   sudo $0 --rollback $STAMP
  Backup: /var/backups/duo/$STAMP     Log: $LOG
EOF
}

# =================================================================== ROLLBACK
rollback() {
    need_root
    [ -d "$BKROOT" ] || die "No backups found in /var/backups/duo"
    local dir
    if [ -n "$WANT_STAMP" ]; then dir="$BKROOT/$WANT_STAMP"; else dir=$(find "$BKROOT" -mindepth 1 -maxdepth 1 -type d -name '20*' | sort | tail -1); fi
    [ -f "$dir/manifest" ] || die "No manifest in ${dir:-/var/backups/duo} (nothing to undo)."
    local stamp=${dir##*/}
    BK="$dir"
    say "${c_bold}duo rollback${c_off} of $stamp   log: $LOG$([ "$DRY" = 1 ] && echo '   (dry run)')"
    ask "Undo everything that install $stamp changed?" || { [ "$DRY" = 1 ] || die "Stopped as asked."; }

    local lines=() i kind rest boot=0 fallback=0 removed=() added=()
    mapfile -t lines < "$dir/manifest"
    step "Restoring files and settings"
    for (( i=${#lines[@]}-1; i>=0; i-- )); do
        kind=${lines[$i]%% *}; rest=${lines[$i]#* }
        case "$kind" in
            file)
                if [ "$DRY" = 1 ]; then note "[dry-run] restore $rest"; continue; fi
                rm -rf "$ROOT$rest.duo-rollback-tmp"; cp -a "$dir/files$rest" "$ROOT$rest.duo-rollback-tmp" && rm -rf "$ROOT$rest" && mv "$ROOT$rest.duo-rollback-tmp" "$ROOT$rest"
                log "restored $rest" ;;
            new)
                if [ "$DRY" = 1 ]; then note "[dry-run] remove $rest"; continue; fi
                rm -rf "$ROOT$rest"; log "removed $rest" ;;
            newdir)
                [ "$DRY" = 1 ] && continue
                rmdir "$ROOT$rest" 2>/dev/null && log "removed empty folder $rest" || true ;;
            moved)
                if [ "$DRY" = 1 ]; then note "[dry-run] put back $rest"; continue; fi
                if [ -e "$ROOT$rest" ] || [ -L "$ROOT$rest" ]; then rm -rf "$ROOT$rest"; fi
                mkdir -p "$(dirname "$ROOT$rest")"; mv "$dir/moved$rest" "$ROOT$rest"; log "put back $rest" ;;
            svc)
                set -- $rest
                case "$2" in
                    enabled) run systemctl enable "$1" ;;
                    masked) run systemctl mask "$1" ;;
                    *) run systemctl disable "$1" ;;
                esac
                ok "$1 -> $2" ;;
            pkg-removed) read -ra p <<< "$rest"; removed+=("${p[@]}") ;;
            pkg-installed) read -ra p <<< "$rest"; added+=("${p[@]}") ;;
            group-added) run gpasswd -d "$(sed -n 's/^user //p' "$dir/manifest")" "$rest" || true ;;
            flatpak-override) run flatpak override --reset "$rest" || true ;;
            boot-rebuilt*) boot=1 ;;
            fallback-removed) fallback=1 ;;
        esac
    done
    ok "files, services and settings restored"
    [ -z "$ROOT" ] && run systemctl daemon-reload

    if [ ${#removed[@]} -gt 0 ]; then
        step "Reinstalling removed packages"
        local repo=() aur=() p
        for p in "${removed[@]}"; do if pacman -Si "$p" >/dev/null 2>&1; then repo+=("$p"); else aur+=("$p"); fi; done
        [ ${#repo[@]} -gt 0 ] && run pacman -S --needed --noconfirm "${repo[@]}"
        [ ${#aur[@]} -gt 0 ] && warn "From the AUR (install as your user): yay -S ${aur[*]}"
    fi
    if [ ${#added[@]} -gt 0 ]; then
        step "Packages this install added"
        printf '    %s\n' "${added[@]}" | column -c 100 2>/dev/null || true
        if ask "Remove them too? (No keeps them; they do nothing unless used)"; then run pacman -Rns --noconfirm "${added[@]}" || warn "some could not be removed (needed by other packages)"; fi
    fi
    if [ $boot = 1 ] || [ $fallback = 1 ]; then
        step "Rebuilding initramfs and GRUB menu"
        if [ -z "$ROOT" ]; then
            if [ -f /boot/grub/grub.cfg ] && pacman -Qq grub >/dev/null 2>&1; then
                run dracut-rebuild
                run grub-mkconfig -o /boot/grub/grub.cfg
                [ "$DRY" = 1 ] || grub-script-check /boot/grub/grub.cfg
            elif command -v reinstall-kernels >/dev/null; then
                run reinstall-kernels
            fi
        fi
    fi
    [ "$DRY" = 0 ] && mv "$dir/manifest" "$dir/manifest.rolled-back-$STAMP"
    printf '\n%sRolled back.%s Reboot to finish:  sudo reboot\n  Log: %s\n' "$c_grn" "$c_off" "$LOG"
}

case "$MODE" in
    install) install_all ;;
    rollback) rollback ;;
esac
