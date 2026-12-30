#!/usr/bin/env bash
# Status line:  [B] Opus 5.5 · effort medium · ctx 71k/1M 7% · ~/folder
# Profile comes from CLAUDE_CONFIG_DIR (unset = default ~/.claude = "A").
input=$(cat)

dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
name=$(basename "$dir"); name=${name#.claude}; name=${name#-}
name=$(echo "${name:-a}" | tr '[:lower:]' '[:upper:]')
case "$name" in
  A) bg=42 ;;   # green
  B) bg=44 ;;   # blue
  C) bg=45 ;;   # magenta
  *) bg=43 ;;   # yellow
esac

IFS=$'\x1f' read -r model effort used size pct cwd < <(echo "$input" | jq -r '[
  (.model.display_name // "?"),
  (.effort.level // ""),
  ((.context_window.current_usage // {}) | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)),
  (.context_window.context_window_size // 0),
  (.context_window.used_percentage // 0),
  (.workspace.current_dir // .cwd // "")
] | map(tostring) | join("\u001f")')

# 71234 -> 71k, 1000000 -> 1M
human() { awk -v n="$1" 'BEGIN{ if(n>=1e6) printf "%gM", int(n/1e5)/10; else if(n>=1e3) printf "%dk", n/1e3; else printf "%d", n }'; }

# context color: green < 50%, yellow < 80%, red otherwise
if   [ "${pct%.*}" -ge 80 ]; then cc=31
elif [ "${pct%.*}" -ge 50 ]; then cc=33
else cc=32; fi

# Inside tmux: also put "B 7%" on this pane's tmux window tab (see ~/.tmux.conf)
if [ -n "$TMUX_PANE" ]; then
  case "$bg" in 42) tc=green ;; 44) tc=blue ;; 45) tc=magenta ;; *) tc=yellow ;; esac
  case "$cc" in 31) tp=red ;; 33) tp=yellow ;; *) tp=green ;; esac
  tmux set -p -t "$TMUX_PANE" @claude "#[fg=black,bg=$tc,bold] $name #[default]#[fg=$tp] ${pct}%#[default]" 2>/dev/null
fi

out=$(printf '\033[1;30;%sm %s \033[0m %s' "$bg" "$name" "$model")
[ -n "$effort" ] && out+=$(printf ' \033[2m·\033[0m effort \033[1m%s\033[0m' "$effort")
[ "$size" -gt 0 ] 2>/dev/null && out+=$(printf ' \033[2m·\033[0m ctx \033[%sm%s/%s %s%%\033[0m' "$cc" "$(human "$used")" "$(human "$size")" "$pct")
out+=$(printf ' \033[2m· %s\033[0m' "${cwd/#$HOME/\~}")
printf '%s' "$out"
