# util-linux commands are already provided by ubuntu-base.
# Avoid an unsatisfied RPM dependency on "util-linux = 24.04.4".
RDEPENDS:${PN}:remove = "util-linux"
