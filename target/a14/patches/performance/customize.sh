# MSC0 needs 6 ms to scale the wallpaper while an app is dragged up, the default limit is 4 ms
HEX_PATCH "$WORK_DIR/vendor/lib64/libexynosdisplay.so" \
    "80008052e303142a9400805294db0394a80240f9" "80008052e303142af400805294db0394a80240f9"
