#!/usr/bin/env bash
# Only NetworkManager object paths enter this helper. The system secret agent
# handles authentication. No settings are created, modified or deleted.
set -eu
service=org.freedesktop.NetworkManager
root=/org/freedesktop/NetworkManager
action=$1
if [[ $action == scan ]]; then
    exec timeout 12 nmcli device wifi rescan
fi
profile=$2 device=$3
[[ $profile =~ ^/org/freedesktop/NetworkManager/Settings/[0-9]+$ ]]
[[ $device =~ ^/org/freedesktop/NetworkManager/Devices/[0-9]+$ ]]
case $action in
    connect)
        ap=$4
        [[ $ap =~ ^/org/freedesktop/NetworkManager/AccessPoint/[0-9]+$ ]]
        exec busctl --system --timeout=25s --quiet call "$service" "$root" "$service" ActivateConnection ooo "$profile" "$device" "$ap"
        ;;
    disconnect)
        # Recheck both the device and its saved profile before disconnecting.
        reply=$(busctl --system --timeout=4s get-property "$service" "$device" "$service.Device" ActiveConnection)
        [[ $reply =~ ^o\ \"(/org/freedesktop/NetworkManager/ActiveConnection/[0-9]+)\"$ ]]
        active=${BASH_REMATCH[1]}
        saved=$(busctl --system --timeout=4s get-property "$service" "$active" "$service.Connection.Active" Connection)
        [[ $saved == "o \"$profile\"" ]]
        exec busctl --system --timeout=6s --quiet call "$service" "$root" "$service" DeactivateConnection o "$active"
        ;;
    *) exit 2 ;;
esac
