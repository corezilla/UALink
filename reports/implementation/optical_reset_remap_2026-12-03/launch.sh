#!/usr/bin/env bash
set -u
export PATH=/home/a7048/ualink-c37-20261202-r1/git-user/usr/bin:/usr/local/bin:/usr/bin:/bin
export GIT_EXEC_PATH=/home/a7048/ualink-c37-20261202-r1/git-user/usr/lib/git-core
export LOCPATH=/home/a7048/tools/fc4-python/locales
IFS=: read -r physical_hierarchy physical_controllers physical_cgroup < /proc/self/cgroup
/home/a7048/tools/amd/2025.2/Vivado/bin/vivado -mode batch -source /home/a7048/ualink-c44-20261203-r1/source/scripts/ma_x3_optical_reset_remap.tcl -tclargs /home/a7048/ualink-full-system-20261202-c23-r4/HIFM /home/a7048/ualink-c39-20261203-r1/physical/route.dcp /home/a7048/ualink-c39-20261203-r1/physical/chosen.tsv /home/a7048/ualink-c37-20261202-r1/build/board /home/a7048/ualink-c26-20261202/native-r3/project/ualink_phy_cosim.srcs/sources_1/ip /home/a7048/ualink-c44-20261203-r1/physical ualink-optical-reset-c44-20261203
physical_status=$?
cat "/sys/fs/cgroup$physical_cgroup/memory.peak" > /home/a7048/ualink-c44-20261203-r1/cgroup-memory-peak-bytes.txt
cat "/sys/fs/cgroup$physical_cgroup/memory.events" > /home/a7048/ualink-c44-20261203-r1/cgroup-memory-events.txt
printf '%s\n' "$physical_status" > /home/a7048/ualink-c44-20261203-r1/process-exit.txt
exit "$physical_status"
