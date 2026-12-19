#!/bin/bash

declare -A prev_total prev_idle
last_sys=-10
last_docker_poll=-100
cpu="--%"
mem="--"
vram="--"
disk="--"
vram_dir=""
for _p in /sys/class/drm/card*/device/mem_info_vram_used; do
    if [[ -r "$_p" ]]; then
        vram_dir="${_p%/mem_info_vram_used}"
        break
    fi
done
docker_names=()
docker_state="off"
docker_idx=0
docker_str="docker: off"
docker_max_len=18
sleep_pid=""
refresh=0

cleanup() {
    [[ -n "$sleep_pid" ]] && kill "$sleep_pid" 2>/dev/null || true
    exit 0
}

on_usr1() {
    refresh=1
    [[ -n "$sleep_pid" ]] && kill "$sleep_pid" 2>/dev/null || true
}

trap cleanup INT TERM
trap on_usr1 USR1

update_sys_stats() {
    local label user nice system idle iowait irq softirq steal
    local total_now idle_now dt di pct pct_str
    local total_pct="--%"
    local cores=()

    while read -r label user nice system idle iowait irq softirq steal _; do
        [[ "$label" == cpu* ]] || break

        idle_now=$((idle + iowait))
        total_now=$((user + nice + system + idle + iowait + irq + softirq + steal))

        if (( ${prev_total[$label]:-0} > 0 )); then
            dt=$((total_now - prev_total[$label]))
            di=$((idle_now - prev_idle[$label]))
            if (( dt > 0 )); then
                pct=$(( (dt - di) * 100 / dt ))
            else
                pct=0
            fi
        elif (( total_now > 0 )); then
            pct=$(( (total_now - idle_now) * 100 / total_now ))
        else
            pct=0
        fi

        prev_total[$label]=$total_now
        prev_idle[$label]=$idle_now

        if [[ "$label" == "cpu" ]]; then
            printf -v total_pct "%2d%%" "$pct"
        else
            printf -v pct_str "%2d%%" "$pct"
            cores+=("$pct_str")
        fi
    done < /proc/stat

    cpu="${total_pct} [${cores[*]}]"
    mem=$(free -h | awk '/^Mem:/ {print $3 "/" $2}')
    if [[ -n "$vram_dir" && -r "$vram_dir/mem_info_vram_used" && -r "$vram_dir/mem_info_vram_total" ]]; then
        local vram_used vram_total used_x10 total_gi
        read -r vram_used < "$vram_dir/mem_info_vram_used"
        read -r vram_total < "$vram_dir/mem_info_vram_total"
        used_x10=$(( (vram_used * 10 + 536870912) / 1073741824 ))
        total_gi=$(( (vram_total + 536870912) / 1073741824 ))
        printf -v vram "%2d.%dGi/%dGi" $((used_x10 / 10)) $((used_x10 % 10)) "$total_gi"
    else
        vram="N/A"
    fi
    disk=$(df -P -h / | awk 'NR==2 {print $(NF-1)}')
    last_sys=$SECONDS
}

poll_docker() {
    local out
    if ! out=$(timeout 2 docker ps --format '{{.Names}}' 2>/dev/null); then
        docker_state="off"
        docker_names=()
    else
        docker_state="on"
        mapfile -t docker_names < <(printf '%s\n' "$out" | sed '/^$/d' | LC_ALL=C sort)
    fi
    last_docker_poll=$SECONDS
}

update_docker_display() {
    local count=${#docker_names[@]}
    if [[ "$docker_state" == "off" ]]; then
        docker_str="docker: off"
        return
    fi
    if (( count == 0 )); then
        docker_str="docker(0)"
        return
    fi

    docker_idx=$(( docker_idx % count ))
    local name="${docker_names[$docker_idx]}"
    if (( ${#name} > docker_max_len )); then
        local head=$(( docker_max_len * 2 / 5 ))
        local tail=$(( docker_max_len - 1 - head ))
        name="${name:0:head}…${name: -tail}"
    fi
    local padded
    printf -v padded "%-${docker_max_len}s" "$name"
    docker_str="docker(${count}): ${padded}"
    docker_idx=$(( (docker_idx + 1) % count ))
}

get_audio() {
    local sink label vol mute

    sink=$(pactl get-default-sink 2>/dev/null) || { echo "Vol: N/A"; return; }
    case "${sink,,}" in
        *hdmi*)   label="HDMI" ;;
        *iec958*) label="IEC958" ;;
        *bluez*)  label="BT" ;;
        *usb*)    label="USB" ;;
        *analog*) label="Analog" ;;
        "")       echo "Vol: None"; return ;;
        *)        label="${sink##*.}" ;;
    esac

    vol=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | awk -F'/' 'NR==1 { gsub(/[^0-9]/, "", $2); print $2 }')
    mute=$(pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | awk '{print $2}')

    if [[ -z "$vol" ]]; then
        echo "Vol($label): N/A"
    elif [[ "$mute" == "yes" ]]; then
        echo "Vol($label): MUTED (${vol}%)"
    else
        echo "Vol($label): ${vol}%"
    fi
}

while true; do
    refresh=0

    if (( SECONDS - last_sys >= 2 )); then
        update_sys_stats
        if (( SECONDS - last_docker_poll >= 10 )); then
            poll_docker
        fi
        update_docker_display
    fi

    audio=$(get_audio)
    date_time=$(date "+%Y-%m-%d %H:%M")

    echo "$docker_str | CPU: $cpu | Mem: $mem | VRAM: $vram | Disk: $disk | $audio | $date_time"

    if (( refresh )); then
        continue
    fi

    sleep 2 &
    sleep_pid=$!
    wait "$sleep_pid" 2>/dev/null || true
    sleep_pid=""
done
