#!/bin/bash
set -euo pipefail

user=${TUXEE_USER:-tuxee}
home="/home/$user"

# Grant the desktop user access to the host GPU device nodes passed into the container.
grant_gpu_access() {
	local device="$1" gid group
	[[ -e "$device" ]] || return 0
	gid=$(stat -c "%g" "$device")
	group=$(getent group "$gid" | cut -d: -f1 || true)
	if [[ -z "$group" ]]; then
		group="render"
		groupadd --gid "$gid" "$group"
	fi
	usermod --append --groups "$group" "$user"
}

grant_gpu_access /dev/dri/card0
grant_gpu_access /dev/dri/renderD128

run_lms() {
	runuser -u "$user" -- env HOME="$home" lms "$@"
}

# LM Studio calls mkdtemp() in this directory; create it up front so it never ENOENTs.
ensure_temp_dir() {
	runuser -u "$user" -- env HOME="$home" mkdir -p -m 0700 -- "$home/.lmstudio/.internal/temp"
}

ensure_temp_dir

SERVER_URL="http://127.0.0.1:1234/v1/models"

wait_for_server() {
	echo "Waiting for server to be ready..."

	for _ in {1..30}; do
		if curl -fsS "$SERVER_URL" >/dev/null 2>&1; then
			echo "Server is ready"
			return 0
		fi

		sleep 1
	done

	echo "Server did not become ready in 30s"
	return 1
}

update_runtimes() {
	echo "Refreshing runtime catalog..."
	run_lms runtime get --list --allow-incompatible >/dev/null 2>&1 || true

	echo "Updating installed runtimes..."
	run_lms runtime update --all --yes --allow-incompatible
}

run_lms server start --bind 0.0.0.0

case "${LMS_UPDATE:-}" in
true | yes | 1)
	if wait_for_server; then
		update_runtimes || echo "Runtime update failed, continuing startup"
	else
		echo "Server is not ready, skipping runtime update"
	fi
	;;
*)
	echo "LMS_UPDATE is empty, skipping runtime update"
	;;
esac

trap 'exit 0' INT TERM
sleep infinity &
wait "$!"
