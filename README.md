# Personality Database Data Scraper

这个项目是一个 Python 脚本，用于从 [Personality Database](https://www.personality-database.com) 网站抓取并保存 MBTI 类型和九型人格投票数据。它使用 **Selenium** 和 **BeautifulSoup** 来获取和解析网页中的数据，并将其保存到 CSV 文件中。

## 项目概述

该项目的主要功能是使用 **Selenium** 自动化浏览器进行网页数据抓取，解析有关 **MBTI** 和 **九型人格** 的投票数据，并将数据保存为 **CSV** 格式，方便后续分析和处理。该工具会自动遍历指定范围的用户 ID，获取每个用户的性格数据。

### 主要特点：
- **自动化抓取**：使用 **Selenium** 和 **ChromeDriver** 从网站自动抓取用户的 **MBTI** 和 **九型人格** 投票数据。
- **数据解析**：通过 **BeautifulSoup** 解析网页，提取用户的性格数据并整理成结构化数据。
- **数据存储**：抓取的数据将保存到 `personality_data.csv` 文件，方便后续使用。

### 输出：
- **CSV 文件**：保存所有抓取的用户数据，包含每个用户的 **MBTI** 类型和 **九型人格** 类型及其对应的投票比例。

## 安装依赖

在使用本项目之前，请确保安装了以下 Python 库：

```bash
pip install selenium beautifulsoup4 webdriver-manager
````

此外，请确保你安装了 **Google Chrome** 浏览器，并且已将其路径正确配置在 `CHROME_BIN_PATH` 变量中。

## 使用方法

1. **设置 Chrome 浏览器路径**：

   * 打开 `personality_search.py` 文件，找到如下配置：

   ```python
   CHROME_BIN_PATH = r'C:\Program Files\Google\Chrome\Application\chrome.exe'
   ```

   * 如果你安装的 Chrome 浏览器路径不同，请修改为你自己电脑上的路径。

2. **运行脚本**：

   * 在命令行中导航到项目目录，并运行以下命令：

   ```bash
   python personality_search.py
   ```

   * 脚本将开始抓取数据，数据会保存为 `personality_data.csv` 文件，文件中包含每个用户的性格数据。

3. **数据格式**：

   * 输出的 CSV 文件格式如下：

   ```
   ID, 姓名, MBTI类型, MBTI票数, MBTI总票数, 九型人格, 九型票数, 九型总票数, 链接
   ```

## 代码结构

* `personality_search.py`: 主脚本，包含所有数据抓取和解析的逻辑。
* `personality_data.csv`: 保存抓取到的性格数据的 CSV 文件。

## 许可证

本项目遵循 [MIT 许可证](LICENSE)。
