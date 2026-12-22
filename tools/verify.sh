#!/bin/bash
# verify.sh — checks the duo setup. Run it inside each session (sway and i3), as your user, not root.
# It waits until 60 s after login before measuring memory, so run it right after logging in for the idle number.
#   ~/duo/tools/verify.sh            all checks
#   ~/duo/tools/verify.sh --no-wait  measure now
set -u
REPO=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
pass() { printf '  \e[32mPASS\e[0m  %s\n' "$*"; }
fail() { printf '  \e[31mFAIL\e[0m  %s\n' "$*"; FAILS=$((FAILS + 1)); }
info() { printf '  \e[2m····\e[0m  %s\n' "$*"; }
head1() { printf '\n\e[1m%s\e[0m\n' "$*"; }
FAILS=0

if [ -n "${WAYLAND_DISPLAY:-}" ]; then S=sway; WMPROC=sway; elif [ -n "${DISPLAY:-}" ]; then S=i3; WMPROC=i3; else S=none; WMPROC=; fi
printf '\e[1mduo verify\e[0m   session: %s   %s\n' "$S" "$(date '+%F %T')"

# ------------------------------------------------------------------ boot
head1 "Boot time (firmware is outside our control)"
systemd-analyze 2>/dev/null | head -1 | sed 's/^/  /'
before=$(ls -d /var/backups/duo/*/state/boot-before.txt 2>/dev/null | head -1)
[ -n "$before" ] && info "before duo: $(head -1 "$before")"
info "slowest units now:"; systemd-analyze blame 2>/dev/null | grep -v '\.device$' | head -5 | sed 's/^/          /'
info "boot path:"; systemd-analyze critical-chain 2>/dev/null | sed -n '4,9p' | sed 's/^/          /'
initrd=$(systemctl show -P InitRDTimestampMonotonic 2>/dev/null); userspace=$(systemctl show -P UserspaceTimestampMonotonic 2>/dev/null)
if [ "${initrd:-0}" -gt 0 ]; then
    ms=$(( (userspace - initrd) / 1000 ))
    if [ $ms -lt 3000 ]; then pass "initramfs stage: ${ms} ms"; else fail "initramfs stage: ${ms} ms (is a graphics driver in it? sudo lsinitrd /boot/initramfs-linux.img | grep -E 'nvidia|i915')"; fi
fi
journalctl -b -q --no-pager 2>/dev/null | grep -q 'Found ordering cycle' && fail "systemd found a loop between services" || pass "no loop between services"
systemctl --failed --no-legend 2>/dev/null | grep -q . && fail "failed units: $(systemctl --failed --no-legend | awk '{print $2}' | xargs)" || pass "no failed system units"

# ------------------------------------------------------------------ memory, 60 s after login
head1 "Idle memory in this session (goal: under 800 MB 'used')"
if [ "$S" != none ] && [ "${1:-}" != "--no-wait" ]; then
    age=$(ps -o etimes= -C "$WMPROC" 2>/dev/null | sort -n | head -1 | tr -d ' ')
    if [ -n "$age" ] && [ "$age" -lt 60 ]; then info "logged in ${age}s ago: waiting $((60 - age))s so autostart settles"; sleep $((60 - age)); fi
fi
used=$(free -m | awk '/^Mem:/ {print $3}')
if [ "$used" -lt 800 ]; then pass "free -m used: ${used} MB"; else fail "free -m used: ${used} MB (close browsers and other apps, then run again)"; fi
info "$(awk '{ v[$1] = $2 / 1024 } END { d = v["MemTotal:"] - v["MemFree:"] - v["Buffers:"] - v["Cached:"] - v["AnonPages:"] - v["Slab:"] - v["KernelStack:"] - v["PageTables:"] - v["VmallocUsed:"] - v["Percpu:"]
    printf "programs %d MB, shared + graphics buffers %d MB, kernel %d MB, held by drivers about %d MB", v["AnonPages:"], v["Shmem:"], v["Slab:"] + v["KernelStack:"] + v["PageTables:"] + v["VmallocUsed:"] + v["Percpu:"], d }' /proc/meminfo)"
q=$(pgrep -u "$USER" -f 'qs -p /usr/local/share/duo/shell' | head -1)
if [ -n "$q" ]; then
    rss=$(awk '/^VmRSS/ {print int($2/1024)}' /proc/"$q"/status); anon=$(awk '/^RssAnon/ {print int($2/1024)}' /proc/"$q"/status)
    info "Quickshell: ${rss} MB resident, ${anon} MB of it its own (the rest is shared libraries, counted as cache by free)"
else
    fail "the shell is not running (start it: duo restart-shell)"
fi
info "largest processes:"; ps -eo rss=,comm= --sort=-rss | head -8 | awk '{printf "          %7.1f MB  %s\n", $1/1024, $2}'

# ------------------------------------------------------------------ sessions
head1 "Sessions"
if pacman -Qq xorg-xwayland >/dev/null 2>&1; then fail "xorg-xwayland is installed"; else pass "xorg-xwayland is not installed"; fi
if pgrep -a Xwayland >/dev/null; then fail "Xwayland is running: $(pgrep -a Xwayland)"; else pass "no Xwayland process"; fi
systemctl is-active -q greetd && pass "login screen (greetd) is running" || fail "greetd is not running"
others=""
for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
    [ -e "$f" ] || continue
    case "${f##*/}" in sway.desktop|i3.desktop|i3-with-shmlog.desktop) ;; *) others="$others ${f##*/}" ;; esac
done
[ -n "$others" ] && info "other session files exist (the login screen does not show them):$others"
case "$S" in
    sway) [ -z "${DISPLAY:-}" ] && pass "no X11 DISPLAY in this session" || fail "DISPLAY is set in the Wayland session: $DISPLAY"
          [ -z "$(systemctl --user show-environment 2>/dev/null | grep -E '^(DISPLAY|I3SOCK)=')" ] && pass "user services see no X11 variables" || fail "user services still see X11 variables" ;;
    i3)   [ -z "${WAYLAND_DISPLAY:-}" ] && pass "no WAYLAND_DISPLAY in this session" || fail "WAYLAND_DISPLAY is set in the X11 session"
          [ -z "$(systemctl --user show-environment 2>/dev/null | grep -E '^(WAYLAND_DISPLAY|SWAYSOCK)=')" ] && pass "user services see no Wayland variables" || fail "user services still see Wayland variables" ;;
