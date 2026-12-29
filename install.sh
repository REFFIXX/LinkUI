#!/bin/sh
# LinkUI on your own OpenWrt:
#   sh -c "$(wget -qO- https://raw.githubusercontent.com/REFFIXX/LinkUI/apk/install.sh)"
# It looks at the router first, asks two questions, and installs with OpenWrt's own package
# manager. LuCI stays on the router. To remove it: apk del milkui
# Without questions: add  sh replace  or  sh beside  at the end, and  all  after it for the extras.
SOURCE='https://raw.githubusercontent.com/REFFIXX/LinkUI/apk'
# KB that it takes: on flash that compresses (most routers), and on any other storage (eMMC, SD card, PC)
NEED=3044
NEED_PLAIN=7610
# The extras: page of LinkUI, MB, its first package, its name, what it is for. The page's own Install
# button has the rest (features/packages/rpcd.uc); build.py stops when the two differ. The big ones
# come last. All of them wait for their switch. Compressed memory has none, so it is not here.
EXTRAS='data-statistics|2|nlbwmon|Data usage|how much each device uses
speed-limit|1|kmod-sched-flower|Speed limits|hold back one device
dynamic-dns|2|ddns-scripts|Dynamic DNS|a name for your home address
mwan3|2|mwan3|Multi-WAN|two internet lines, or a backup
sqm|2|sqm-scripts|Smart Queue|no lag while someone downloads
upnp|2|miniupnpd-nftables|UPnP|game consoles open their own ports
wireguard|2|kmod-wireguard|WireGuard VPN|get home from outside, or use a VPN
banip|3|banip|banIP|block known bad addresses
iphone|10|kmod-usb-net-ipheth|iPhone over USB|its internet, by cable
dns|14|dnsproxy|Encrypted DNS|nobody on the line reads your lookups
adguardhome|40|adguardhome|AdGuard Home|block ads for every device
tailscale|40|tailscale|Tailscale|reach home without open ports'
# MB that stay free for the settings and logs of the router
SPARE=8

# each text on a line of its own
say() { printf '%s\n' "$@"; }

# Colours and the logo, for a terminal that shows them. Any other one gets plain text.
looks() {
	fancy= g= b= p= y= d= w= o=
	if [ -t 1 ] && [ -z "$NO_COLOR" ]; then
		case $TERM in xterm* | screen* | tmux* | rxvt* | *color* | alacritty | foot*) fancy=1 ;; esac
	fi
	[ -n "$fancy" ] || return 0
	e=$(printf '\033')
	g="$e[38;5;148m" b="$e[38;5;81m" p="$e[38;5;197m" y="$e[38;5;186m" d="$e[38;5;245m" w="$e[1m" o="$e[0m"
}
logo() {
	[ -n "$fancy" ] || { say '' '== LinkUI ==' ''; return; }
	say '' \
		"  $g██╗     ██╗███╗   ██╗██╗  ██╗$b██╗   ██╗██╗$o" \
		"  $g██║     ██║████╗  ██║██║ ██╔╝$b██║   ██║██║$o" \
		"  $g██║     ██║██╔██╗ ██║█████╔╝ $b██║   ██║██║$o" \
		"  $g██║     ██║██║╚██╗██║██╔═██╗ $b██║   ██║██║$o" \
		"  $g███████╗██║██║ ╚████║██║  ██╗$b╚██████╔╝██║$o" \
		"  $g╚══════╝╚═╝╚═╝  ╚═══╝╚═╝  ╚═╝$b ╚═════╝ ╚═╝$o" \
		"  ${d}One smooth UI for the router you already have$o" ''
}
title() { say "$b$1$o  $w$2$o" ''; }
# option NUMBER NAME LINE...
option() {
	say "  $g$1$o  $w$2$o"
	shift 2
	for line; do say "     $d$line$o"; done
}
# The answer is read from the terminal: the script itself can be the input (wget | sh).
ask() {
	printf '%s' "$y$1$o "
	read -r answer </dev/tty || exit 1
}

