#!/bin/sh

script_dir=$(dirname "$0")
script_dir=$(
	cd "$script_dir"
	pwd
)
extrakto="$script_dir/../extrakto_plugin.py"

pane_id=$1

# read all options in one tmux call (fields separated by \037) instead of one per option
us=$(printf '\037')
IFS="$us" read -r split_direction split_size popup_size popup_position <<OPTS
$(tmux display-message -p "#{@extrakto_split_direction}${us}#{@extrakto_split_size}${us}#{@extrakto_popup_size}${us}#{@extrakto_popup_position}")
OPTS
split_direction=${split_direction:-a}
split_size=${split_size:-7}
popup_size=${popup_size:-90%}
popup_position=${popup_position:-C}

if [ "$split_direction" = "a" ]; then
	if [ -n "$(tmux list-commands popup 2>/dev/null)" ]; then
		split_direction="p"
	else
		split_direction="v"
	fi
fi

extra_options=""
if [ -n "$2" ]; then
	# requires tmux 3.3 * Add -e flag to set an environment variable for a popup.
	extra_options="-e extrakto_inital_mode=$2"
fi

if [ "$split_direction" = "p" ]; then
	popup_width=${popup_size%%,*}
	popup_height=${popup_size#*,}

	popup_x=${popup_position%%,*}
	popup_y=${popup_position#*,}

	rc=129
	while [ $rc -eq 129 ]; do
		tmux popup \
			-w "${popup_width}" \
			-h "${popup_height:-${popup_width}}" \
			-x "${popup_x}" \
			-y "${popup_y:-$popup_x}" \
			$extra_options \
			-E "${extrakto} ${pane_id} popup"
		rc=$?
	done
	exit $rc
else
	# set remain-on-exit on the new pane in the same tmux call, rather than
	# spawning another tmux inside the pane before the plugin starts
	tmux split-window \
		-${split_direction} \
		$extra_options \
		-l ${split_size} "${extrakto} ${pane_id} split" \; \
		set-option -p remain-on-exit off
fi
