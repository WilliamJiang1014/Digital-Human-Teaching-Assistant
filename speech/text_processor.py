import re
import time
from typing import List, Optional
import os
import threading
import queue
import json
from datetime import datetime

# 尝试导入jieba，如果没有安装则使用简单的分词
try:
    import jieba
    HAS_JIEBA = True
except ImportError:
    HAS_JIEBA = False
    print("Optional jieba package unavailable. Using basic text segmentation.")

class TextProcessor:
    """文本处理器，负责将语音识别结果整理成短句"""
    
    def __init__(self):
        self.sentence_buffer = ""
        self.last_sentence_time = time.time()
        self.min_sentence_length = 6  # 最小句子长度（更稳）
        self.max_sentence_length = 30  # 最大句子长度（更紧凑）
        self.sentence_timeout = 1.2  # 句子超时时间（更敏捷）
        
        # 句子结束符
        self.sentence_endings = ['。', '！', '？', '；', '.', '!', '?', ';']
        
        # 停顿词，用于句子分割
        self.pause_words = ['嗯', '呃', '啊', '哦', '那个', '就是', '然后', '所以']
        
    def add_text(self, text: str) -> List[str]:
        """添加识别的文本，返回完整的句子列表"""
        if not text or not text.strip():
            return []
            
        sentences = []
        current_time = time.time()
        
        # 清理文本
        text = text.strip()
        
        # 将文本添加到缓冲区
        if self.sentence_buffer:
            self.sentence_buffer += " " + text
        else:
            self.sentence_buffer = text
            
        # 检查是否有句子结束符
        for ending in self.sentence_endings:
            if ending in self.sentence_buffer:
                # 分割句子
                parts = self.sentence_buffer.split(ending)
                for i, part in enumerate(parts[:-1]):  # 最后一部分可能是未完成的句子
                    sentence = part.strip()
                    if len(sentence) >= self.min_sentence_length:
                        sentences.append(sentence + ending)
                
                # 保留最后一部分作为新的缓冲区
                self.sentence_buffer = parts[-1].strip()
                self.last_sentence_time = current_time
                break
        
        # 如果缓冲区过长或超时，强制分割
        if (len(self.sentence_buffer) > self.max_sentence_length or 
            current_time - self.last_sentence_time > self.sentence_timeout):
            
            if len(self.sentence_buffer) >= self.min_sentence_length:
                # 尝试在停顿词处分割
                best_split = self._find_best_split(self.sentence_buffer)
                if best_split:
                    sentences.append(best_split)
                    self.sentence_buffer = self.sentence_buffer[len(best_split):].strip()
                else:
                    # 如果找不到合适的分割点，直接输出
                    sentences.append(self.sentence_buffer)
                    self.sentence_buffer = ""
                    
                self.last_sentence_time = current_time
        
        return sentences
    
    def _find_best_split(self, text: str) -> Optional[str]:
        """寻找最佳分割点"""
        # 先尝试在停顿词处分割
        for word in self.pause_words:
            if word in text:
                idx = text.find(word)
                if idx > self.min_sentence_length:
                    return text[:idx + len(word)]
        
        # 如果没有停顿词，尝试在合适的长度处分割
        if len(text) > self.max_sentence_length:
            if HAS_JIEBA:
                # 使用jieba分词，在词边界处分割
                words = jieba.lcut(text)
                current_length = 0
                split_point = 0
                
                for i, word in enumerate(words):
                    current_length += len(word)
                    if current_length > self.max_sentence_length * 0.7:  # 在70%长度处分割
                        split_point = sum(len(w) for w in words[:i+1])
                        break
                
                if split_point > self.min_sentence_length:
                    return text[:split_point]
            else:
                # 简单分词：在70%长度处分割
                split_point = int(len(text) * 0.7)
                if split_point > self.min_sentence_length:
                    return text[:split_point]
        
        return None
    
    def flush_buffer(self) -> List[str]:
        """强制输出缓冲区中的内容"""
        if len(self.sentence_buffer) >= self.min_sentence_length:
            sentence = self.sentence_buffer
            self.sentence_buffer = ""
            return [sentence]
        return []

