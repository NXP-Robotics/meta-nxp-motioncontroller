FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

require ${THISDIR}/preempt-rt-switch.inc

NXP_PREEMPT_RT_CONFIG = "${@'preempt-rt-on.cfg' if d.getVar('NXP_PREEMPT_RT_ENABLE') == '1' else 'preempt-rt-off.cfg'}"

SRC_URI:append = " \
    file://${NXP_PREEMPT_RT_CONFIG} \
    file://0001-net-enetc-add-enetc_pci_uio-UIO-driver-for-EtherCAT-.patch \
    file://0002-enetc-uio-preserve-si-drvdata.patch \
    file://0003-s32n79-add-enetc4-ethercat-dt-node.patch;patchdir=${WORKDIR} \
"

DELTA_KERNEL_DEFCONFIG:append = " ${NXP_PREEMPT_RT_CONFIG}"
