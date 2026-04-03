include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI interface for sys-update
LUCI_DEPENDS:=+sys-update
LUCI_PKGARCH:=all
PKG_VERSION:=0.1
PKG_RELEASE:=1
PKG_LICENSE:=GPL-3.0
PKG_MAINTAINER:=Buktop

include $(TOPDIR)/feeds/luci/luci.mk

# compile rule
$(eval $(call BuildPackage,luci-app-sys-update))