class PostProcessor:
    """文本后处理：标点、规范化、领域纠错（可按需开关）"""
    
    def __init__(self, enable_punctuation: bool = True, enable_normalization: bool = True, enable_domain_correction: bool = True, enable_itn: bool = True, enable_pinyin_correction: bool = True):
        self.enable_punctuation = enable_punctuation
        self.enable_normalization = enable_normalization
        self.enable_domain_correction = enable_domain_correction
        self.enable_itn = enable_itn
        self.enable_pinyin_correction = enable_pinyin_correction
        # 可根据需要扩充或改为文件加载
        self.domain_map = {
            "遵义会": "遵义会议",
            "景冈山": "井冈山",
            "长城": "长征",  # 注意：可能误伤，视情况关闭或精细化
        }
        try:
            from pypinyin import lazy_pinyin
            self._has_pypinyin = True
            self._lazy_pinyin = lazy_pinyin
        except Exception:
            self._has_pypinyin = False
    
    def process(self, text: str) -> str:
        if not text:
            return text
        t = text
        if self.enable_normalization:
            t = self._normalize(t)
        if self.enable_itn:
            t = self._itn(t)
        if self.enable_domain_correction:
            t = self._domain_correct(t)
        if self.enable_pinyin_correction and self._has_pypinyin:
            t = self._pinyin_correction(t)
        if self.enable_punctuation:
            t = self._restore_punctuation(t)
        return t
    
    def _normalize(self, text: str) -> str:
        # 全角转半角
        def to_half_width(s: str) -> str:
            out = []
            for ch in s:
                code = ord(ch)
                if code == 0x3000:
                    out.append(' ')
                elif 0xFF01 <= code <= 0xFF5E:
                    out.append(chr(code - 0xFEE0))
                else:
                    out.append(ch)
            return ''.join(out)
        t = to_half_width(text)
        # 统一空白
        t = re.sub(r"\s+", " ", t).strip()
        # 去除中文之间多余空格
        t = re.sub(r"(?<=[\u4e00-\u9fff])\s+(?=[\u4e00-\u9fff])", "", t)
        # 标点统一（常见中英混用）
        t = t.replace("!", "！").replace("?", "？").replace(";", "；").replace(",", "，")
        return t
    
    def _restore_punctuation(self, text: str) -> str:
        if not text:
            return text
        t = text
        # 如果末尾无终止符，补一个中文句号
        if not re.search(r"[。！？！？.!?;；]$", t):
            t = t + "。"
        # 连续标点压缩
        t = re.sub(r"[。]{2,}", "。", t)
        t = re.sub(r"[！]{2,}", "！", t)
        t = re.sub(r"[？]{2,}", "？", t)
        return t
    
    def _domain_correct(self, text: str) -> str:
        t = text
        for wrong, right in self.domain_map.items():
            if wrong in t:
                t = t.replace(wrong, right)
        return t

    def _itn(self, text: str) -> str:
        # 轻量逆文本标准化：阿拉伯数字间的空格、百分号、日期连接符等
        t = text
        # 12 点 30 分 -> 12:30（可按需）
        t = re.sub(r"(\d+)\s*点\s*(\d+)\s*分", r"\1:\2", t)
        # 2024 年 9 月 10 日 -> 2024年9月10日
        t = re.sub(r"(\d{2,4})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*日", r"\1年\2月\3日", t)
        # 50 % -> 50%
        t = re.sub(r"(\d+)\s*%", r"\1%", t)
        # 去掉数字与单位之间多余空格：100 公里 -> 100公里
        t = re.sub(r"(\d)\s+([\u4e00-\u9fff%℃°])", r"\1\2", t)
        return t

    def _pinyin_correction(self, text: str) -> str:
        # 用拼音近似做简单纠错（仅对短词做替换，避免过度纠错）
        t = text
        candidates = {
            "井冈山": ["景冈山", "景刚山", "景岗山"],
            "遵义会议": ["遵义会", "尊义会议"],
        }
        def pinyin(s: str) -> str:
            return ''.join(self._lazy_pinyin(s)) if self._has_pypinyin else s
        for right, wrong_list in candidates.items():
            pr = pinyin(right)
            for wrong in wrong_list:
                if wrong in t:
                    t = t.replace(wrong, right)
            # 基于拼音近似的兜底（非常保守）
            words = list(set(re.findall(r"[\u4e00-\u9fff]{2,4}", t)))
            for w in words:
                if w == right or len(w) != len(right):
                    continue
                if pinyin(w) == pr:
                    t = t.replace(w, right)
        return t

