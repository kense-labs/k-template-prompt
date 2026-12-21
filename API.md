# 提示词模板管理接口草案

建议导入名为 `template_prompt`。以下为讨论用伪签名，未承诺 K ABI。

```text
bind_slot(args: PromptArgs&, name: const u8[:], val: const u8[:]) -> bool
has_slot(args: PromptArgs&, name: const u8[:]) -> bool
clear_slots(args: PromptArgs&)
count_slots(tpl: const u8[:]) -> i64
estimate_tokens(byte_len: i64) -> i64
render_prompt(tpl: const u8[:], args: PromptArgs&, max_tokens: i64, out: PromptOut&) -> i64
prompt_diagnostic(rc: i64) -> const u8[:]
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 模板源与变量表，首个夹具使用「为提示词模板管理构造最小有效模板源与变量表，调用 render_prompt。对照组覆盖空变量、嵌套列表和带引号数据」 |
| 成功 | 返回渲染结果及诊断，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。递归超过预算时停止 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |
