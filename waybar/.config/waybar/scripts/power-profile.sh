#!/usr/bin/env bash
# Power profile (power-profiles-daemon) for the Waybar tools drawer.
#   power-profile.sh            — JSON for Waybar: icon, tooltip, class = the profile name
#   power-profile.sh menu       — Rofi menu with the profiles this machine supports
#   power-profile.sh next       — the next profile in a circle: saver → balanced → performance
#   power-profile.sh set NAME   — power-saver | balanced | performance
# After a change the module is refreshed by signal 10 (see custom/power-profile).

source ~/.config/theme/lang.sh       # t "English" "Русский"

order=(power-saver balanced performance)

icon() {
    case $1 in
        power-saver) printf '\U000F032A' ;;      # leaf
        performance) printf '\U000F04C5' ;;      # speedometer
        *)           printf '\U000F0F85' ;;      # speedometer-medium
    esac
}

title() {
    case $1 in
        power-saver) t "Power saver" "Энергосбережение" ;;
        performance) t "Performance" "Производительность" ;;
        *)           t "Balanced" "Сбалансированный" ;;
    esac
}

hint() {
    case $1 in
        power-saver) t "longer on battery, quieter fans" "дольше от батареи, тише вентиляторы" ;;
        performance) t "full speed, more heat and noise" "полная скорость, больше тепла и шума" ;;
        *)           t "the everyday default" "режим на каждый день" ;;
    esac
}

current() { powerprofilesctl get 2>/dev/null; }

# Profiles the hardware offers (performance is missing on some machines), in our order
available() {
    local have p
    have=$(powerprofilesctl list 2>/dev/null | sed -nE 's/^[* ] *([a-z-]+):$/\1/p')
    for p in "${order[@]}"; do grep -qx "$p" <<< "$have" && echo "$p"; done
}

notify() {
    notify-send -a "$(t Power Питание)" -i preferences-system-power \
        -h string:x-canonical-private-synchronous:power-profile "$@"
}

set_profile() {
    local err
    if err=$(powerprofilesctl set "$1" 2>&1); then
        notify "$(icon "$1")  $(title "$1")" "$(hint "$1")"
    else
        notify "$(t "Couldn't switch the profile" "Не удалось сменить режим")" "$err"
    fi
    pkill -RTMIN+10 -x waybar
}

status() {
    local cur
    cur=$(current)
    if [[ -z $cur ]]; then
        printf '{"text":"%s","tooltip":"%s","class":"unavailable"}\n' "$(icon balanced)" \
            "$(t "power-profiles-daemon is not running" "power-profiles-daemon не запущен")"
        return
    fi
    printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$(icon "$cur")" \
        "$(t "Power profile: $(title "$cur")\\nLeft click — menu · Right click — next" \
             "Режим работы: $(title "$cur")\\nЛКМ — меню · ПКМ — следующий")" "$cur"
}

next() {
    local cur i
    local -a list
    cur=$(current)
    mapfile -t list < <(available)
    (( ${#list[@]} )) || return
    for i in "${!list[@]}"; do
        [[ ${list[i]} == "$cur" ]] && { set_profile "${list[(i + 1) % ${#list[@]}]}"; return; }
    done
    set_profile "${list[0]}"
}

menu() {
    local cur rows="" sel idx=0 i=0 p
    cur=$(current)
    if [[ -z $cur ]]; then
        notify "$(t "Power profiles are unavailable" "Режимы работы недоступны")" \
               "$(t "power-profiles-daemon is not running" "power-profiles-daemon не запущен")"
        return
    fi
    local here="  <span alpha='50%'>· $(t current текущий)</span>"

    while read -r p; do
        rows+="$p"$'\t'"$(icon "$p")  <b>$(title "$p")</b>  <span alpha='55%'>$(hint "$p")</span>"
        [[ $p == "$cur" ]] && { rows+="$here"; idx=$i; }
        rows+=$'\n'
        ((i++))
    done < <(available)

    sel=$(printf '%s' "$rows" | rofi -dmenu -i -markup-rows -p "$(icon "$cur") " \
            -mesg "$(t "Power profile" "Режим работы")" \
            -selected-row "$idx" -display-columns 2 -display-column-separator $'\t' \
            -theme-str "window { width: 560px; } listview { lines: $i; }") || return 0
    sel=${sel%%$'\t'*}
    [[ $sel == "$cur" ]] || set_profile "$sel"
}

case $1 in
    menu) menu ;;
    next) next ;;
    set)  set_profile "$2" ;;
    *)    status ;;
esac
