#!/bin/sh

URL="https://downloads.1password.com/mac"
case "$(arch)" in
  arm64)
    FILE="1Password-latest-aarch64.zip"
    ;;
    
  i386)
    FILE="1Password-latest.zip"
    ;;
esac

cd /tmp
sudo killall -m '1Pass.*'
curl -sLO "${URL}/${FILE}"
unzip "${FILE}"
rm -rf /Applications/1Password.app
cp -Rf 1Password.app /Applications/1Password.app
rm -rf 1Password.app
rm -f "${FILE}"
exit 0