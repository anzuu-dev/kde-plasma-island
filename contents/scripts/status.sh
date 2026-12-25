#!/usr/bin/env bash
# Flags are supplied by StatusWidget. Tests provide a temporary sysfs tree.
export LC_ALL=C
sys=${ISLAND_SYSFS:-/sys}
proc=${ISLAND_PROCFS:-/proc}
cpu= ram= temp= rx= wifi= bt= volume= percent= state=
f_cpu=${1:-0} f_ram=${2:-0} f_temp=${3:-0} f_net=${4:-0}
f_wifi=${5:-0} f_bt=${6:-0} f_vol=${7:-0} f_bat=${8:-0} f_sensors=${9:-0}
if (( f_cpu || f_ram || f_net )); then
    # Keep per-interface counters separate so resets cannot cancel each other out.
    sources=()
    if (( f_cpu )) && [[ -r $proc/stat ]]; then sources+=("$proc/stat"); fi
    if (( f_ram )) && [[ -r $proc/meminfo ]]; then sources+=("$proc/meminfo"); fi
    if (( f_net )) && [[ -r $proc/net/dev ]]; then sources+=("$proc/net/dev"); fi
    IFS=@ read -r cpu ram rx < <(awk -v c="$f_cpu" -v r="$f_ram" -v n="$f_net" '
        r && /^MemAvailable:/ && $2 ~ /^[0-9]+$/ {avail=$2; haveAvail=1}
        r && /^MemTotal:/ && $2 ~ /^[0-9]+$/ {mem=$2}
        c && /^cpu / && NF>=6 {
            for(i=2;i<=9 && i<=NF;i++) {
                if ($i !~ /^[0-9]+$/) {total=0; next}
                total+=$i
            }
            idle=$5+$6
        }
        n && /^ *(eth|en|wl)[[:alnum:]_.-]*:/ {
            sub(/^ +/,""); sub(/:/," ")
            if (NF>=10 && $2 ~ /^[0-9]+$/ && $10 ~ /^[0-9]+$/) {
                counters=counters sep $1 ":" $2 ":" $10
                sep=" "
            }
        }
        END {
            if (total) printf "%.0f %.0f", idle, total
            printf "@"
            if (mem && haveAvail && avail<=mem) printf "%d %.0f %.0f", (mem-avail)*100/mem, mem-avail, mem
            printf "@%s\n", counters
        }' "${sources[@]}" </dev/null)
fi
if (( f_temp )); then
    for d in "$sys"/class/hwmon/hwmon* "$sys"/class/thermal/thermal_zone*; do
        if [[ -f $d/name ]]; then
            read -r name < "$d/name" || continue
            case $name in coretemp|k10temp|zenpower|cpu_thermal) file=$d/temp1_input ;; *) continue ;; esac
        elif [[ -f $d/type ]]; then
            read -r name < "$d/type" || continue
            case $name in x86_pkg_temp|cpu-thermal|cpu_thermal|cpu-therm) file=$d/temp ;; *) continue ;; esac
        else
            continue
        fi
        [[ -r $file ]] && read -r raw < "$file" && [[ $raw =~ ^-?[0-9]+$ ]] || continue
        temp="$((raw / 1000)) $name"
        # Optional sensor list only while the temperature page is open.
        if [[ $f_sensors == 1 ]]; then
            for sensor in "$d"/temp[0-9]_input "$d"/temp[0-9][0-9]_input "$d"/temp[0-9][0-9][0-9]*_input; do
                [[ -r $sensor ]] && read -r value < "$sensor" && [[ $value =~ ^-?[0-9]+$ ]] || continue
                key=${sensor%_input}
                caption=${key##*/}
                if [[ -r ${key}_label ]]; then read -r caption < "${key}_label"; fi
                caption=${caption//[^a-zA-Z0-9.-]/_}
                temp+=" $caption:$((value / 1000))"
            done
        fi
        break
    done
fi
if (( f_wifi )); then
    while IFS= read -r line; do
        if [[ $line == yes:* ]]; then wifi=${line#yes:}; break; fi
    done < <(timeout 1.5 nmcli -t -e no -f active,ssid dev wifi list --rescan no)
fi
if (( f_bt )); then
    bt=0
    for adapter in "$sys"/class/bluetooth/hci*; do
        id=${adapter##*/}
        [[ -d $adapter && $id =~ ^hci[0-9]+$ ]] || continue
        powered=$(timeout 0.4 busctl get-property org.bluez "/org/bluez/$id" org.bluez.Adapter1 Powered) || continue
        if [[ $powered == "b true" ]]; then bt=1; break; fi
    done
fi
if (( f_vol )); then volume=$(timeout 1 wpctl get-volume @DEFAULT_AUDIO_SINK@); fi
if (( f_bat )); then
    count=0 sum=0 energy=0 full=0 weighted=0
    for d in "$sys"/class/power_supply/*; do
        [[ -r $d/type ]] && [[ $(<"$d/type") == Battery ]] || continue
        [[ -r $d/scope && $(<"$d/scope") == Device ]] && continue
        [[ -r $d/present && $(<"$d/present") == 0 ]] && continue
        [[ -r $d/capacity ]] && read -r pct < "$d/capacity" && [[ $pct =~ ^[0-9]+$ ]] && (( pct <= 100 )) || continue
        ((count++, sum+=pct))
        if [[ -r $d/energy_now && -r $d/energy_full ]]; then
            now=$(<"$d/energy_now"); max=$(<"$d/energy_full")
            if [[ $now =~ ^[0-9]+$ && $max =~ ^[0-9]+$ ]] && (( max > 0 && now <= max )); then
                ((weighted++, energy+=now, full+=max))
            fi
        fi
        label=Unknown
        if [[ -r $d/status ]]; then read -r label < "$d/status"; fi
        case "$label" in
            Discharging) state=$label ;;
            Charging) [[ $state == Discharging ]] || state=$label ;;
            *) [[ -z $state || $state == Full ]] && state=$label ;;
        esac
    done
    if (( count && weighted == count )); then percent=$(((100*energy + full/2)/full))
    elif (( count )); then percent=$(((sum+count/2)/count)); fi
fi
printf '%s|||%s|||%s|||%s|||%s|||%s|||%s|||%s|||%s\n' "$cpu" "$ram" "$temp" "$rx" "$bt" "$volume" "$percent" "$state" "$wifi"
