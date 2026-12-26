# EDA 技术课程协作规范

## 任务边界与开工入口

中文协作。面向数字 IC 前端课程，交付可复查的设计、验证与逻辑综合过程，保留课程训练的验证角色、时序、判分与分析能力。优先使用 Fedora 上可复现的开源或个人友好工具链。改变功能语义、参考模型来源、实验对象或通过条件前，先呈现依据与影响交由用户决定。

**极简开工链（避免多头上下文冲突）**：
1. 读用户本轮指令 + 当前活跃 Issue 目录下的 `issue.md`（目标/边界）与 `todo.md`（**唯一活状态板**，当前在 [.issues/open/001-feat-course-labs/todo.md](.issues/open/001-feat-course-labs/todo.md)）。
2. 按需查阅对应题目的静态任务书 `docs/courses/XX.md` 与公共流程 [docs/frontend-workflow.md](docs/frontend-workflow.md)；若涉及长期取舍或 04～07 参考 RTL 决定，再查阅 [.agents/memories/MEMORY.md](.agents/memories/MEMORY.md)。
3. 用 `git status`、源码与 `build/labXX/` 实测报告核实接续现场。严格区分**审阅、改文档、实现、上板**授权；上次暂停的实现须等用户明确开启。

## 原始依据核查纪律

本机 `materials/INDEX.md` 与 `materials/sources.tsv` 索引课程原件（目录受 Git 忽略，用指定路径读取或在目录内 `rg --files --no-ignore`）。

1. **按问题与多格式核查**：核对接口、周期、平台、覆盖或综合时，交叉检索单题原件、复习资料与配套工程；PDF 查图文与时序图，DOCX/PPTX 对照表格与截图，压缩包追到内层 Makefile、file_list、宏与 testcase。
2. **按连接关系核实**：从测试顶层追到激励、DUT、Golden Model、Monitor 与判分代码，区分模型实现、例化和未驱动信号；同名设计按接口、操作码与头文件辨别版本。
3. **分歧收敛**：用户决定项目范围，原题说明课程要求，代码说明示例行为。存在分歧时给出能区分两种解释的最短输入序列，保留原要求并标注待确认。

## 设计、验证与签核纪律

- **独立参考与防造假**：严禁将 DUT 输出回接为期望值、照搬 DUT 逻辑冒充独立模型，或通过修改激励、删减失败用例来取得通过。重构判分器后须用最小故障验证其能判失败。
- **工具与库选型核实**：换工具或换库前核对器件、时间与电容单位、驱动/负载假设、仿真语义与实际生效的约束。选型须区分未下载、未接入、版本缺能力与未公开，目标设计实测通过后才记为已有能力。
- **时序与功耗验收**：STA 必须固定同一份最终网表，对每个必测工艺角加载匹配的核库与 IO 库，检查建立、保持、恢复、移除与电气规则；任一必测角缺失或失败都应使验收命令返回非零。功耗报告须注明活动率来源、统计窗口、频率、库角与寄生假设。
- **如实报告失败与边界**：发现硬指标失败、缺测或验收漏判时及时告知用户，并只把状态更新到当前活跃 Issue 的 `todo.md`（如 [.issues/open/001-feat-course-labs/todo.md](.issues/open/001-feat-course-labs/todo.md)）；严格区分编译/运行、功能/覆盖、综合/STA、理想时钟/物理后端、仿真/实测，遵循 [README 交付标准](README.md#standard)。

## 交付与公开边界

- **单一真相源**：[README.md](README.md) 仅做静态门面与索引，`docs/courses/` 维护静态规格与复现方式，[docs/frontend-workflow.md](docs/frontend-workflow.md) 维护公共流程，`.issues/open/<id>/` 成对维护专项工作单：`issue.md`（目标、边界与关单标准，不写过程备忘录）+ `todo.md`（唯一实时进度板与实测状态）。
- **敏感与第三方材料隔离**：原件留在 `materials/`，构建产物留在 `build/labXX/`，个人报告留在 `course-report/`。公开提交前必须检查暂存文件、相对链接有效性，确保原始课件、二进制 `.docx`/`.pdf` 原件、受限代码、厂商 IP 与个人信息不进入公开提交。
