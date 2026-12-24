#!/bin/sh
set -eu

PCI=0000:00:00.0
NATIVE_IF=enp0s0f0

check_ready() {
    driver=$(basename "$(readlink /sys/bus/pci/devices/$PCI/driver 2>/dev/null || true)")
    test "$driver" = enetc_pci_uio
    echo "driver=$driver"

    found=0
    for u in /sys/class/uio/uio*; do
        test -e "$u/name" || continue
        name=$(cat "$u/name")
        case "$name" in
            enetc_pci_uio*)
                map0_name=$(cat "$u/maps/map0/name")
                map0_size=$(cat "$u/maps/map0/size")
                map1_size=$(cat "$u/maps/map1/size")
                echo "UIO=$u map0=$map0_name:$map0_size map1=$map1_size"
                test "$map0_name" = BD_SPACE
                found=1
                ;;
        esac
    done
    test "$found" -eq 1
}

mkdir -p /dev/hugepages /tmp/fake-soc/soc0
mountpoint -q /dev/hugepages || mount -t hugetlbfs hugetlbfs /dev/hugepages
echo 64 > /sys/kernel/mm/hugepages/hugepages-2048kB/nr_hugepages
echo S32N > /tmp/fake-soc/soc0/soc_id
mountpoint -q /sys/bus/soc/devices || mount --bind /tmp/fake-soc /sys/bus/soc/devices

# Normal test workflow calls this once after boot. If UIO is already active,
# validate it and leave the live ENETC instance untouched; repeated unbind /
# bind cycles can deadlock the NXP userspace-master initialization path.
current_driver=$(basename "$(readlink /sys/bus/pci/devices/$PCI/driver 2>/dev/null || true)")
if test "$current_driver" = enetc_pci_uio; then
    check_ready
    exit 0
fi

# First preparation after boot: switch from native ENETC to UIO exactly once.
if ip link show "$NATIVE_IF" >/dev/null 2>&1; then
    ip link set "$NATIVE_IF" down
fi

if test -n "$current_driver" && test -e "/sys/bus/pci/drivers/$current_driver/unbind"; then
    echo "$PCI" > "/sys/bus/pci/drivers/$current_driver/unbind"
fi

# Reloading avoids stale ENETC queue state between repeated tests.
modprobe -r enetc_pci_uio 2>/dev/null || true
modprobe enetc_pci_uio
echo enetc_pci_uio > "/sys/bus/pci/devices/$PCI/driver_override"
echo "$PCI" > /sys/bus/pci/drivers/enetc_pci_uio/bind

# Allow ENETC, the switch and the EtherCAT slave link to settle.
sleep 5
check_ready

