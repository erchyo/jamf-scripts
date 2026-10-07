#!/bin/bash

set -x

# Get the Wi-Fi interface name
wifi_interface=$(/usr/sbin/networksetup -listallhardwareports | grep -E '(Wi-Fi|AirPort)' | awk '/Hardware Port:/{print $3}')

if [ -n "$wifi_interface" ]; then
  echo "Setting IPv6 to Link-local only on interface: $wifi_interface"
  /usr/sbin/networksetup -setv6LinkLocal "$wifi_interface"
  if [ $? -eq 0 ]; then
    echo "Successfully set IPv6 to Link-local only on $wifi_interface."
  else
    echo "Error setting IPv6 to Link-local only on $wifi_interface."
  fi
else
  echo "Could not determine the Wi-Fi interface name."
fi

exit 0