# While something runs: working TEXT, once a second. Then done_with ok|no TEXT.
turn=0
working() {
	[ -n "$fancy" ] || return 0
	turn=$((turn + 1))
	case $((turn % 4)) in 0) mark='|' ;; 1) mark='/' ;; 2) mark='-' ;; *) mark='\' ;; esac
	printf '\r  %s %s ' "$b$mark$o" "$1"
}
done_with() {
	if [ -z "$fancy" ]; then
		[ "$1" = ok ] && say "  $2: ok" || say "  $2: $3"
	elif [ "$1" = ok ]; then
		printf '\r  %s %s\033[K\n' "$g✔$o" "$2"
	else
		printf '\r  %s %s\033[K\n' "$p✘$o" "$2: $3"
	fi
}
# run TEXT COMMAND...: with its output in $log
run() {
	text=$1
	shift
	"$@" >"$log" 2>&1 &
	job=$!
	while kill -0 "$job" 2>/dev/null; do
		working "$text"
		sleep 1
	done
	wait "$job"
}

stop() {
	printf '\n%sLinkUI is not installed:%s %s\n' "$p" "$o" "$1" >&2
	[ -z "$2" ] || printf '%s\n' "$2" >&2
	exit 1
}

# The port where the pages are, as the end of the address: nothing for the usual one.
page_address() {
	host=$(uci -q get network.lan.ipaddr)
	host=${host%% *}
	host=${host%%/*}
	host=${host:-the address of the router}
	scheme=http port=
	# nginx sends its visitors to the right port by itself
	[ -z "$nginx" ] || { echo "http://$host"; return; }
	for scheme in http https; do
		usual=80
		[ $scheme = http ] || usual=443
		for listen in $(uci -q get uhttpd.main.listen_$scheme); do
			case ${listen##*:} in $usual) port=$usual; break ;; *) port=${port:-${listen##*:}} ;; esac
		done
		[ -z "$port" ] || break
	done
	[ -z "$port" ] || [ "$port" = "$usual" ] || host=$host:$port
	[ -n "$port" ] || scheme=http
	echo "$scheme://$host"
}

free_mb() { echo $(($(df -k /etc | awk 'END { print $(NF-2) }') / 1024)); }

# What this router lacks and has room for, in $fits; the names of what does not fit, in $big; all
# that it lacks, in $lacks.
choose_extras() {
	fits= big= lacks= total=0
	room=$(($(free_mb) - SPARE - $1))
	left=$room
	while IFS='|' read -r page mb package name about; do
		# what is there already has its own settings, and stays as it is
		apk info -e "$package" >/dev/null 2>&1 && continue
		[ "$page" != iphone ] || [ -n "$(ls /sys/bus/usb/devices 2>/dev/null)" ] || continue
		lacks="$lacks $page"
		if [ "$left" -lt "$mb" ]; then
			big="$big${big:+, }$name"
			continue
		fi
		left=$((left - mb)) total=$((total + mb))
		fits="$fits $page"
	done <<-LIST
	$EXTRAS
	LIST
}
# about PAGE: its line of the list, in $mb, $name, and $about
about() {
	IFS='|' read -r page mb package name about <<-LINE
	$(say "$EXTRAS" | grep "^$1|")
	LINE
}
chosen() { case " $picked " in *" $1 "*) return 0 ;; esac; return 1; }
# The list to choose from: numbers add and take away, Enter goes on.
pick_extras() {
	picked= wrong=
	while :; do
		n=0 used=0
		say ''
		for one in $lacks; do
			about "$one"
			n=$((n + 1))
			box="$d[ ]$o"
			chosen "$one" && box="$g[x]$o" && used=$((used + mb))
			printf '  %s%2s%s %s %-16s %s%3s MB  %s%s\n' "$g" "$n" "$o" "$box" "$name" "$d" "$mb" "$about" "$o"
		done
		say '' "  Chosen: about $used MB, and there is room for $room MB."
		[ -z "$wrong" ] || say "  $p$wrong$o"
		wrong=
		ask 'Numbers to add or take away (like 1 4 7), or Enter to go on:'
		[ -n "$answer" ] || break
		for number in $(say "$answer" | tr -c '0-9\n' ' '); do
			n=0
			for one in $lacks; do
				n=$((n + 1))
				[ "$n" = "$number" ] || continue
				about "$one"
				if chosen "$one"; then
					picked=$(say " $picked " | sed "s/ $one / /")
					used=$((used - mb))
				elif [ $((used + mb)) -gt "$room" ]; then
					wrong="There is no room for $name too."
				else
					picked="$picked $one"
					used=$((used + mb))
				fi
			done
		done
	done
	# in the order of the list: the big ones last
	fits=
	for one in $lacks; do ! chosen "$one" || fits="$fits $one"; done
	big=
}

# packages METHOD [ARGUMENTS]: into $answer. An extra such as Multi-WAN restarts the service that
# answers here, so no answer means: ask again.
packages() {
	tries=0
	until answer=$(ubus -t 60 call milkui.packages "$@" 2>/dev/null) && [ -n "$answer" ]; do
		tries=$((tries + 1))
		[ "$tries" -lt 60 ] || return 1
		working "$text"
		sleep 1
	done
}
# The Install button of each page, one after the other. All of it stays off until its page turns it on.
add_extras() {
	i=0
	until ubus list milkui.packages >/dev/null 2>&1; do
		i=$((i + 1))
		[ "$i" -lt 30 ] || { say 'The extras have to wait: LinkUI does not answer yet. Their pages have an Install button.'; return; }
		sleep 1
	done
	failed= added= count=0 all=$(say "$fits" | wc -w)
	for extra in $fits; do
		about "$extra"
		count=$((count + 1))
		text="[$count/$((all))] $name"
		if [ "$(free_mb)" -lt $((mb + SPARE)) ]; then
			done_with no "$text" 'no room left'
			failed=1
			continue
		fi
		packages need "{\"page\":\"$extra\"}"
		while [ "$(jsonfilter -s "$answer" -e '@.busy' 2>/dev/null)" = true ]; do
			working "$text"
			sleep 1
			packages need_status
		done
		if [ "$(jsonfilter -s "$answer" -e '@.ok' 2>/dev/null)" = true ]; then
			done_with ok "$text"
			added=1
		else
			done_with no "$text" 'not now'
			why=$(jsonfilter -s "$answer" -e '@.error' 2>/dev/null | head -n 1)
			[ -z "$why" ] || say "      $d$why$o"
			failed=1
		fi
	done
	# its page counts from the install on; here it waits for its switch like the others
	case " $fits " in *' data-statistics '*)
		uci -q batch <<-'UCI'
			set milkui.datastats=datastats
			set milkui.datastats.enabled=0
			commit milkui
		UCI
		/etc/init.d/milkui-data-statistics restart >/dev/null 2>&1 ;;
	esac
	[ -z "$failed" ] || say '' 'What is missing has an Install button on its page.'
}

main() {
	looks
	choice=$1 extras=$2
	case $extras in '' | all) ;; *) stop "\"$extras\" is not a choice." 'Use all, or leave it out.' ;; esac
	case $choice in '' | replace | beside) ;; *) stop "\"$choice\" is not a choice." 'Use replace or beside.' ;; esac

	# 1. does it fit this router?
	[ -r /etc/openwrt_release ] || stop 'this is not OpenWrt.'
	. /etc/openwrt_release
	[ "$(id -u)" = 0 ] || stop 'log in as root first.'
	case $DISTRIB_ID in Milk* | LinkWRT*) stop "this router has $DISTRIB_ID, and that has it already." ;; esac
	case $DISTRIB_RELEASE in
		SNAPSHOT*) ;;
		[0-9]*.[0-9]*)
			major=${DISTRIB_RELEASE%%.*} minor=${DISTRIB_RELEASE#*.}
			minor=${minor%%[!0-9]*}
			[ "$major" -gt 25 ] || { [ "$major" = 25 ] && [ "${minor#0}" -ge 12 ]; } ||
				stop "this router has OpenWrt $DISTRIB_RELEASE." 'LinkUI needs OpenWrt 25.12 or newer: https://openwrt.org/toh/start' ;;
		*) stop "OpenWrt \"$DISTRIB_RELEASE\" is not known here." ;;
	esac
	command -v apk >/dev/null || stop 'this OpenWrt has no apk.' 'LinkUI needs OpenWrt 25.12 or newer.'
	if command -v swconfig >/dev/null && [ -n "$(swconfig list 2>/dev/null)" ]; then
		stop 'the switch of this router uses the old swconfig driver.' 'LinkUI works with routers that use DSA.'
	fi
	memory=$(($(sed -n 's/^MemTotal: *\([0-9]*\).*/\1/p' /proc/meminfo) / 1024))
	[ "$memory" -ge 100 ] || stop "the router has $memory MB of memory." 'It needs 128 MB.'
	room=$(df -k /etc | awk 'END { print $(NF-2) }')
	case $(awk '$2 == "/overlay" { print $3 }' /proc/mounts) in ubifs | jffs2) ;; *) NEED=$NEED_PLAIN ;; esac
	[ -e /usr/share/milkui/addon ] || [ "$room" -ge "$NEED" ] || stop "there is $((room / 1024)) MB free on the router, and it needs $((NEED / 1024 + 1)) MB."
	# LuCI on nginx: LinkUI is there too, but the start page is nginx's own
	nginx= uhttpd_on=
	if pidof nginx >/dev/null && ! pidof uhttpd >/dev/null; then
		nginx=1
		[ -x /etc/init.d/uhttpd ] && /etc/init.d/uhttpd enabled && uhttpd_on=1
	fi
	model=$(cat /tmp/sysinfo/model 2>/dev/null)
	logo
	say "  ${d}Router$o     ${model:-unknown}" \
		"  ${d}OpenWrt$o    $DISTRIB_RELEASE" \
		"  ${d}Memory$o     $memory MB" \
		"  ${d}Free room$o  $((room / 1024)) MB" ''

	# 2. the questions
	asked= added=
	now=$(uci -q get milkui.luci.start)
	if [ -n "$nginx" ]; then
		say 'The web server of this router is nginx. LinkUI goes next to LuCI, at /milkui/.' ''
		[ -n "$choice$now" ] || ( : </dev/tty ) 2>/dev/null || stop 'nobody can answer the question here.' "Add your choice at the end: sh beside"
		[ -n "$choice$now" ] || asked=1
		choice=beside
	elif [ -z "$choice" ] && [ -n "$now" ]; then
		[ "$now" = luci ] && choice=beside || choice=replace
	elif [ -z "$choice" ]; then
		( : </dev/tty ) 2>/dev/null || stop 'nobody can answer the question here.' "Add your choice at the end: sh replace  or  sh beside"
		title '1 of 2' 'How do you want it?'
		option 1 'In the place of LuCI (suggested)' \
			'The address of your router opens LinkUI.' \
			'LuCI stays on the router, and opens again under LuCI Access.'
		option 2 'Next to LuCI' 'All stays as it is, and LinkUI is at /milkui/.'
		say ''
		while :; do
			ask 'Your choice [1]:'
			case $answer in '' | 1) choice=replace; break ;; 2) choice=beside; break ;; esac
			say 'Type 1 or 2.'
		done
		say ''
		asked=1
	fi
	choose_extras $((NEED / 1024 + 1))
	if [ -n "$asked" ] && [ -z "$extras" ] && [ -n "$fits" ]; then
		title '2 of 2' 'Do you want the extras too?'
		for extra in $fits; do
			about "$extra"
			printf '     %-16s %s%3s MB  %s%s\n' "$name" "$d" "$mb" "$about" "$o"
		done
		[ -z "$big" ] || say '' "     ${y}No room for: $big.$o"
		say ''
		option 1 'Everything, the complete LinkUI (suggested)' "About $total MB more. All of them stay off until you turn them on in LinkUI."
		option 2 'Let me choose' 'Pick the ones that you want from a list.'
		option 3 'Only LinkUI' 'Each page has an Install button for later.'
		say ''
		while :; do
			ask 'Your choice [1]:'
			case $answer in '' | 1) extras=all; break ;; 2) pick_extras; extras=all; break ;; 3) break ;; esac
			say 'Type 1, 2, or 3.'
		done
		say ''
	fi

	# 3. the source with its key, and the package
	key=/etc/apk/keys/milkui.pem list=/etc/apk/repositories.d/milkui.list
	new=
	[ -e "$list" ] || new=1
	give_up() {
		[ -z "$new" ] || rm -f "$key" "$list"
		stop "$1" "$2"
	}
	trap 'give_up "it was stopped."' INT TERM
	mkdir -p /etc/apk/keys /etc/apk/repositories.d
	cat >"$key" <<-'KEY'
	-----BEGIN PUBLIC KEY-----
	MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAExkniqsN2LNMEqnKMFNrS94/7sLNs
	E4uSd9bGWZtfQYLJNlHC0DMSz/8CXVbI9M8DryU5qRk4Fi/Y41LOCPFczQ==
	-----END PUBLIC KEY-----
	KEY
	say "$SOURCE/packages.adb" >"$list"
	say "${w}Installing LinkUI$o"
	log=/tmp/milkui-install.log
	run 'Getting the list of packages' apk --timeout 15 --wait 120 update
	if ! apk search -e milkui 2>/dev/null | grep -q .; then
		done_with no 'Getting the list of packages' 'no answer'
		give_up 'its source does not answer.' "Is the router online, and is its clock right? It says: $(date). More in $log"
	fi
	done_with ok 'Getting the list of packages'
	# from here on it finishes, also when the window of the terminal is closed
	# Not TERM: with it a lock of OpenWrt can't be given back, and the install waits for ever.
	trap '' HUP INT PIPE
	trap - TERM
	# what is there already stays as it is: only packages that are missing come with it
	# another program can use the package manager just now, as after a start
	if ! run 'LinkUI and what it needs' apk --timeout 15 --wait 120 add milkui; then
		done_with no 'LinkUI and what it needs' 'it did not work'
		cat "$log" >&2
		# half of it can be there, as when the storage is full
		[ -z "$new" ] || apk --wait 120 del milkui >/dev/null 2>&1
		give_up 'the package manager said no (see above). Nothing of your settings has changed.'
	fi
	[ -z "$now" ] || run 'The newest version' apk --timeout 15 --wait 120 upgrade milkui
	done_with ok 'LinkUI and what it needs'
	rm -f "$log"

	# 4. the start page
	[ "$choice" = beside ] && start=luci || start=milkui
	uci set milkui.luci.start=$start
	uci commit milkui
	/usr/libexec/milkui/start-page apply
	if [ -n "$nginx" ]; then
		# LinkUI brings uhttpd along, and two web servers can't have one port
		/etc/init.d/uhttpd stop >/dev/null 2>&1
		[ -n "$uhttpd_on" ] || /etc/init.d/uhttpd disable
	else
		/etc/init.d/uhttpd restart >/dev/null 2>&1
	fi
	done_with ok 'The start page'

	# 5. the extras. LinkUI works already, so from here on it can be stopped.
	if [ "$extras" = all ] && [ -n "$fits" ]; then
		trap - INT
		say '' "${w}Installing the extras$o  ${d}This can take a few minutes.$o"
		add_extras
	fi
	[ "$extras" != all ] || [ -z "$big" ] || say '' "No room for: $big."
	where=/
	[ "$choice" = replace ] || where=/milkui/
	say '' "$g${w}Done.$o Open ${b}$(page_address)$where$o and log in with the password of the router."
	[ -z "$added" ] || say '' "The extras are installed, and all of them are ${y}OFF$o." \
		'Open the page of each one that you want to use in LinkUI, and turn it on there.' \
		'Until then your internet and DNS work as before.' ''
	[ "$choice" = beside ] || uci -q get uhttpd.main.ucode_prefix | grep -q luci-closed ||
		say 'LuCI stays open too, at /cgi-bin/luci/: the web server of this OpenWrt is too old to close it. The newest OpenWrt can.'
	grep -q '^root:[^:*!x]' /etc/shadow 2>/dev/null || say 'The router has no password yet. LinkUI helps you to set one.'
	say "${d}To remove it: apk del milkui$o" ''
}

# the last line, so that half a download does nothing
main "$1" "$2"
