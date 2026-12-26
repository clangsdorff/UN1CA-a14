VBIMG="$FW_DIR/$(cut -d "/" -f 1 -s <<< "$TARGET_FIRMWARE")_$(cut -d "/" -f 2 -s <<< "$TARGET_FIRMWARE")/avb/vbmeta.img"
if [ ! -f "$VBIMG" ]; then
    echo "- vbmeta.img not found: ${VBIMG//$SRC_DIR\//}; skipping AVB property spoofing."
    sed -i '/^rezetprop -n ro\.boot\.vbmeta\./d' \
        "$WORK_DIR/system/system/bin/prophide.sh"
else
    if ! VBMETA_INFO="$(python3 "$MODPATH/read_vbmeta_info.py" "$VBIMG")"; then
        ABORT "Unable to parse vbmeta image: ${VBIMG//$SRC_DIR\//}"
        return 1
    fi
    read -r AVBSIZE PK_OFFSET PK_SIZE <<< "$VBMETA_INFO"
    if ! [[ "$AVBSIZE" =~ ^[0-9]+$ && "$PK_OFFSET" =~ ^[0-9]+$ && "$PK_SIZE" =~ ^[0-9]+$ ]]; then
        ABORT "Invalid vbmeta header values: $VBMETA_INFO"
        return 1
    fi

    sed -i \
        -e "s|VB_SIZE|$AVBSIZE|g" \
        -e "s|PK_OFFSET|$PK_OFFSET|g" \
        -e "s|PK_SIZE|$PK_SIZE|g" \
        "$WORK_DIR/system/system/bin/prophide.sh"
fi

SEPOLICY="$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"

sed -i \
    -e "/^(allow init init_exec\b/ s/)))/ execute_no_trans)))/" \
    -e "/^(typeattributeset exec_type\b/ s/))/prophide_exec ))/" \
    -e "/^(typeattributeset file_type\b/ s/))/prophide_exec ))/" \
    -e "/^(typeattributeset system_file_type\b/ s/))/prophide_exec ))/" \
    -e "/^(typeattributeset domain\b/ s/))/prophide ))/" \
    "$SEPOLICY"

# process (init) -> /system/bin/prophide.sh (prophide_exec) -> process (prophide)  |
# A                                                                                V
# | /system/bin/rezetprop (init_exec) <- /system/bin/toybox (prophide) <- /system/bin/sh (prophide)
cat <<'EOF' >> "$SEPOLICY"
; Added by unica/mods/prophide/customize.sh
; types
(type prophide)
(roletype object_r prophide)
(type prophide_exec)
(roletype object_r prophide_exec)
; init -> prophide_exec -> prophide
(typetransition init prophide_exec process prophide)
(allow init prophide (process (transition)))
(allow init prophide (process (noatsecure rlimitinh siginh)))
(allow init prophide (fd (use)))
; prophide -> init_exec -> init
(typetransition prophide init_exec process init)
(allow prophide init (process (transition)))
(allow prophide init (process (noatsecure rlimitinh siginh)))
; block access
(allow prophide block_device (blk_file (read open getattr ioctl)))
(allow prophide emmcblk_device (blk_file (read open getattr ioctl)))
; allow calling init_exec by escalating when needed
(allow init prophide_exec (file (read open execute getattr map)))
(allow prophide init_exec (file (read open execute getattr map)))
; allow calling system binaries without domain change
(allow prophide shell_exec (file (read open execute getattr map execute_no_trans)))
(allow prophide system_file (file (read open execute getattr map execute_no_trans)))
(allow prophide toolbox_exec (file (read open execute getattr map execute_no_trans)))
(allow prophide prophide_exec (file (entrypoint read open execute getattr map)))
EOF

unset VBIMG VBMETA_INFO AVBSIZE PK_OFFSET PK_SIZE SEPOLICY
