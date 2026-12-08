---
name: dbms-toolbox
description: 螺丝钉数据工具箱（dbms.yhlsd.com）开放接口取数——直接问数据时的入口（指数调仓成分股估值、估值数据、临时查数等），Wind 数据也从这里走（用党振铭工具箱的 Wind 积分池，不扣个人积分）。凡是要取星级、估值（钉大/每日估值、PE/PB/分位数）、指数行情、基金净值、投顾组合净值、两融、指数盈利增速、黄金开采成本、个股 PE/PB 与行情快照、个股 K 线，或任何 Wind 数据（个股财务、公告、债券、宏观 EDB、基金、指数基本面），都用本技能；指数调仓成分股估值、估值数据查询都走这里。直播 PPT（live-ppt-builder）、大纲配图（outline-builder）、PPT 复核（ppt-review）各自带了同一份取数脚本，在那些流程里用它们自己的。不要直接运行 wind-mcp-skill 的 CLI（那会扣个人 Wind 积分、额度很快用完）；wind-mcp-skill 只当作 Wind 工具参数契约的参考文档读。不负责飞书表格写入（走 lark-sheets）和 iFinD（走 ifind-finance-data）。
---

# 螺丝钉数据工具箱取数（含 Wind）

所有接口只读。脚本：`scripts/dbms_api.py`（本文件夹，**正本**）。

> **副本**：live-ppt-builder、outline-builder、ppt-review 的 `scripts/dbms_api.py` 是同内容副本（让这些技能单独安装也能取数）。**改正本后必须运行 `bash scripts/sync_copies.sh`**，脚本会复制到三处并逐个比对。基址 `https://dbms.yhlsd.com/api/v1`，请求头 `Authorization: Bearer <凭证>`。

## 凭证
- 存在 `~/.config/dbms/token`（权限 600），脚本自动读取；也可用环境变量 `DBMS_API_TOKEN` 覆盖。
- 每人一个凭证，找工具箱管理员（党振铭）在「API Client → 管理凭证」生成，需含 stock:query 在内全部只读权限（个股 PE/PB 要用）；默认 90 天有效，到期前提醒用户找管理员更新。
- 首次配置：用户自己先复制凭证，再运行 `mkdir -p ~/.config/dbms && pbpaste > ~/.config/dbms/token && chmod 600 ~/.config/dbms/token`，然后 `python3 scripts/dbms_api.py check` 测试。AI 不经手凭证。
- **不回显、不写进 skill/聊天/文档/代码仓库。** 脚本报 401/403 = 过期或无权限，请用户找党振铭重发后替换文件。

## 选哪个接口（先专用、后 Wind）
> **估值数据默认走工具箱估值接口**（`/valuations/dingda` 钉大估值、`/valuations/daily` 每日估值：PE/PB/分位数/历史峰值等），与小程序、历史 PPT 口径一致；**只有特殊情况才用 Wind**（工具箱估值接口没有覆盖的，如指数调入调出成分股的个股 PE/PB → `price` 或 `wind`），用 Wind 时在来源里注明（2026-12-01 用户定）。

1. **工具箱已有的表数据**（不扣 Wind 积分、秒出）：星级、钉大/每日估值、投顾净值、基金净值、指数盈利增速、两融、交易日历、黄金开采成本 → 对应的 `GET /...` 专用接口。
2. **指数行情** → `POST /index-queries`（`dbms_api.py index-query`）。
3. **个股 PE/PB、最新价、涨跌幅** → `POST /stocks/price-indicators`（`dbms_api.py price`），单次 ≤100 只、指标 ≤20 个，脚本自动分批。
4. **个股历史 K 线** → `GET /stocks/{code}/kline?beginDate=&endDate=&frequency=daily|weekly|monthly`（可选 `aftime=0` 前复权 / `1` 后复权）。
5. **其他任何 Wind 数据**（个股财务/股东/事件、公告新闻、债券、宏观 EDB、基金、指数 K 线与基本面、跨标的计算）→ `POST /wind/call`（`dbms_api.py wind <serverType> <toolName> '<参数JSON>'`）。
   - serverType：`stock_data` / `fund_data` / `index_data` / `bond_data` / `financial_docs` / `economic_data` / `analytics_data`。
   - toolName 和参数**按 `~/.claude/skills/wind-mcp-skill/references/<领域>.md` 契约填**（只读契约，不运行那个 CLI）。返回的 `result` 与直连 Wind 相同（`{'data': {columns, rows}, 'error': null}`）。
   - **宏观 EDB（`economic_data`）**：2026-12-08 党振铭修复后，用两个标准工具：
     - 找指标代码：`search_economic_indicator`，参数 `{"question": "美国10年期国债实际收益率"}`，返回 code、name、频率、起止日期。
     - 取数值：`query_economic_indicator_data`，参数 `{"question": "G0005428", "beginDate": "YYYY-MM-DD", "endDate": "YYYY-MM-DD"}`，或改传整数 `"observation": 10`（二选一）。返回 `metrics[].date / value`。
     - 常用代码：美国 10 年期 TIPS 实际收益率 = `G0005428`（日频，美国财政部）。
     - 旧工具 `natural_language_get_edb_data` 仍兼容，但优先用上面两个。
     - 现在参数错误会直接报错，不再静默返回 null；若仍拿到 null，先用「中国GDP」试一次，也是空就是通道问题，告诉用户并改用截图或「PPT数据提需」。
   - 行情/K 线/价格指标一律用专项工具，标的多就拆成多次；`analytics_data` 只做跨标的聚合，不当批量入口（更耗积分）。

