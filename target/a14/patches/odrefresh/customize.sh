ART_APEX="$WORK_DIR/system/system/apex/com.google.android.art_compressed.apex"
INIT_RC="$WORK_DIR/system/system/etc/init/hw/init.rc"
SEPOLICY="$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"

if [ "$(grep -c "^    start odsign$" "$INIT_RC")" != "1" ]; then
    ABORT "odsign start not found in /system/system/etc/init/hw/init.rc"
fi
if ! grep -q "^(allow init art_apex_dir (dir (mounton)))$" "$SEPOLICY"; then
    ABORT "init mounton rule not found in /system/system/etc/selinux/plat_sepolicy.cil"
fi

LOG "- Adding /system/system/bin/odrefresh_speed"
ART_VERSION="$(python3 "$MODPATH/patch_odrefresh.py" "$ART_APEX" "$WORK_DIR/system/system/bin/odrefresh_speed")" || \
    ABORT "Failed to patch odrefresh"
SET_METADATA "system" "system/bin/odrefresh_speed" 0 2000 755 "u:object_r:odrefresh_exec:s0"

# The versioned path is missing once the ART APEX is updated, the stock odrefresh runs then
if ! grep -q "odrefresh_speed" "$INIT_RC"; then
    LOG "- Mounting odrefresh_speed in /system/system/etc/init/hw/init.rc"
    EVAL "sed -i \"/^    start odsign$/i\\\\
    mount none /system/bin/odrefresh_speed /apex/com.android.art@$ART_VERSION/bin/odrefresh bind\\\\
    mount none /apex/com.android.art@$ART_VERSION/bin/odrefresh /apex/com.android.art/bin/odrefresh bind\" \"$INIT_RC\""
fi
if ! grep -q "init odrefresh_exec (file (mounton))" "$SEPOLICY"; then
    LOG "- Allowing init to mount over odrefresh in /system/system/etc/selinux/plat_sepolicy.cil"
    EVAL "sed -i \"/^(allow init art_apex_dir (dir (mounton)))$/a (allow init odrefresh_exec (file (mounton)))\" \"$SEPOLICY\""
fi

unset ART_APEX ART_VERSION INIT_RC SEPOLICY
