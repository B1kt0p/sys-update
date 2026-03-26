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

echo "Проверяем пакеты версии которых отсутствуют"
uci delete attendedsysupgrade.owut 2>/dev/null
uci commit attendedsysupgrade
missing_packet=$(owut check -v 2>&1 \
| grep 'missing to-version' \
| grep -v ERROR | awk '{print $1}')
i=0
uci set attendedsysupgrade.owut='owut'
for pakage in $missing_packet; do
i=$((i+1))
[ -n "$pakage" ] && uci add_list attendedsysupgrade.owut.remove="$pakage"
done
[ -n "$pakage" ] && uci add_list attendedsysupgrade.owut.remove='sing-box'
uci commit attendedsysupgrade
echo "В исключение добавлено $i пакетов:"
echo "$ $missing_packet"

echo "Все настроено. Начинаем установку"
$(ouwt upgrade --force)


