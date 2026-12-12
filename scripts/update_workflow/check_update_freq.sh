#!/bin/zsh --no-rcs

# Input values
LASTCHECK="$lastupdatecheck"
CHECKFREQ=$UpdateCheckFrequency

# Never checked: check now, as an update may have been released since the workflow was installed.
# (The check itself records today as the last check date.)
if [[ -z "$LASTCHECK" ]]; then
  echo -n "CHECKNOW"
  exit 0
fi

# Get current date
TODAY=$(date +%Y-%m-%d)

# Convert dates to seconds since epoch
lastcheck_epoch=$(date -j -f "%Y-%m-%d" "$LASTCHECK" +"%s")
today_epoch=$(date -j -f "%Y-%m-%d" "$TODAY" +"%s")

# Calculate the number of days since last check
elapsed_days=$(( (today_epoch - lastcheck_epoch) / 86400 ))

# Compare to CHECKFREQ
if (( elapsed_days >= CHECKFREQ )); then
  echo -n "CHECKNOW"
else
  echo -n "CHECKLATER"
fi
