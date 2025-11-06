# 基于 Lasso 回归分析九型人格与 MBTI 关系

本项目使用 **Lasso 回归** 分析 **九型人格** 与 **MBTI** 性格类型之间的关系，基于问卷数据进行分析。通过统计方法识别这两种流行性格框架之间的相关性和模式。

## 项目概述

该项目利用 **Lasso 回归** 模型来研究 **九型人格** 和 **MBTI 类型** 之间的关系，数据集包含了性格评分。主要目标是探讨不同的 **九型人格** 类型与 **MBTI 类型** 之间的相关性，使用 **Lasso 回归** 进行特征选择和构建预测模型。

### 主要特点：
- **数据分析**：分析包含九型人格和 MBTI 类型的问卷数据。
- **数据预处理**：对数据进行聚合和格式化，创建用于建模的矩阵。
- **Lasso 回归建模**：使用 **Lasso 回归** 进行特征选择并构建回归模型。
- **可视化**：生成多种图表和相关性热图，展示性格类型之间的关系。

### 输出：
1. **模型性能**：使用不同的模型（如 Lasso、PLS-Lasso-v2 和 D-Lasso）评估模型结果，输出 MSE 等指标。
2. **可视化**：
   - 模型鲁棒性对比（包括 MSE 和非零系数）。
   - **MBTI** 和 **九型人格** 类型之间的相关性热图。
   - 每个性格类型的特征选择路径和系数分布。

## 文件说明

- `personality.m`: 主 MATLAB 脚本，用于执行分析。
- `personality_data.csv`: 包含九型人格和 MBTI 投票数据的 CSV 文件。
- `.png` 文件：生成的可视化图表，包括：
  - `Model_Robustness_Comparison.png`
  - `MBTI_Enneagram_Correlation_Heatmap.png`
  - `All_Lasso_Paths.png`
  - `All_Coefficient_Bars.png`
  - `Association_Network.png`
  - `All_MBTI_Distributions.png`
  - `Scatter_Matrix.png`
  - `3D_PCA_Enneagram_Projection.png`
  - `3D_PCA_Projection.png`

## 如何运行代码

### 依赖环境：
1. **MATLAB**（需要基本的工具箱，例如统计与机器学习工具箱）。
2. 本项目使用了 Lasso 回归和其他统计方法，这些都可以通过 MATLAB 内置工具箱完成。

### 步骤：
1. 下载或克隆本项目。
2. 确保 `personality_data.csv` 文件与脚本在同一目录下。
3. 打开 `personality.m` 脚本，在 MATLAB 中运行。

运行代码后，程序将输出：
   - 控制台打印的结果。
   - 可视化图像文件（保存为 PNG 格式），保存在指定路径。

### 示例用法：
1. 在 MATLAB 中导航到项目目录。
2. 运行以下命令：
   ```matlab
   run('personality.m')
````

## 结果展示

分析结果将展示 **九型人格** 与 **MBTI** 类型之间的相关性系数，并通过多种可视化形式呈现这些关系。这些结果可以进一步用于性格心理学的研究或其他学术分析。

## 许可证

此项目是开源的，遵循 [MIT 许可证](LICENSE)。
