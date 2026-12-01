# dbms-toolbox：螺丝钉数据工具箱取数（含 Wind）

通过螺丝钉数据工具箱（https://dbms.yhlsd.com）的只读开放接口取数：星级、钉大/每日估值、指数行情、基金净值、投顾组合净值、两融、个股 PE/PB 与 K 线，以及任何 Wind 数据（经工具箱 `/wind/call`，走工具箱的 Wind 积分池，不扣个人 Wind 积分）。

**用途分工**
- 直接问数据（指数调仓成分股估值、估值数据、临时查数）→ 用本技能。
- 直播 PPT（live-ppt-builder）、直播大纲配图（outline-builder-skill）、PPT 复核（ppt-review-skill）各自带了同一份 `scripts/dbms_api.py`，单独安装就能取数，不依赖本技能。
- 估值数据默认走工具箱估值接口（钉大估值/每日估值），只有工具箱没覆盖的特殊情况（如调仓成分股的个股 PE/PB）才用 Wind。

## 安装
1. 把本文件夹放进 `~/.claude/skills/dbms-toolbox/`（文件夹名用 `dbms-toolbox`）。
2. 找工具箱管理员要自己的 API 凭证，复制后运行：
   ```bash
   mkdir -p ~/.config/dbms && pbpaste > ~/.config/dbms/token && chmod 600 ~/.config/dbms/token
   ```
3. 测试：`python3 ~/.claude/skills/dbms-toolbox/scripts/dbms_api.py check`

只需要 Python 3（标准库），不需要 Node，也不需要个人 Wind API Key。凭证不要放进本仓库或任何聊天、文档。

## 常用命令
```bash
S=~/.claude/skills/dbms-toolbox/scripts/dbms_api.py
python3 $S price 600519.SH 00700.HK                      # 个股简称/最新价/涨跌幅/PE(TTM)/PB(LF)
python3 $S price --codes-file codes.txt --out pe_pb.json  # 批量，自动 100 只一批
python3 $S get /valuations/dingda indexCode=SH000905 beginDate=2026-11-01 endDate=2026-11-30
python3 $S wind index_data get_index_kline '{"windcode":"000300.SH","begin_date":"2026-11-01","end_date":"2026-11-30","aftype":"2"}'
```
更多见 `SKILL.md`。脚本只允许读：GET 和三个只读 POST（`/index-queries`、`/stocks/price-indicators`、`/wind/call`），其他接口一律拒绝。

## 维护
`scripts/dbms_api.py` 是正本。改完后运行 `bash scripts/sync_copies.sh`，同步到本机已安装的上述三个技能并逐个比对。
