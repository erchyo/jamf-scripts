#!#!/bin/sh
#!
#!crntusr="$(/usr/bin/stat -f %Su /dev/console)"
#!brewchk="$(/usr/bin/sudo -i -u "$crntusr" /usr/bin/which brew)"
#!
#!if [ -z "$brewchk" ]
#!then
#!	echo "<result>no</result>"
#!else
#!	echo "<result>$brewchk</result>"
#!fi


#!/bin/sh

loggedInUser=$(stat -f %Su /dev/console)

arch=$(/usr/bin/arch)

brewPath=""

if [ "$arch" == "arm64" ]; then
	brewPath="/opt/homebrew/bin/brew"
	
else
	brewPath="/usr/local/bin/brew"
fi

if [ -e "${brewPath}" ]
then
	brewed=$(sudo -u "${loggedInUser}" "${brewPath}" list)
	
else
	brewed="Nothing Installed"
fi

echo "<result>$brewed</result>"

exit 0