class DigitalHumanSender:
    """数字人文本发送器 - 使用HTTP API"""
    
    def __init__(self, api_url: str = os.environ.get("QUERY_URL", "http://127.0.0.1:8300/api/query")):
        self.api_url = api_url
        self.connected = False
        self.send_queue = queue.Queue()
        self.send_thread = None
        self.running = False
        
    def connect(self) -> bool:
        import requests
        """连接到数字人API服务器"""
        try:
            # 测试API连接
            test_response = requests.get(self.api_url.replace('/api/query', '/'), timeout=5)
            self.connected = True
            self.running = True
            
            # 启动发送线程
            self.send_thread = threading.Thread(target=self._send_worker, daemon=True)
            self.send_thread.start()
            
            print(f"✅ 成功连接到数字人API服务器: {self.api_url}")
            return True
            
        except Exception as e:
            print(f"❌ 连接数字人API服务器失败: {e}")
            self.connected = False
            return False
    
    def disconnect(self):
        """断开连接"""
        self.running = False
        self.connected = False
        
        if self.send_thread and self.send_thread.is_alive():
            self.send_thread.join(timeout=2)
        
        print("🔌 已断开数字人API服务器连接")
    
    def send_text(self, text: str) -> bool:
        """发送文本到数字人API服务器"""
        if not self.connected:
            print("⚠️ 未连接到数字人API服务器，尝试重连...")
            if not self.connect():
                return False
        
        try:
            # 添加时间戳和格式化
            message = {
                "text": text,
                "timestamp": datetime.now().isoformat(),
                "type": "speech_recognition"
            }
            
            # 将消息加入发送队列
            self.send_queue.put(message)
            print(f"📤 已加入发送队列: '{text}'")
            return True
            
        except Exception as e:
            print(f"❌ 发送文本失败: {e}")
            return False
    
    def _send_worker(self):
        import requests
        """发送工作线程"""
        while self.running:
            try:
                # 从队列中获取消息
                message = self.send_queue.get(timeout=1)
                
                if not self.connected:
                    print("⚠️ 连接已断开，跳过发送")
                    continue
                
                # 发送HTTP POST请求到API
                response = requests.post(
                    self.api_url,
                    headers={
                        'Content-Type': 'application/json; charset=utf-8'
                    },
                    json={
                        'question': message['text']
                    },
                    timeout=60  # 60秒超时
                )
                
                if response.status_code == 200:
                    data = response.json()
                    if data.get('status') == 'success':
                        print(f"✅ 成功发送到数字人API: '{message['text']}'")
                        print(f"📝 API回答: {data.get('answer', '无回答内容')}")
                    else:
                        print(f"❌ API返回错误: {data.get('message', '未知错误')}")
                else:
                    print(f"❌ HTTP请求失败: {response.status_code}")
                    print(f"   响应内容: {response.text}")
                
            except queue.Empty:
                continue
            except requests.exceptions.ConnectionError:
                print("❌ 连接失败！请检查API服务器是否运行")
                self.connected = False
            except requests.exceptions.Timeout:
                print("❌ 请求超时！API服务器响应时间过长")
            except Exception as e:
                print(f"❌ 发送工作线程错误: {e}")
                self.connected = False
                # 尝试重连
                time.sleep(2)
                if self.running:
                    self.connect()

class SpeechToDigitalHuman:
    """语音识别到数字人的完整处理链"""
    
    def __init__(self, api_url: str = os.environ.get("QUERY_URL", "http://127.0.0.1:8300/api/query")):
        self.text_processor = TextProcessor()
        self.post_processor = PostProcessor()
        self.sender = DigitalHumanSender(api_url)
        self.enabled = False
        
    def start(self) -> bool:
        """启动服务"""
        if self.sender.connect():
            self.enabled = True
            print("🚀 语音识别到数字人服务已启动")
            return True
        return False
    
    def stop(self):
        """停止服务"""
        self.enabled = False
        self.sender.disconnect()
        print("⏹️ 语音识别到数字人服务已停止")
    
    def process_recognition_result(self, text: str):
        """处理语音识别结果"""
        if not self.enabled:
            return
            
        # 文本处理
        sentences = self.text_processor.add_text(text)
        
        # 发送完整的句子（经过后处理）
        for sentence in sentences:
            processed = self.post_processor.process(sentence)
            self.sender.send_text(processed)
    
    def flush_and_send(self):
        """强制发送缓冲区内容"""
        if not self.enabled:
            return
            
        sentences = self.text_processor.flush_buffer()
        for sentence in sentences:
            processed = self.post_processor.process(sentence)
            self.sender.send_text(processed)