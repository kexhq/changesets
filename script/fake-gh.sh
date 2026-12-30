#!/usr/bin/env bash
# Stands in for `gh` in the checks. It writes down what it was asked, in $GH_LOG.
printf '%s\n' "$*" >> "$GH_LOG"
case "$1 $2" in
  "repo view") echo "you/greet main" ;;
  "pr list")   if [ -e "$GH_LOG.pr" ]; then echo 1; fi ;;
  "pr create") touch "$GH_LOG.pr"; echo "https://github.test/pull/1" ;;
  "run list")  printf 'CI\tcompleted\t%s\n' "$(cat "$GH_LOG.ci" 2>/dev/null || echo success)" ;;
  "api --paginate")
    case "$3" in
      */files)    cat "$GH_LOG.files" ;;
      */comments) if [ -e "$GH_LOG.comment" ]; then echo 77; fi ;;
    esac ;;
  "api repos/{owner}/{repo}/issues/5/comments") touch "$GH_LOG.comment" ;;
  "api repos/you/greet/releases/generate-notes")
    printf "## What's Changed\n* Greet in Hungarian by @you in https://github.test/pull/7\n"
    printf '* Release Greet 0.2.1 by @github-actions[bot] in https://github.test/pull/9\n\n'
    printf '## New Contributors\n* @github-actions[bot] made their first contribution in https://github.test/pull/9\n\n'
    printf '**Full Changelog**: https://github.test/compare\n' ;;
  "api -X")
    case "$3" in
      DELETE) rm "$GH_LOG.comment" ;;
      *)      echo "https://github.test/pull/1" ;;
    esac ;;
  "pr edit")   echo "gh pr edit does not work everywhere" >&2; exit 1 ;;
  "release create") echo "https://github.test/releases/$3" ;;
esac
