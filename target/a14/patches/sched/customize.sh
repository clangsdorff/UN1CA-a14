# HyPer writes its default shares on start, over the 2048 that the kernel gives to the UI groups
HYPER_CONFIG="$WORK_DIR/vendor/etc/hyper/config_vendor.json"
for i in "TOPAPP_SHARE" "FOREGROUND_SHARE"; do
    if ! sed -n "/\"$i\"/,/DefaultValue/p" "$HYPER_CONFIG" | grep -q '"DefaultValue": "1024"'; then
        ABORT "$i default not found in /vendor/etc/hyper/config_vendor.json"
    fi
    LOG "- Setting the $i default to 2048 in /vendor/etc/hyper/config_vendor.json"
    EVAL "sed -i '/\"$i\"/,/DefaultValue/ s/\"1024\"/\"2048\"/' \"$HYPER_CONFIG\""
done
unset HYPER_CONFIG
