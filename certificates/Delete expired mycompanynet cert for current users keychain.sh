#!/bin/bash

CURRENT_USER=$(stat -f "%Su" /dev/console)

sudo security delete-certificate -c "*.mycompanynet.com" /Users/$CURRENT_USER/Library/Keychains/login.keychain