## 常用命令
```bash
S=~/.claude/skills/dbms-toolbox/scripts/dbms_api.py
python3 $S check
python3 $S price 600519.SH 000958.SZ 00148.HK                          # 默认返回简称/最新价/涨跌幅/PE(TTM)/PB(LF)
python3 $S price --codes-file codes.txt --out pe_pb.json                # 成百上千只，自动 100 只一批
python3 $S wind index_data get_index_kline '{"windcode":"000300.SH","begin_date":"2026-11-01","end_date":"2026-11-30","aftype":"2"}'
python3 $S wind stock_data get_stock_fundamentals '{"question":"贵州茅台2025年ROE和净利润增速"}'
python3 $S star screw 2020-01-01 2026-11-30 --out screw.json
python3 $S get /valuations/dingda indexCode=SH000905 beginDate=2026-11-01 endDate=2026-11-30
python3 $S index-query '{"codes":["000300.SH"],"beginDate":"2026-01-01","endDate":"2026-11-30","frequency":"daily","fields":["close"]}'
```
在 Python 里：
```python
import sys, os; sys.path.insert(0, os.path.expanduser('~/.claude/skills/dbms-toolbox/scripts')); import dbms_api
r = dbms_api.price_indicators(codes)            # {'data': {code: {'市盈率(TTM)':..,'市净率(LF)':..}}, 'failed': [...], 'meta': {...}}
k = dbms_api.wind_call('index_data', 'get_index_kline', {...})
```

## 规则
- 参数一律分开传（脚本用 urlencode），不要手拼 query 字符串，不要在 zsh 里把多个参数塞进一个变量。
- 只用 GET 和三个只读 POST（`/index-queries`、`/stocks/price-indicators`、`/wind/call`），脚本已设白名单；绝不调用 import / sync / adjustment / generate / approve 等写接口。
- 港股代码可写 5 位（`00148.HK`），返回的 windCode 是 4 位（`0148.HK`）。
- 估值类数据（指数 PE/PB/分位数/历史峰值）默认**只从工具箱估值接口取**，不用 Wind 的指数估值替代；`price-indicators`/`wind` 取估值只用于特殊情况（如调仓成分股个股 PE/PB）。
- 交付时来源写「Wind（经螺丝钉数据工具箱）」或「螺丝钉数据工具箱」+ 接口 + 查询条件。
- 各接口的实测行为、口径坑（星级日期字段、估值两表合并、交易日历清洗、两融等）见 `~/.claude/skills/live-ppt-builder/rules/数据工具箱dbms.md`。

## 场景：指数调仓成分股估值（2026-11-30 党振铭经验）
1. 用 lark-cli 导出调入/调出所有子表 C 列证券代码，**跨表去重**（12 月：1,136 行 → 862 只）。
2. `dbms_api.py price --codes-file codes.txt --indexes 市盈率(TTM),市净率(LF) --out pe_pb.json`，结果落本地 JSON，可复用、可断点续取。
3. 用 `lark-cli sheets +cells-set` 把 PE、PB 以**数字类型**写进 E 列、G 列，保留 F/H 列和右侧汇总公式（自动重算）。
4. 回读抽查：无 `#VALUE!`/`#DIV/0!`，正 PE/PB 计数对得上；负值、极端值是公司基本面（亏损、净资产为负），原表公式只统计正值，照实保留并在说明里列出。
