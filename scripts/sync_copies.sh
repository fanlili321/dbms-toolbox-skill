#!/bin/bash
# 把 dbms_api.py 正本同步到各技能的副本，并逐个比对。改完正本后运行：bash ~/.claude/skills/dbms-toolbox/scripts/sync_copies.sh
# 本机没装的技能自动跳过。
SRC="$HOME/.claude/skills/dbms-toolbox/scripts/dbms_api.py"
for d in live-ppt-builder outline-builder ppt-review; do
  DIR="$HOME/.claude/skills/$d/scripts"
  if [ ! -d "$DIR" ]; then echo "跳过 $d（本机未安装）"; continue; fi
  cp "$SRC" "$DIR/dbms_api.py" && cmp -s "$SRC" "$DIR/dbms_api.py" && echo "已同步 $d" || { echo "同步失败 $d"; exit 1; }
done
