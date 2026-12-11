# 110 kV 线路三段式方向圆距离保护

基于 MATLAB R2024a、Simulink 与 Simscape Electrical Specialized Power Systems 的本科继电保护课程设计。包含真实电气网络、自动建模脚本、三种故障仿真和实测数据。

模型已在 R2024a 中运行验证：20 km、45 km、60 km 故障分别由 I、II、III 段动作。采用 powergui 相量仿真；故障按预设时间切除，未构成断路器跳闸闭环。

![Simulink 电气网络](figures/simulink_model.png)

## 环境要求

- MATLAB R2024a
- Simulink
- Simscape Electrical，包含 Specialized Power Systems 和 powergui

本工程直接在 R2024a 中创建并保存，没有使用 R2024b 专属模型格式。其他版本尚未验证。

## 运行

下载或克隆仓库，在 MATLAB 中将当前文件夹切换到仓库根目录，然后执行：

```matlab
RUN_PROJECT
```

程序自动创建 .slx，调用 Simulink sim 运行三种故障，导出 CSV、MAT 和图像，随后执行保护逻辑检查及步长细化验证。重新运行会更新 simulation/、results/、figures/ 中的生成文件。

仅创建并打开默认 20 km 故障模型：

```matlab
addpath('scripts');
create_model(20);
open_system('simulation/distance_protection_110kV.slx');
```

已有 .slx 内嵌保护算法，可直接打开。批量测试及数据导出请使用 RUN_PROJECT。

## 参数与判据

| 参数 | 数值 |
|---|---|
| 电源 | 110 kV、50 Hz，短路容量 100 MVA，X/R = 10 |
| 线路 | 总长 100 km；前 40 km 对应 L2，后 60 km 为后备区等值 |
| 每公里参数 | R = 0.145588 Ω，L = 0.00127324 H，50 Hz 下 X ≈ 0.4 Ω |
| 负荷 | 10 MW、3 Mvar，额定电压下的并联 RLC 恒阻抗负荷 |
| 故障 | 三相接地，故障电阻与接地电阻均为 0.001 Ω |
| 时间 | 0.2 s 投入，3.25 s 切除，3.3 s 停止 |
| 仿真 | powergui 50 Hz 相量模式；ode23tb 最大步长 5 ms；保护采样 1 ms |

| 保护段 | 一次整定阻抗 | 延时 |
|---|---:|---:|
| I | 15.324 Ω | 0 s |
| II | 22.220 Ω | 0.5 s |
| III | 426.000 Ω | 2.5 s |

最大灵敏角为 70°，保留原整定值：

```text
ZAB = (UA − UB) / (IA − IB)
Zset = Zreach × exp(j × 70°)
动作圆：abs(ZAB − Zset/2) ≤ abs(Zset)/2
正方向：real(ZAB × exp(−j × 70°)) > 0
```

同时输出各段独立启动/延时出口，以及用于报告分区展示的互斥启动/延时出口。图表默认显示互斥出口；20 km 故障的独立 II、III 段也会在持续故障时延时动作。

## 实测结果

以下结果来自本机 R2024a 实际仿真，验证日期为 2026-12-11。

| 故障距离 | 稳态 R / Ω | 稳态 X / Ω | 展示动作段 | 本次动作时刻 | 原报告记录 |
|---:|---:|---:|:---:|---:|---:|
| 20 km | 2.912760 | 8.000003 | I | 0.201 s | 0.200 s |
| 45 km | 6.552460 | 18.000006 | II | 0.701 s | 0.700 s |
| 60 km | 8.736280 | 24.000009 | III | 2.701 s | 2.705 s |

首次有效故障测量出现在 0.201 s，II、III 段分别再等待 0.5、2.5 s。60 km 工况将保护采样细化为 0.5 ms、求解器最大步长设为 1 ms 后，III 段在 2.7005 s 动作。这个差异与事件和采样调度有关，不能简单归因于求解器最大步长。

各工况均通过故障前无误动、故障后复归、分区逻辑、测量阻抗及独立出口延时检查。详见[验证记录](docs/reconstruction-notes.md)、[检查结果](results/validation.txt)及[结果汇总](results/summary.csv)。

![方向圆与阻抗轨迹](figures/RX_characteristics.png)
![三种故障动作时序](figures/trip_timing.png)

## 工程文件

```text
RUN_PROJECT.m                  一键运行与验证
scripts/create_model.m         创建电气网络和保护模块
scripts/relay_algorithm.m      方向圆判据与持续启动计时
scripts/run_all_cases.m        运行三种故障并导出数据
scripts/verify_model.m         逻辑检查与采样细化验证
scripts/plot_characteristics.m 绘制阻抗特性
simulation/                    R2024a .slx 模型
results/                       实测 CSV、数值 MAT、验证结果
figures/                       模型、R-X 和动作时序图
 docs/                         重建假设与验证说明
```

基准 CSV 每个工况包含 3301 个样点；列名注明测量阻抗、方向、独立与互斥出口。公开版 MAT 从相应实测 CSV 转存，包含 t、data、d、tripTimes、R、X；data 顺序与 CSV 去除时间列后一致。tripTimes 中 NaN 表示该互斥出口未动作。细化工况 CSV 无表头，列顺序相同。

## 模型边界

本工程恢复报告第五章的单电源等值演示，未恢复前几章用于整定计算的完整多电源环网。相量仿真不包含电磁暂态和衰减直流分量，直接测量一次量，无实体 CT/VT。故障由故障模块定时切除，保护出口未连接断路器。

计时采用持续启动的通电延时、退出立即复归，与报告 Transport Delay 的延迟复归行为不同。未实现记忆极化、振荡闭锁、PT 断线检测或接地距离零序补偿；验证范围为三相对称接地故障。

## 许可

源代码及本项目新生成的文档、数据和图像采用 [MIT License](LICENSE)。原课程设计报告未包含在公开仓库中。MATLAB、Simulink 和 Simscape Electrical 需另行安装并取得许可。
