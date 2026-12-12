#!/bin/zsh --no-rcs

# Report a failed download: the result routes to the failure notice, the reason fills its text.
install_failed()
{
	rm -f "$TEMPFILE"
	printf '{"alfredworkflow":{"arg":"failed","variables":{"update_check_error":"%s"}}}' "$1"
	exit 0
}

# Initialise
# Folder and file names can contain spaces (e.g. "Port Checker"), which must be encoded in the URL.
DESTINATION="$HOME/Downloads/$alfred_workflow_name.alfredworkflow"
REMOTE="https://raw.githubusercontent.com/sylumer/alfred_workflows/main/thoughtasylum/${${alfred_workflow_name:l}// /%20}/${alfred_workflow_name// /%20}.alfredworkflow"
TEMPFILE=$(mktemp -t workflow_update) || install_failed "Could not create a temporary file for the download."

# Download to a temporary file, so a failed download never replaces or opens anything.
http_code=$(curl -sL --max-time 120 -w '%{http_code}' -o "$TEMPFILE" "$REMOTE")
curl_status=$?
case $curl_status in
	0) ;;
	6) install_failed "No internet connection: could not look up the download server." ;;
	7) install_failed "Could not connect to the download server. The internet connection may be down, or a firewall is blocking it." ;;
	28) install_failed "The download took too long. The connection may be slow; try again later." ;;
	35|51|58|59|60|77|83|90|91) install_failed "Secure connection to the download server failed. A proxy, VPN or Wi-Fi sign-in page may be getting in the way." ;;
	*) install_failed "The download failed (curl error ${curl_status})." ;;
esac

[[ "$http_code" == "404" ]] && install_failed "The new version of ${alfred_workflow_name} could not be found on the download server."
[[ "$http_code" != "200" ]] && install_failed "The download server returned an error (HTTP ${http_code}). Try again later."

# A workflow file is a zip archive; anything else (such as a Wi-Fi sign-in page) is not a workflow.
/usr/bin/unzip -tqq "$TEMPFILE" >/dev/null 2>&1 || install_failed "The download was not a valid workflow file. You may need to sign in to this Wi-Fi network."

# Install
mv -f "$TEMPFILE" "$DESTINATION" || install_failed "Could not save the download to your Downloads folder."
open "$DESTINATION"
echo -n "installed"
