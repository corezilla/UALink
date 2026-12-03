#!/usr/bin/env bash
# Execution/resource wrapper only. Frozen DUT/fixture comes from the r2 tag.
set -u
case "$1:$2" in fast:positive|slow:positive|fast:bad-root) ;; *) exit 2;; esac
replay_base=/home/a7048/ualink-c43-20261203-r1
replay_mode=$1
replay_variant=$2
export PATH=/home/a7048/ualink-c37-20261202-r1/git-user/usr/bin:/usr/local/bin:/usr/bin:/bin
export GIT_EXEC_PATH=/home/a7048/ualink-c37-20261202-r1/git-user/usr/lib/git-core
IFS=: read -r replay_hierarchy replay_controllers replay_cgroup < /proc/self/cgroup
/usr/bin/python3 "$replay_base/source-r2/scripts/run_optical_timed_replay.py" --export /home/a7048/ualink-c40-20261203-r1/export-r1 --filters "$replay_base/export-r2" --hifm /home/a7048/ualink-full-system-20261202-c23-r4/HIFM --out "$replay_base/$replay_mode-$replay_variant-r2" --tag ualink-optical-timed-c43-r2-20261203 --mode "$replay_mode" --variant "$replay_variant"
replay_status=$?
# Keep this parent in the cgroup until the kernel high-water record is saved.
replay_output="$replay_base/$replay_mode-$replay_variant-r2"
cat "/sys/fs/cgroup$replay_cgroup/memory.peak" > "$replay_output/cgroup-memory-peak-bytes.txt"
cat "/sys/fs/cgroup$replay_cgroup/memory.events" > "$replay_output/cgroup-memory-events.txt"
cat "/sys/fs/cgroup$replay_cgroup/cpu.stat" > "$replay_output/cgroup-cpu-stat.txt"
printf '%s\n' "$replay_status" > "$replay_output/process-exit.txt"
exit "$replay_status"
