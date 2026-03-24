#!/bin/ash


SYSUPGRADE_CONF_PATH="/etc/sysupgrade.conf"
SYS_UPDATE_D_PATH="/etc/sys-update.d/"
RCLOCAL_PATH="/etc/rc.local"
ATTEND_CONF_PATH="/etc/config/attendedsysupgrade"
STRING_RC_LOCAL='(sleep 60; /etc/sys-update.d/install.sh >/tmp/install.log 2>&1)'

# Проверяем сохранеятся ли /etc/sys-update.d/ после sysupgrade
# Если нету устанавливаем
echo "Проверяем настройки sysupgrade"
if grep -F "$SYS_UPDATE_D_PATH" "$SYSUPGRADE_CONF_PATH" > /dev/null; then
  echo "sysupgrade настроено"
else
  echo "Sysupgrade - OK"
  echo "$SYS_UPDATE_D_PATH" >> "$SYSUPGRADE_CONF_PATH"
fi

search_path=$(grep -F "$STRING_RC_LOCAL" "$RCLOCAL_PATH")

# Проверяем  /etc/rc.local
# При необходимости настраиваем
echo "Проверяем настройки rc.local"
if grep -F "$STRING_RC_LOCAL" "$RCLOCAL_PATH" > /dev/null; then
  echo "rc.local настроено"
else
  echo "rc.local - OK"
  sed -i "/exit 0/i\\$STRING_RC_LOCAL" "$RCLOCAL_PATH"
fi

# Проверяем ownt
for i in (owut check -v 2>&1 | grep 'missing to-version' | grep -v ERROR | awk '{print $1}'); do
  





#config owut 'owut'
#        list remove 'update-podkop'
#        list remove 'luci-app-update-podkop'
#        list remove 'podkop'
#        list remove 'luci-i18n-podkop-ru'
#        list remove 'luci-app-podkop'
#        list remove 'sing-box'




#  luci-app-podkop                v0.7.14-r1                                  missing to-version
#  luci-app-update-podkop         0.1-r1                                      missing to-version
#  luci-i18n-podkop-ru            0.260124.35204                              missing to-version
#  podkop                         v0.7.14-r1                                  missing to-version
#  update-podkop                  0.1-r1                                      missing to-version
# ERROR: Checks reveal errors, do not upgrade









#(sleep 60; /etc/sys-update.d/install.sh >/tmp/install.log 2>&1) &