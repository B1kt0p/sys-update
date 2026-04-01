include $(TOPDIR)/rules.mk

PKG_NAME:=sys-update
PKG_VERSION:=0.1
PKG_RELEASE:=1
PKG_MAINTAINER:=Buktop

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)

include $(INCLUDE_DIR)/package.mk

define Package/sys-update
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=System update tool
  DEPENDS:=+owut +uci
endef

define Package/sys-update/description
  System update helper package.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/sys-update/install
	$(CP) ./files/* $(1)/
endef

$(eval $(call BuildPackage,sys-update))