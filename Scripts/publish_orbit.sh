#!/usr/bin/env bash
set -euo pipefail
# The job has a fresh checkout and a temporary, independent git index.
export GIT_INDEX_FILE="$RUNNER_TEMP/orbit-feed.index"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git read-tree --empty
parents=()
if git ls-remote --exit-code --heads origin refs/heads/orbit-feed >/dev/null; then
    git fetch --no-tags --depth=1 origin refs/heads/orbit-feed
    previous=$(git rev-parse FETCH_HEAD)
    last=$(git show "$previous:source.json" | python3 -c 'import json,sys; print(int(json.load(sys.stdin)["apps"][0]["versions"][0]["buildVersion"]))')
    if (( last >= GITHUB_RUN_NUMBER )); then
        echo "Feed already at build $last or later"
        exit 0
    fi
    parents=(-p "$previous")
fi
ipa="$RUNNER_TEMP/ipa/BlackboxMulti-unsigned.ipa"
git update-index --add --cacheinfo "100644,$(git hash-object -w "$ipa"),Orbit.ipa"
payload=$(git commit-tree "$(git write-tree)" "${parents[@]}" -m "Orbit build $GITHUB_RUN_NUMBER from $GITHUB_SHA")
python3 Scripts/orbit_feed.py "$ipa" "$payload" "$GITHUB_RUN_NUMBER" > "$RUNNER_TEMP/source.json"
git update-index --add --cacheinfo "100644,$(git hash-object -w "$RUNNER_TEMP/source.json"),source.json"
feed=$(git commit-tree "$(git write-tree)" -p "$payload" -m "Index Orbit build $GITHUB_RUN_NUMBER")
# A single fast-forward publishes both commits. Cached manifests always point to their exact IPA.
git push origin "$feed:refs/heads/orbit-feed"
