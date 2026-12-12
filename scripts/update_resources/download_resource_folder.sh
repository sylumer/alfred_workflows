#!/bin/zsh --no-rcs

# Subfolder path (under thoughtasylum/ in the repo) is the first parameter and must be provided.
# Files go into a folder of the same name inside this workflow (scripts run from the workflow's folder).
# Everything downloads to a temporary folder first; the current folder is only replaced once every
# file has arrived, so being offline or rate limited by GitHub never leaves it empty.

DEST="./${1:t}"
TEMPDIR=$(mktemp -d -t workflow_resources) || exit 0
trap 'rm -rf "$TEMPDIR"' EXIT

# Identify files to download from the workflow's resources location on GitHub
listing=$(curl -sf --max-time 20 "https://api.github.com/repos/sylumer/alfred_workflows/contents/thoughtasylum/${1// /%20}") || {
	echo "Could not list $1; keeping the current files." >&2
	exit 0
}
urls=( ${(f)"$(sed -n 's/.*"download_url": *"\([^"]*\)".*/\1/p' <<< "$listing")"} )
(( ${#urls} )) || { echo "No files listed for $1; keeping the current files." >&2; exit 0; }

# Download each identified file into the temporary folder
for url in $urls; do
	filename="${${url:t}//\%20/ }"
	echo "Downloading $filename..." >&2
	curl -sfL --max-time 60 "$url" -o "$TEMPDIR/$filename" || {
		echo "Could not download $filename; keeping the current files." >&2
		exit 0
	}
done

# Swap the complete download into place
chmod 755 "$TEMPDIR"
rm -rf "$DEST" && mv "$TEMPDIR" "$DEST"
