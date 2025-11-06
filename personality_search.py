import csv
import re
import time
import random
import sys

try:
    from selenium import webdriver
    from selenium.webdriver.chrome.service import Service
    from selenium.webdriver.chrome.options import Options
    from bs4 import BeautifulSoup
    from webdriver_manager.chrome import ChromeDriverManager
except ImportError as e:
    print(f"导入错误: {e}")
    print("请安装所需依赖: pip install selenium beautifulsoup4 webdriver-manager")
    sys.exit(1)

# 配置信息
CHROME_BIN_PATH = r'C:\Program Files\Google\Chrome\Application\chrome.exe'


def setup_driver():
    """设置Chrome浏览器驱动"""
    try:
        chrome_options = Options()
        chrome_options.binary_location = CHROME_BIN_PATH
        chrome_options.add_argument("--headless")
        chrome_options.add_argument("--disable-gpu")
        chrome_options.add_argument(
            "user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/115.0.0.0 Safari/537.36")
        chrome_options.add_argument("--disable-blink-features=AutomationControlled")
        chrome_options.add_experimental_option("excludeSwitches", ["enable-automation"])
        chrome_options.add_experimental_option('useAutomationExtension', False)

        # 使用webdriver-manager自动管理ChromeDriver版本
        service = Service(ChromeDriverManager().install())
        return webdriver.Chrome(service=service, options=chrome_options)
    except Exception as e:
        print(f"浏览器驱动设置失败: {e}")
        print("请检查Chrome浏览器是否安装正确")
        sys.exit(1)

def parse_voting_section(section):
    """解析投票区块数据"""
    results = []
    try:
        # 提取总票数
        total_tag = section.find('label', class_='personality-vote-count')
        total = int(re.search(r'\d+', total_tag.text).group()) if total_tag else 0

        # 提取所有投票项
        for item in section.find_all('div', class_='personality-vote-item'):
            label = item.find('label')
            if not label:
                continue

            # 更新正则表达式以匹配实际格式：类型 (数字 votes)
            match = re.match(r"^\s*([\w\s\/?]+)\s*\((\d+)\s*votes\)\s*$", label.text.strip())
            if match:
                results.append({
                    'type': match.group(1).strip(),
                    'votes': int(match.group(2)),
                    'total': total
                })
            else:
                print(f"无法解析的投票项: {label.text}")
    except Exception as e:
        print(f"解析错误: {str(e)}")
    return results


def get_personality_data(driver, profile_id):
    """获取人格数据"""
    url = f"https://www.personality-database.com/profile/{profile_id}"
    try:
        driver.get(url)
        time.sleep(random.uniform(2, 3))

        # 检查验证页面
        if "Checking your browser" in driver.page_source:
            print(f"ID {profile_id} 需要人工验证")
            return None

        soup = BeautifulSoup(driver.page_source, 'html.parser')

        # 精确查找姓名
        name_tag = soup.find('h1', class_='profile-name') or soup.find('div', class_='profile-name')
        name = name_tag.text.strip() if name_tag else "Unknown"

        # 定位所有投票区块
        sections = soup.find_all('div', class_='rc-collapse personality-vote')

        # 初始化数据容器
        data = {
            'id': profile_id,
            'name': name,
            'mbti': [],
            'enneagram': [],
            'url': url
        }

        for section in sections:
            # 查找区块标题
            title_tag = section.find('label', class_='personality-vote-title')
            if not title_tag:
                continue

            title = title_tag.text.strip()

            # 处理MBTI
            if title == 'Four Letter':
                data['mbti'] = parse_voting_section(section)
            # 处理九型人格
            elif title == 'Enneagram':
                data['enneagram'] = parse_voting_section(section)

        return data

    except Exception as e:
        print(f"ID {profile_id} 请求失败: {str(e)}")
        return None


def save_to_csv(data, filename):
    """保存数据到CSV文件"""
    with open(filename, 'w', newline='', encoding='utf-8-sig') as f:
        writer = csv.writer(f)
        # 写入表头
        writer.writerow([
            'ID', '姓名',
            'MBTI类型', 'MBTI票数', 'MBTI总票数',
            '九型人格', '九型票数', '九型总票数',
            '链接'
        ])

        # 写入数据（确保空值处理）
        for item in data:
            mbti_entries = item['mbti'] or [{'type': 'N/A', 'votes': 'N/A', 'total': 'N/A'}]
            ennea_entries = item['enneagram'] or [{'type': 'N/A', 'votes': 'N/A', 'total': 'N/A'}]

            for mbti in mbti_entries:
                for ennea in ennea_entries:
                    writer.writerow([
                        item['id'],
                        item['name'],
                        mbti['type'],
                        mbti.get('votes', 'N/A'),
                        mbti.get('total', 'N/A'),
                        ennea['type'],
                        ennea.get('votes', 'N/A'),
                        ennea.get('total', 'N/A'),
                        item['url']
                    ])


def main():
    """主函数"""
    driver = setup_driver()
    collected_data = []

    try:
        for profile_id in range(1, 12386):
            print(f"\n=== 正在处理ID {profile_id} ===")

            data = get_personality_data(driver, profile_id)
            if data:
                print(f"找到{len(data['mbti'])}个MBTI记录")
                print(f"找到{len(data['enneagram'])}个九型记录")

                if data['mbti'] or data['enneagram']:
                    collected_data.append(data)
                    print(f"ID {profile_id} 数据有效")
                else:
                    print(f"ID {profile_id} 无有效数据")

            # 随机延迟（1.5-4秒）
            time.sleep(random.uniform(1.5, 4))

    finally:
        driver.quit()
        if collected_data:
            save_to_csv(collected_data, 'personality_data.csv')
            print(f"\n成功保存{len(collected_data)}条数据到 personality_data.csv")
        else:
            print("\n没有获取到有效数据")


if __name__ == "__main__":
    main()