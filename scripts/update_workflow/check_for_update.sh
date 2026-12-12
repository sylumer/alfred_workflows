#!/bin/zsh --no-rcs

# Convert version number to a number to compare versions.
version_to_number()
{
	local verno="$1"
	
	# Split the version string by periods using cut
	local major=$(echo "$verno" | cut -d'.' -f1)
	local minor=$(echo "$verno" | cut -d'.' -f2)
	local patch=$(echo "$verno" | cut -d'.' -f3)
	
	# Calculate the numeric representation
	local numeric_version=$((major * 1000000 + minor * 1000 + patch * 1))
	
	echo "$numeric_version"
}

# Convert local version number to numeric comparison
local_num=$(version_to_number "$alfred_workflow_version")

# Report a failed check: the result routes to the failure notice, the reason fills its text.
check_failed()
{
	printf '{"alfredworkflow":{"arg":"unknown","variables":{"update_check_error":"%s"}}}' "$1"
	exit 0
}

host="raw.githubusercontent.com"
# Folder names can contain spaces (e.g. "port checker"), which must be encoded in the URL.
url="https://${host}/sylumer/alfred_workflows/refs/heads/main/thoughtasylum/${${alfred_workflow_name:l}// /%20}/version.txt"

# No default route means no network at all (Wi-Fi off, cable out).
/sbin/route -n get default >/dev/null 2>&1 || check_failed "No network connection. Check Wi-Fi or Ethernet and try again."

# Fetch the version, keeping the HTTP status on the last line.
response=$(curl -s --max-time 10 -w '\n%{http_code}' "$url")
curl_status=$?
http_code=${response##*$'\n'}
remote_raw=$(echo "${response%$'\n'*}" | head -n 1)

case $curl_status in
	0) ;;
	6) check_failed "No internet connection: the network is up but could not look up ${host}." ;;
	7) check_failed "Could not connect to ${host}. The internet connection may be down, or a firewall is blocking it." ;;
	28) check_failed "The update server took too long to respond. The connection may be slow; try again later." ;;
	35|51|58|59|60|77|83|90|91) check_failed "Secure connection to ${host} failed. A proxy, VPN or Wi-Fi sign-in page may be getting in the way." ;;
	*) check_failed "Could not reach the update server (curl error ${curl_status})." ;;
esac

# GitHub serves the file directly, so a redirect usually means a Wi-Fi sign-in page intercepted the request.
[[ "$http_code" == 3* ]] && check_failed "The update server sent an unexpected reply. You may need to sign in to this Wi-Fi network."
[[ "$http_code" == "404" ]] && check_failed "No version information was found for ${alfred_workflow_name} on the update server."
[[ "$http_code" != "200" ]] && check_failed "The update server returned an error (HTTP ${http_code}). Try again later."

# A page that isn't a version number usually means a Wi-Fi sign-in page answered instead.
[[ "$remote_raw" =~ '^[0-9]+\.[0-9]+' ]] || check_failed "The update server sent an unexpected reply. You may need to sign in to this Wi-Fi network."

remote_num=$(version_to_number "$remote_raw")

# Output result for workflow
if (( remote_num < local_num )); then
	echo -n "old"
elif (( remote_num == local_num )); then
	echo -n "same"
else
	echo -n "new"
fi