# table_audit · 表格删改核对

A MoonBit library for checking table exports after row and cell deletions. It reports the first difference using only counts and one-based coordinates. The library and its JSON adapter have no third-party dependencies.

一张供货表里，门框原订 **80 套**，确认后改为 **60 套**。导出时应删除“原数量”列。有的导出结果只剩两列，数量却还是 80 套。只数列，发现不了这个问题。

| 品名 | 原数量（应删） | 确认数量 |
| --- | --- | --- |
| 门框 | 80 套 | 60 套 |

把原表、删除标记和导出结果传给 `audit`，就能定位哪一格保留了错误的值。下文所有示例数据均为虚构。

## 运行示例

使用 [MoonBit 稳定版工具链](https://www.moonbitlang.com/download/)，在仓库根目录运行以下命令。已在 Linux 上用 moon 0.1.20261207 验证。

```sh
moon check --deny-warn
moon build
moon test
moon run examples/door
```

程序依次核对三个版本，输出如下。

| 结果 | 说明 |
| --- | --- |
| `ColumnCount(1, 2, 3)` | 第 1 行应有 2 列，实际有 3 列。 |
| `ChangedText(2, 2)` | 列数正确，但导出表第 2 行第 2 列保留了旧数量。 |
| `Clean` | 行数、每行的列数、保留文字及顺序均相符。 |

## 在自己的程序中使用

发布到 Mooncakes 后，在使用方项目中运行 `moon add huzhe3018-glitch/table_audit`。也可以在本地用 `moon work init` 把两份源码放入同一个工作区，并在使用方的 `moon.mod` 中导入 `"huzhe3018-glitch/table_audit@0.1.0"`。

在使用方的 `moon.pkg` 导入库。

```mbt
import {
  "huzhe3018-glitch/table_audit" @audit,
}
pkgtype(kind: "executable")
```

在 `main.mbt` 中核对导出结果，或单独生成预期表格。

```mbt
fn main {
  let original = [["门框", "80 套", "60 套"]]
  let rows = [false]
  let cells = [[false, true, false]]
  let exported = [["门框", "80 套"]]
  debug(@audit.audit(original, rows, cells, exported))
  debug(@audit.project(original, rows, cells))
}
```

上述单行示例会打印 `ChangedText(1, 2)` 和 `Ok([["门框", "60 套"]])`。`project` 返回新数组，修改其行不会改动原表。它包含保留的原文，请按原始数据的保密要求处理。只需定位差异时可直接用 `audit`，无需先创建预期表。

## 在命令行核对 JSON

使用 Node.js 24 和 MoonBit。先构建一次，再将单份 UTF-8 JSON 从标准输入传入。下面是 Bash 示例。

```sh
moon build --target js
node examples/check.mjs < examples/ok.json
node examples/check.mjs < examples/mismatch.json
```

第一个示例会输出 `{"kind":"Clean"}`，退出码为 0。第二个示例故意提供错误数量，输出 `{"kind":"ChangedText","row":2,"column":2}`，退出码为 1。退出码 2 表示输入格式或删除标记有误。比较和解析逻辑均由 MoonBit 实现，Node 只读写标准输入输出并设置退出码。

复制 `examples/ok.json` 到仓库外即可换成自己的数据。工具在本地运行，不上传表格。请勿将实际业务数据提交到版本库。

| 输入字段 | 含义 |
| --- | --- |
| `original` | 原始行，每个单元格都是字符串。 |
| `skip_rows` | 每个原始行一个布尔值，`true` 表示整行删除。 |
| `skip_cells` | 与原表逐行等宽的布尔矩阵，`true` 表示删除对应单元格。删整列时，逐行标记该列。 |
| `output` | 已导出的行，单元格也必须是字符串。 |

## 结果和边界

1. 先验证全部标记，连整行删除的行也必须提供等宽的单元格标记。`InvalidMask(0)` 表示行数不符，`InvalidMask(r)` 指向原表第 r 行。
2. 然后核对保留行数。不同则返回 `RowCount(预期, 实际)`。
3. 按导出顺序逐行检查。每行先比较列数，再从左至右逐格比较文字。遇到第一个差异即返回 `ColumnCount(行, 预期, 实际)` 或 `ChangedText(行, 列)`。这些位置都从 1 开始，指向导出表。
4. 空字符串算一个单元格。只删除某行的全部单元格会留下空行 `[]`。若需删除该行，还要标记 `skip_rows`。允许各行宽度不同。

输入应为上游已经解析的二维文本。工具不直接打开 DOCX 或 XLSX，不解释合并单元格、嵌套表、公式或格式。文字按原样比较，空格和前导零有意义。数值相同的两格互换后，如果文字完全相同，无法据此识别其来源。`Clean` 只覆盖给定的删除规则和可见文字，不能证明原文件里的修订记录或元数据已清除。

## 验证

```sh
moon fmt --check
moon test
moon build --target js
moon test --target js
node --test examples/check.test.mjs
moon package --list
```

组合测试遍历 2 至 4 行、2 至 4 列的表，分别选择不删或删除任意一行、任意一列，共 144 种组合。测试从导出坐标独立反算预期值，再故意保留多余列或改动最后一格，验证能否定位错误。另有空行、重复文本、错位标记、无效 JSON 和命令行退出码测试。

## License

MIT，见 [LICENSE](LICENSE)。本项目使用 AI 辅助开发和测试。
