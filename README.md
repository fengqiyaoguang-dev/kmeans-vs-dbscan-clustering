# K-means vs DBSCAN 聚类对比分析

> 基于 MATLAB 纯代码实现的聚类算法对比实验：在 Aggregation 与 Spiral 两个基准数据集上，系统地比较 K-means 与 DBSCAN 的聚类效果、参数敏感性与适用场景。

[![MATLAB](https://img.shields.io/badge/MATLAB-R2020%2B-blue.svg)](https://www.mathworks.com/products/matlab.html)
[![Python](https://img.shields.io/badge/Python-3.7%2B-yellow.svg)](https://www.python.org/)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

---

## 目录

- [项目简介](#项目简介)
- [目录结构](#目录结构)
- [环境与依赖](#环境与依赖)
- [快速开始](#快速开始)
- [算法实现要点](#算法实现要点)
- [实验结果](#实验结果)
- [结论与适用场景](#结论与适用场景)

---

## 项目简介

本项目是一次数据挖掘课程实践，**从零实现**了两种经典聚类算法：

1. **K-means** — 基于划分的方法，采用 K-means++ 初始化策略；
2. **DBSCAN** — 基于密度的方法，支持任意形状簇与噪声点检测。

测试使用的是来自 [gagolews/clustering-data-v1](https://github.com/gagolews/clustering-data-v1) 的两个 SIPU 基准数据集：

| 数据集 | 样本数 | 维度 | 簇数 | 特点 |
| :---: | :---: | :---: | :---: | :--- |
| **Aggregation** | 788 | 2 | 7 | 混合球形簇与非凸簇，密度不均 |
| **Spiral** | 312 | 2 | 3 | 三条交错螺旋线，极端非凸 |

所有核心逻辑（包括 ARI、NMI、Silhouette、Purity 等评估指标）均使用 **MATLAB 基础语法** 手写实现，**不依赖 Statistics and Machine Learning Toolbox**，保证代码的可移植性与可读性。

---

## 目录结构

```
.
├── src/                        # MATLAB 源代码
│   ├── main_clustering.m       # 主脚本（串联完整实验流程）
│   ├── load_clustering_data.m  # 数据加载（.gz 解压与读取）
│   ├── my_kmeans.m             # K-means + K-means++ 初始化
│   ├── my_dbscan.m             # DBSCAN（区域查询 + 簇扩展）
│   ├── evaluate_clustering.m   # ARI / NMI / Silhouette / Purity
│   ├── plot_results.m          # 6 合 1 综合对比可视化
│   └── plot_dbscan_sensitivity.m  # DBSCAN 参数敏感性热力图
├── images/                     # 生成的实验图表
├── scripts/
│   └── generate_report.py      # 自动生成 Word 版实验报告
├── data/                       # 原始数据（见下方获取方式）
├── reports/                    # 输出报告
├── README.md
├── LICENSE
└── .gitignore
```

> 由于 `data/` 目录中的 `.gz` 与 `.zip` 是二进制大文件，未提交到 Git。请参考「[数据准备](#数据准备)」小节自行下载。

---

## 环境与依赖

- **MATLAB R2020a 及以上**（仅需基础环境，无需工具箱）
- **Python 3.7+**（仅在生成 Word 报告时使用，需安装 `python-docx`）

```bash
pip install python-docx
```

---

## 快速开始

### 1. 数据准备

数据集来源：[gagolews/clustering-data-v1](https://github.com/gagolews/clustering-data-v1)（SIPU 系列）

将以下 4 个文件放入 `data/` 目录：

- `aggregation.data.gz` / `aggregation.labels0.gz`
- `spiral.data.gz` / `spiral.labels0.gz`

> `load_clustering_data.m` 会自动解压 `.gz` 并读取，无需手动解压。

### 2. 运行聚类实验（MATLAB）

在 MATLAB 中将 `src/` 加入路径，或直接进入项目根目录执行：

```matlab
cd('你的项目路径');
addpath('src');
main_clustering;
```

脚本将依次执行：

1. 加载并可视化 Aggregation 数据集 → `images/original_data.png`
2. K-means（肘部法则 + K-means++ 初始化）→ `images/elbow_method.png`
3. DBSCAN（K-Distance 图 + ε/MinPts 网格搜索）→ `images/k_distance.png`
4. 综合对比可视化 → `images/clustering_comparison.png`
5. DBSCAN 参数敏感性分析 → `images/dbscan_sensitivity.png`
6. Spiral 数据集补充验证 → `images/spiral_comparison.png`

### 3. 生成 Word 报告（可选）

```bash
cd scripts
python generate_report.py
```

生成的报告位于 `reports/K-means_vs_DBSCAN聚类对比分析报告.docx`。

---

## 算法实现要点

### K-means（`my_kmeans.m`）

- 初始化：**K-means++** — 首个中心随机选择，后续中心按到最近已有中心的距离平方加权概率采样，避免陷入局部最优。
- 迭代：E-step（分配到最近中心） / M-step（重算均值），直到中心位置收敛或达到 `MaxIter`。
- 多轮：支持 `Replicates` 多次运行，选取误差平方和（SSE）最小的结果。

### DBSCAN（`my_dbscan.m`）

- 核心概念：`ε`-邻域、`MinPts`、核心点 / 边界点 / 噪声点。
- 簇扩展：从任意未访问的核心点开始，递归地把密度可达的点并入当前簇。
- 复杂度：对小规模二维数据采用 O(n²) 距离矩阵，清晰易读；如需扩展到大规模数据，可替换为 KD-tree 或 ball tree。

### 评估指标（`evaluate_clustering.m`）

| 指标 | 含义 | 取值范围 |
| :--- | :--- | :--- |
| **ARI**（Adjusted Rand Index） | 聚类结果与真实标签的相似度，已做机会校正 | [-1, 1]，越接近 1 越好 |
| **NMI**（Normalized Mutual Information） | 互信息归一化 | [0, 1]，越接近 1 越好 |
| **Silhouette** | 簇内紧密度 / 簇间分离度 | [-1, 1]，越接近 1 越好 |
| **Purity** | 每个簇中占比最高的真实类样本比例 | [0, 1]，越接近 1 越好 |

---

## 实验结果

### Aggregation 数据集（7 簇，788 点）

| 指标 | K-means (K=7) | DBSCAN (ε≈1.29, MinPts=8) |
| :--- | :---: | :---: |
| **ARI** | ~0.76 | **~1.00** |
| **NMI** | ~0.88 | **~1.00** |
| **Silhouette** | ~0.48 | **~0.51** |
| **Purity** | ~0.94 | **~1.00** |
| 运行时间 | ~0.02 s | **~0.01 s** |

**原始数据分布：**

![original_data](images/original_data.png)

**综合对比（K-means vs DBSCAN）：**

![clustering_comparison](images/clustering_comparison.png)

**DBSCAN 参数（ε, MinPts）敏感性分析：**

![dbscan_sensitivity](images/dbscan_sensitivity.png)

### Spiral 数据集（3 条螺旋，312 点）

| 指标 | K-means (K=3) | DBSCAN (ε=1.5, MinPts=4) |
| :--- | :---: | :---: |
| **ARI** | ~-0.005 | **~0.97** |
| **NMI** | ~0.001 | **~0.97** |
| **Purity** | ~0.35 | **~1.00** |

**Spiral 对比（K-means 完全失效，DBSCAN 成功识别螺旋结构）：**

![spiral_comparison](images/spiral_comparison.png)

---

## 结论与适用场景

| 维度 | K-means | DBSCAN |
| :--- | :--- | :--- |
| **簇形状** | 只适合球形 / 凸形簇 | 任意形状，包括非凸、缠绕结构 |
| **是否需预设簇数** | ✅ 需要（肘部法则辅助估计） | ❌ 不需要 |
| **噪声点处理** | 强制分配，对离群点敏感 | 自动识别为噪声点 |
| **参数调优** | 简单（仅 K） | 较复杂（ε + MinPts，需 K-Distance 图辅助） |
| **对密度差异的容忍** | 较差 | 较差（对密度不均数据仍有挑战） |
| **时间复杂度** | O(n · k · t)，线性规模友好 | O(n²) 朴素版；可优化到 O(n log n) |

**建议**：
- 数据近似球形、簇数已知 → **K-means**（简单高效）
- 数据形状不规则、含噪声、簇数未知 → **DBSCAN**（灵活强大）
- 实际工程中，建议两者都跑一遍并结合 ARI / Silhouette 等指标做对比分析。

---

## License

MIT License — 可自由用于学习、教学与科研，转载请注明出处。
