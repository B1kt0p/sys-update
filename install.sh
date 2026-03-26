#!/bin/ash

REPO="https://api.github.com/repos/B1kt0p/update-podkop/releases/latest"
DOWNLOAD_DIR="/tmp/update-podkop"
COUNT=3
SYS_UPDATE_D_PATH="/etc/sys-update.d/"
SYSUPGRADE_CONF_PATH="/etc/sysupgrade.conf"
STRING_RC_LOCAL='(sleep 60; /etc/sys-update.d/install.sh >/tmp/install.log 2>&1)'
RCLOCAL_PATH="/etc/rc.local"

# Проверяем сохранеятся ли /etc/sys-update.d/ после sysupgrade
# Если нету устанавливаем
echo "Проверяем настройки sysupgrade"
if grep -F "$SYS_UPDATE_D_PATH" "$SYSUPGRADE_CONF_PATH" > /dev/null; then
  echo "Удаляем запись в sysupgrade"
  sed -i "\@$SYS_UPDATE_D_PATH@d" "$SYSUPGRADE_CONF_PATH"
else
  echo "Sysupgrade - OK. Удалять ничего не пришлось."
  echo "$SYS_UPDATE_D_PATH" >> "$SYSUPGRADE_CONF_PATH"
fi


PKG_IS_APK=0
command -v apk >/dev/null 2>&1 && PKG_IS_APK=1

rm -rf "$DOWNLOAD_DIR"
mkdir -p "$DOWNLOAD_DIR"

msg() {
    printf "\033[32;1m%s\033[0m\n" "$1"
}

pkg_is_installed() {
    local pkg_name="$1"

    if [ "$PKG_IS_APK" -eq 1 ]; then
        apk list --installed | grep -q "^$pkg_name"
    else
        opkg list-installed | grep -q "^$pkg_name[[:space:]]"
    fi
}

pkg_remove() {
    local pkg_name="$1"

    if [ "$PKG_IS_APK" -eq 1 ]; then
        apk del "$pkg_name"
    else
        opkg remove --force-depends "$pkg_name"
    fi
}

pkg_list_update() {
    if [ "$PKG_IS_APK" -eq 1 ]; then
        apk update
    else
        opkg update
    fi
}

pkg_install() {
    local pkg_file="$1"

    if [ "$PKG_IS_APK" -eq 1 ]; then
        apk add --allow-untrusted "$pkg_file"
    else
        opkg install "$pkg_file"
    fi
}

get_pkg_ext() {
    if [ "$PKG_IS_APK" -eq 1 ]; then
        echo "apk"
    else
        echo "ipk"
    fi
}

get_system_arch() {
    if [ "$PKG_IS_APK" -eq 1 ]; then
        apk --print-arch 2>/dev/null
    else
        opkg print-architecture 2>/dev/null \
        | awk '
            $1 == "arch" && $2 != "all" && $2 != "noarch" {
                if ($3 > prio) {
                    prio = $3
                    arch = $2
                }
            }
            END {
                print arch
            }
        '
    fi
}

download_with_retry() {
    local url="$1"
    local filename filepath attempt

    filename=$(basename "$url")
    filepath="$DOWNLOAD_DIR/$filename"
    attempt=0

    while [ "$attempt" -lt "$COUNT" ]; do
        msg "Download $filename (count $((attempt + 1)))..."
        if wget -q -O "$filepath" "$url"; then
            if [ -s "$filepath" ]; then
                msg "$filename successfully downloaded"
                return 0
            fi
        fi

        msg "Download error for $filename. Retrying..."
        rm -f "$filepath"
        attempt=$((attempt + 1))
    done

    msg "Failed to download $filename after $COUNT attempts"
    return 1
}

main() {
    local PKG_EXT ARCH MAIN_PKG_URL LUCI_PKG_URL
    local url filename

    /usr/sbin/ntpd -q -p 194.190.168.1 -p 216.239.35.0 -p 216.239.35.4 -p 162.159.200.1 -p 162.159.200.123

    pkg_list_update || {
        echo "Packages list update failed"
        exit 1
    }

    PKG_EXT="$(get_pkg_ext)"
    ARCH="$(get_system_arch)"

    if [ -z "$ARCH" ]; then
        msg "Failed to determine system architecture"
        exit 1
    fi

    msg "Detected architecture: $ARCH"
    msg "Expected package extension: .$PKG_EXT"

    wget -qO- "$REPO" \
    | tr ',' '\n' \
    | grep '"browser_download_url"' \
    | sed 's/.*"browser_download_url":"//; s/".*//' \
    | while read -r url; do
        filename=$(basename "$url")

        case "$filename" in
            luci-app-update-podkop_*_all."$PKG_EXT")
                echo "$url" > "$DOWNLOAD_DIR/luci.url"
                ;;
            update-podkop_*_"$ARCH"."$PKG_EXT")
                echo "$url" > "$DOWNLOAD_DIR/main.url"
                ;;
        esac
    done

    if [ -f "$DOWNLOAD_DIR/main.url" ]; then
        MAIN_PKG_URL="$(cat "$DOWNLOAD_DIR/main.url")"
        download_with_retry "$MAIN_PKG_URL" || exit 1
    else
        msg "Package for architecture $ARCH not found"
        exit 1
    fi

    if [ -f "$DOWNLOAD_DIR/luci.url" ]; then
        LUCI_PKG_URL="$(cat "$DOWNLOAD_DIR/luci.url")"
        download_with_retry "$LUCI_PKG_URL"
    else
        msg "LuCI package for architecture all not found"
    fi

    if ! ls "$DOWNLOAD_DIR"/*update-podkop*."$PKG_EXT" >/dev/null 2>&1; then
        msg "No packages were downloaded successfully"
        exit 1
    fi

    for pkg in update-podkop luci-app-update-podkop; do
        file=""
        for f in "$DOWNLOAD_DIR"/"$pkg"*."$PKG_EXT"; do
            if [ -f "$f" ]; then
                file=$(basename "$f")
                break
            fi
        done

        if [ -n "$file" ]; then
            msg "Installing $file..."
            pkg_install "$DOWNLOAD_DIR/$file" || {
                msg "Installation failed: $file"
                exit 1
            }
            sleep 3
        fi
    done

    find "$DOWNLOAD_DIR" -type f -name '*update-podkop*' -exec rm -f {} \;
    rm -f "$DOWNLOAD_DIR/main.url" "$DOWNLOAD_DIR/luci.url"

"$SYS_UPDATE_D_PATH/podkop-install.sh"
}

main

# Проверяем  /etc/rc.local
# При необходимости настраиваем.
# Если будет ошибка то процесс установки запуститься 
# После перезагрузи еще раз
echo "Проверяем настройки rc.local"
if grep -F "$STRING_RC_LOCAL" "$RCLOCAL_PATH" > /dev/null; then
  echo "Удаляем запись в rc.local"
 sed -i "\@$STRING_RC_LOCAL@d" "$RCLOCAL_PATH" 
else
  echo "rc.local - OK. Удалять ничего не пришлось!"
fi
exit 0