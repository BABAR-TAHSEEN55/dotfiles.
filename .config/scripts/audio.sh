#!/usr/bin/bash

RAPTOR_PACTL="alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Speaker__sink"
# ONEPLUS_PACTL="bluez_output.08:12:87:F3:FF:EB"
ONEPLUS_PACTL="bluez_output.08_12_87_F3_FF_EB.1"
ZEBRONICS_PACTL="alsa_output.usb-Zebronics_India_PVT_LTD_Zeb_SoundMX-00.analog-stereo"
BLACKSHARK_PACTL="alsa_output.usb-Generic_AB17X_USB_Audio_20241228172028-00.analog-stereo"
HAMMER_PACTL="bluez_output.CA_45_F5_CA_33_48.1"

CURRENT=$(pactl get-default-sink)

SINK_NAMES=()
SINK_LABELS=()

# Laptop speakers — always present, but check anyway for safety
if pactl list sinks short | grep -q "$RAPTOR_PACTL"; then
    SINK_NAMES+=("$RAPTOR_PACTL")
    SINK_LABELS+=("Laptop Speakers")
fi

if pactl list sinks short | grep -q "$ONEPLUS_PACTL"; then
    SINK_NAMES+=("$ONEPLUS_PACTL")
    SINK_LABELS+=("OnePlus Buds")
fi

if pactl list sinks short | grep -q "$ZEBRONICS_PACTL"; then
    SINK_NAMES+=("$ZEBRONICS_PACTL")
    SINK_LABELS+=("Zebronics")
fi

if pactl list sinks short | grep -q "$BLACKSHARK_PACTL"; then
    SINK_NAMES+=("$BLACKSHARK_PACTL")
    SINK_LABELS+=("BlackShark V2")
fi

if pactl list sinks short | grep -q "$HAMMER_PACTL"; then
    SINK_NAMES+=("$HAMMER_PACTL")
    SINK_LABELS+=("Hammer ")
fi

if [[ ${#SINK_NAMES[@]} -eq 0 ]]; then
    notify-send -t 1500 "Audio" "No audio sinks found"
    exit 1
fi

NEXT_INDEX=0
for i in "${!SINK_NAMES[@]}"; do
    if [[ "${SINK_NAMES[$i]}" == "$CURRENT" ]]; then
        NEXT_INDEX=$(( (i + 1) % ${#SINK_NAMES[@]} ))
        break
    fi
done

NEXT_PACTL="${SINK_NAMES[$NEXT_INDEX]}"
NEXT_LABEL="${SINK_LABELS[$NEXT_INDEX]}"

pactl set-default-sink "$NEXT_PACTL" && notify-send -t 500 "Audio" "$NEXT_LABEL"