esac

# ------------------------------------------------------------------ GPU
head1 "GPU"
NV=/sys/bus/pci/devices/0000:01:00.0
if [ -r "$NV/power/runtime_status" ]; then
    st=$(cat "$NV/power/runtime_status")
    [ "$st" = suspended ] && pass "NVIDIA GPU is asleep (runtime_status=suspended)" || info "NVIDIA GPU is $st (fine while a game or prime-run app runs; otherwise wait 10 s and check again)"
else info "no NVIDIA GPU at 0000:01:00.0"; fi
info "(never use nvidia-smi to check this: it wakes the GPU)"
if [ "$S" = i3 ] && command -v glxinfo >/dev/null; then
    d=$(glxinfo -B 2>/dev/null | sed -n 's/^OpenGL renderer string: //p'); n=$(prime-run glxinfo -B 2>/dev/null | sed -n 's/^OpenGL renderer string: //p')
    case "$d" in *Intel*) pass "desktop renders on: $d" ;; *) info "desktop renders on: $d" ;; esac
    case "$n" in *NVIDIA*) pass "prime-run renders on: $n (Minecraft uses this: Prism has 'Use discrete GPU' on)" ;; *) fail "prime-run did not reach the NVIDIA GPU: ${n:-no output}" ;; esac
    info "in Minecraft, press F3: the right side should name the NVIDIA GeForce RTX 3050"
fi
grep -q '^UseDiscreteGpu=true' "$HOME/.local/share/PrismLauncher/prismlauncher.cfg" 2>/dev/null && pass "Prism Launcher: discrete GPU on" || info "Prism Launcher: discrete GPU setting not found"

# ------------------------------------------------------------------ power
head1 "Power"
p=$(powerprofilesctl get 2>/dev/null); ac=0
for s in /sys/class/power_supply/*; do [ "$(cat "$s/type" 2>/dev/null)" = Mains ] && [ "$(cat "$s/online" 2>/dev/null)" = 1 ] && ac=1; done
info "on $([ $ac = 1 ] && echo AC || echo battery), profile: ${p:-unknown}"
{ [ $ac = 1 ] && [ "$p" = balanced ]; } || { [ $ac = 0 ] && [ "$p" = power-saver ]; } && pass "profile matches the power source" || info "profile was changed by hand (it resets at the next plug/unplug)"

# ------------------------------------------------------------------ look
head1 "Contrast (WCAG)"
if table=$(python3 "$REPO/tools/contrast.py"); then pass "every palette pair is at least AA ($(tail -1 <<< "$table"))"; else fail "a palette pair is below AA (run the command below)"; fi
info "full table: python3 $REPO/tools/contrast.py"

# ------------------------------------------------------------------ undo
head1 "Undo"
last=$(ls -d /var/backups/duo/20* 2>/dev/null | tail -1)
[ -n "$last" ] && info "sudo $REPO/install.sh --rollback ${last##*/}" || info "no backups found"

printf '\n%s\n' "$([ $FAILS = 0 ] && printf '\e[32mAll checks passed.\e[0m' || printf '\e[31m%s check(s) failed.\e[0m' $FAILS)"
[ "$FAILS" = 0 ]
