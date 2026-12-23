# Compile apps once per build, without waiting for an idle and charging device
BUILD="$(getprop ro.unica.timestamp)"
DONE=/data/local/tmp/.unica_dexopt

battery()
{
    dumpsys battery | sed -n "s/^  $1: //p"
}

# Stop at 40 C, the first skin temperature step of siop_a14_exynos850
ready()
{
    [ "$(battery level)" -ge 30 ] && [ "$(battery temperature)" -lt 400 ]
}

[ "$(cat "$DONE" 2> /dev/null)" = "$BUILD" ] && exit 0
sleep 120
ready || exit 0

# Never start it again for this build, the daily job compiles what is left
echo "$BUILD" > "$DONE" || exit 1
while sleep 10; do
    ready || { cmd package bg-dexopt-job --cancel; break; }
done &
cmd package bg-dexopt-job
kill $! 2> /dev/null
