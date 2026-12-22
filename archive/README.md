# 完整脱敏排查资料

`full-diagnostics.zip.base64.txt` 是完整历史资料的 ZIP 压缩包经 Base64 编码后的文本，包含：

- 59 个原始排查脚本、日志和 XML 报告（已脱敏）；
- TraceProcessor 分析源码、API 清单和完整 `wait-analysis.txt`；
- 关键证据摘录。

采用文本封装是为了让完整资料也能通过文本接口写入仓库；最终修复工具在仓库根目录和 `scripts/fix/`，不需要解码本资料包。

## 解码方法

在本目录运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\extract-full-diagnostics.ps1
```

脚本会在当前目录生成 `full-diagnostics.zip`，并解压到 `full-diagnostics/`。如果目标已存在，脚本会停止，避免覆盖。

## 安全提示

压缩包内的历史脚本只用于审计和复盘。**不要批量运行。** 其中包含排障期间的进程挂起、设备禁用、驱动重启、安全模式等实验；多项实验后来被证明无效。最终修复只需要根目录的 `立即修复.cmd`。
