ODSIGN="$WORK_DIR/system/system/bin/odsign"
SEPOLICY="$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"

if ! grep -q "^(typetransition odsign odrefresh_exec process odrefresh)$" "$SEPOLICY"; then
    ABORT "odrefresh domain not found in /system/system/etc/selinux/plat_sepolicy.cil"
fi

# /apex/com.android.art/bin/odrefresh -> /system/bin/odrefresh_speed
HEX_PATCH "$ODSIGN" \
    "2f617065782f636f6d2e616e64726f69642e6172742f62696e2f6f647265667265736800" \
    "2f73797374656d2f62696e2f6f64726566726573685f7370656564000000000000000000"

LOG "- Building /system/system/lib64/libodrefresh_poll.so"
EVAL "clang --target=aarch64-linux-android -fuse-ld=lld -O2 -ffreestanding -nostdlib -shared -s \
    -Wl,-soname,libodrefresh_poll.so \"$MODPATH/poll.c\" -o \"$WORK_DIR/system/system/lib64/libodrefresh_poll.so\"" || \
    ABORT "Failed to build libodrefresh_poll.so"

SET_METADATA "system" "system/lib64/libodrefresh_poll.so" 0 0 644 "u:object_r:system_lib_file:s0"

LOG "- Allowing odrefresh_speed to run odrefresh in /system/system/etc/selinux/plat_sepolicy.cil"
EVAL "sed -i \"/^(typetransition odsign odrefresh_exec process odrefresh)$/a (allow odrefresh odrefresh_exec (file (execute_no_trans)))\" \"$SEPOLICY\""

unset ODSIGN SEPOLICY
