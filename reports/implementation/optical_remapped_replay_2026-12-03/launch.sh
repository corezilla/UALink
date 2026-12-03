#!/usr/bin/env bash
# Execution/resource wrapper only; stimulus and gates come from the frozen tag.
set -u
case "$1:$2" in functional:positive|functional:negative|fast:positive|slow:positive) ;; *) exit 2;; esac
replay_base=/home/a7048/ualink-c45-20261203-r1
replay_mode=$1
replay_variant=$2
export PATH=/home/a7048/ualink-c37-20261202-r1/git-user/usr/bin:/usr/local/bin:/usr/bin:/bin
export GIT_EXEC_PATH=/home/a7048/ualink-c37-20261202-r1/git-user/usr/lib/git-core
IFS=: read -r replay_hierarchy replay_controllers replay_cgroup < /proc/self/cgroup
/usr/bin/python3 "$replay_base/source/scripts/run_optical_timed_replay.py" --export "$replay_base/producer" --filters "$replay_base/export" --hifm /home/a7048/ualink-full-system-20261202-c23-r4/HIFM --out "$replay_base/$replay_mode-$replay_variant" --tag ualink-optical-remapped-c45-20261203 --mode "$replay_mode" --variant "$replay_variant"
replay_status=$?
replay_output="$replay_base/$replay_mode-$replay_variant"
cat "/sys/fs/cgroup$replay_cgroup/memory.peak" > "$replay_output/cgroup-memory-peak-bytes.txt"
cat "/sys/fs/cgroup$replay_cgroup/memory.events" > "$replay_output/cgroup-memory-events.txt"
cat "/sys/fs/cgroup$replay_cgroup/cpu.stat" > "$replay_output/cgroup-cpu-stat.txt"
printf '%s\n' "$replay_status" > "$replay_output/process-exit.txt"
exit "$replay_status"
