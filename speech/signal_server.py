import asyncio
import json
import numpy as np
from aiortc import RTCPeerConnection, RTCSessionDescription, MediaStreamTrack
from vosk import Model, KaldiRecognizer
from av.audio.resampler import AudioResampler
import os
import time
import requests
from av import AudioFrame
import signal
import sys
from text_processor import SpeechToDigitalHuman
from collections import deque
import math
try:
    import webrtcvad
    HAS_WEBRTCVAD = True
except ImportError:
    HAS_WEBRTCVAD = False
    print("⚠️ webrtcvad 未安装，仍使用基于 partial 文本的断句退化逻辑")

# 应用初始化
print("="*50)
print("AI党史助教 - 语音识别服务启动中...")
print("="*50)

# SRS服务器配置
SRS_SERVER = os.getenv("SRS_API", "http://127.0.0.1:1985")
STREAM_HOST = os.getenv("STREAM_HOST", "127.0.0.1")
AUDIO_STREAM_NAME = "live/audio"

# 加载中文模型
MODELS_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "vosk-model-cn-0.22")
MODELS_DIR = os.getenv("VOSK_MODEL", MODELS_DIR)
model = Model(MODELS_DIR)

# 初始化语音识别到数字人的处理链
speech_to_digital_human = SpeechToDigitalHuman()
print("🔧 语音识别到数字人处理链已初始化")

async def test_api_connectivity():
    """测试API连通性"""
    test_question = "你作为一个党史AI助教，能够做些什么？"
    print(f"🧪 开始API连通性测试...")
    print(f"📝 测试问题: {test_question}")
    print("=" * 50)
    
    try:
        # 直接调用API进行测试
        response = requests.post(
            # 'http://配置的 QUERY_URL 地址/api/query',
            speech_to_digital_human.sender.api_url,
            headers={
                'Content-Type': 'application/json; charset=utf-8'
            },
            json={
                'question': test_question
            },
            timeout=30  # 30秒超时
        )
        
        if response.status_code == 200:
            data = response.json()
            if data.get('status') == 'success':
                print("✅ API连通性测试成功！")
                print(f"📝 API回答: {data.get('answer', '无回答内容')}")
                return True
            else:
                print("❌ API返回错误:")
                print(f"   错误信息: {data.get('message', '未知错误')}")
                return False
        else:
            print(f"❌ HTTP请求失败: {response.status_code}")
            print(f"   响应内容: {response.text}")
            return False
            
    except requests.exceptions.ConnectionError:
        print("❌ 连接失败！请检查：")
        print("   1. API服务器是否在 配置的 QUERY_URL 地址 运行")
        print("   2. 网络连接是否正常")
        return False
    except requests.exceptions.Timeout:
        print("❌ 请求超时！API服务器响应时间过长")
        return False
    except Exception as e:
        print(f"❌ API测试异常: {e}")
        return False
    finally:
        print("=" * 50)

# 捕获CTRL+C信号
original_sigint = signal.getsignal(signal.SIGINT)

def signal_handler(sig, frame):
    print("\n⚠️ 接收到中断信号，正在退出...")
    # 停止语音识别到数字人服务
    speech_to_digital_human.stop()
    signal.signal(signal.SIGINT, original_sigint)
    os.kill(os.getpid(), signal.SIGINT)

signal.signal(signal.SIGINT, signal_handler)

async def handle_audio(track: MediaStreamTrack):
    """处理音频流，进行语音识别"""
    print(f"🎵 开始处理音频轨道: {track}")
    
    recognizer = KaldiRecognizer(model, 16000)
    recognizer.SetWords(True)
    print("✅ Vosk识别器已初始化，目标采样率: 16000Hz")

    resampler = AudioResampler(format="s16", layout="mono", rate=16000)
    print("✅ 音频重采样器已初始化: s16, mono, 16000Hz")
    
    FRAME_RECV_TIMEOUT_SECONDS = 10.0
    last_frame_time = time.time()

    last_partial = ""
    same_count = 0
    max_same_partial = 25
    frame_count = 0
    total_audio_bytes = 0
    vad_silence_frames = 0
    vad_silence_needed = 40  # 20ms * 40 = 800ms
    vad_frame_bytes = 320 * 2  # 20ms @16k s16
    in_speech = False
    vad = webrtcvad.Vad(2) if HAS_WEBRTCVAD else None

    energy_gate_dbfs = -45.0
    vote_window = 7
    votes = deque(maxlen=vote_window)
    hangover_ms = 250
    min_utt_ms = 250
    max_utt_ms = 6000
    frame_ms = 20
    silence_ms = 0
    speech_ms = 0

    metrics_total_samples = 0
    metrics_sum_squares = 0.0
    metrics_max_abs = 0
    metrics_clipped = 0
    noise_sum_squares = 0.0
    noise_samples = 0
    

    while True:
        try:
            frame = await asyncio.wait_for(track.recv(), timeout=FRAME_RECV_TIMEOUT_SECONDS)
            last_frame_time = time.time()
            frame_count += 1
            
            # 每100帧输出一次统计信息
            if frame_count % 100 == 1:
                print(f"📊 已接收音频帧: {frame_count}")
                
        except asyncio.TimeoutError:
            print(f"⏱ 音频帧接收超时，{FRAME_RECV_TIMEOUT_SECONDS:.0f}s 无新数据，认为流已中断")
            break
        except Exception as e:
            print(f"❌ 音频接收结束: {e}")
            break

        try:
            if isinstance(frame, AudioFrame):
                # 详细的音频帧信息
                if frame_count <= 5:  # 只在前5帧输出详细信息
                    print(f"🔍 音频帧 #{frame_count}:")
                    print(f"   - 格式: {frame.format.name}")
                    print(f"   - 采样率: {frame.sample_rate}Hz")
                    print(f"   - 通道数: {len(frame.layout.channels)}")
                    print(f"   - 每帧样本数: {frame.samples}")
                    print(f"   - 持续时间: {frame.samples / frame.sample_rate * 1000:.1f}ms")
                
                # 重采样到16kHz单声道
                resampled_frames = resampler.resample(frame)
                pcm_bytes = b""
                
                for resampled in resampled_frames:
                    pcm_array = resampled.to_ndarray()
                    pcm_bytes += pcm_array.tobytes()
                
                if len(pcm_bytes) > 0:
                    total_audio_bytes += len(pcm_bytes)
                    
                    
                    # 统计音频能量与峰值
                    try:
                        pcm_int16 = np.frombuffer(pcm_bytes, dtype=np.int16)
                        if pcm_int16.size > 0:
                            abs_vals = np.abs(pcm_int16)
                            peak = int(abs_vals.max()) if abs_vals.size else 0
                            rms = float(np.sqrt(np.mean((pcm_int16.astype(np.float64) / 32768.0) ** 2)))
                            dbfs = 20.0 * math.log10(max(rms, 1e-8))
                            metrics_total_samples += pcm_int16.size
                            metrics_sum_squares += float(np.sum((pcm_int16.astype(np.float64) / 32768.0) ** 2))
                            metrics_max_abs = max(metrics_max_abs, peak)
                            metrics_clipped += int(np.sum(abs_vals >= 32760))
                    except Exception:
                        pass

                    # 每1000帧输出一次音频数据统计
                    if frame_count % 1000 == 1:
                        avg_frame_size = total_audio_bytes / frame_count if frame_count > 0 else 0
                        overall_rms = math.sqrt(metrics_sum_squares / max(metrics_total_samples, 1)) if metrics_total_samples > 0 else 0.0
                        overall_dbfs = 20.0 * math.log10(max(overall_rms, 1e-8))
                        snr_db = None
                        if noise_samples > 0 and speech_ms > 0:
                            speech_power = (metrics_sum_squares / max(metrics_total_samples, 1))
                            noise_power = (noise_sum_squares / noise_samples)
                            if noise_power > 0:
                                snr_db = 10.0 * math.log10(max(speech_power / noise_power, 1e-8))
                        print(f"📈 音频数据统计:")
                        print(f"   - 总接收帧数: {frame_count}")
                        print(f"   - 总音频字节: {total_audio_bytes}")
                        print(f"   - 本帧PCM字节: {len(pcm_bytes)}")
                        print(f"   - 平均帧大小: {avg_frame_size:.1f} 字节")
                        print(f"   - 峰值幅度: {metrics_max_abs}/32768")
                        print(f"   - RMS(dBFS): {overall_dbfs:.1f} dB")
                        print(f"   - 削波样本数: {metrics_clipped}")
                        if snr_db is not None:
                            print(f"   - 粗略SNR: {snr_db:.1f} dB")
                    
                    # 发送给Vosk识别器，并使用VAD+能量门控进行端点控制
                    try:
                        recognizer.AcceptWaveform(pcm_bytes)
                        partial = json.loads(recognizer.PartialResult())
                        part_text = partial.get("partial", "").strip()
                        if part_text:
                            print(f"… 正在识别: '{part_text}'", end="\r")
                            last_partial = part_text

                        if HAS_WEBRTCVAD and vad is not None:
                            bytes_len = len(pcm_bytes)
                            for i in range(0, bytes_len - vad_frame_bytes + 1, vad_frame_bytes):
                                chunk = pcm_bytes[i:i+vad_frame_bytes]
                                pcm_i16 = np.frombuffer(chunk, dtype=np.int16)
                                if pcm_i16.size == 0:
                                    continue
                                rms = float(np.sqrt(np.mean((pcm_i16.astype(np.float64) / 32768.0) ** 2)))
                                dbfs = 20.0 * math.log10(max(rms, 1e-8))
                                vad_flag = vad.is_speech(chunk, 16000) if dbfs > energy_gate_dbfs else False
                                votes.append(1 if vad_flag else 0)
                                smoothed = sum(votes) > (len(votes) // 2)

                                if smoothed:
                                    in_speech = True
                                    vad_silence_frames = 0
                                    speech_ms += frame_ms
                                else:
                                    vad_silence_frames += 1
                                    silence_ms += frame_ms
                                    if not in_speech:
                                        if rms > 0 and pcm_i16.size > 0:
                                            noise_sum_squares += float(np.sum((pcm_i16.astype(np.float64) / 32768.0) ** 2))
                                            noise_samples += pcm_i16.size

                                if in_speech and (vad_silence_frames * frame_ms) >= (vad_silence_needed * frame_ms + hangover_ms):
                                    if speech_ms >= min_utt_ms:
                                        result = json.loads(recognizer.Result())
                                        text = result.get("text", "").strip()
                                        if text:
                                            print(f"\n⏸ 静音断句输出: '{text}'")
                                            speech_to_digital_human.process_recognition_result(text)
                                    in_speech = False
                                    vad_silence_frames = 0
                                    speech_ms = 0
                                    votes.clear()
                                    last_partial = ""

                                if in_speech and speech_ms >= max_utt_ms:
                                    result = json.loads(recognizer.Result())
                                    text = result.get("text", "").strip()
                                    if text:
                                        print(f"\n⏸ 最长时长切分输出: '{text}'")
                                        speech_to_digital_human.process_recognition_result(text)
                                    in_speech = False
                                    vad_silence_frames = 0
                                    speech_ms = 0
                                    votes.clear()
                                    last_partial = ""
                        else:
                            if part_text:
                                if part_text == last_partial:
                                    same_count += 1
                                else:
                                    same_count = 0
                                if same_count >= max_same_partial:
                                    result = json.loads(recognizer.Result())
                                    text = result.get("text", "").strip()
                                    if text:
                                        print(f"\n⏸ 静音断句输出: '{text}'")
                                        speech_to_digital_human.process_recognition_result(text)
                                    same_count = 0
                                    last_partial = ""
                    except Exception as vosk_error:
                        if frame_count <= 10:
                            print(f"⚠️ Vosk处理错误: {vosk_error}")
                else:
                    if frame_count <= 10:
                        print(f"⚠️ 帧 #{frame_count}: 重采样后无数据")
            else:
                if frame_count <= 10:
                    print(f"⚠️ 帧 #{frame_count}: 非音频帧，类型: {type(frame)}")
            
        except Exception as e:
            print(f"❌ 音频处理失败 (帧 #{frame_count}): {e}")
            if frame_count <= 10:
                import traceback
                print(f"详细错误: {traceback.format_exc()}")
            continue
    
    
    # 刷新并发送缓冲区中的剩余内容
    speech_to_digital_human.flush_and_send()
    

    print(f"🏁 音频处理结束，总计处理 {frame_count} 帧，{total_audio_bytes} 字节")

async def check_audio_stream_ready():
    """检查音频流是否已经在SRS上准备就绪"""
    check_url = f"{SRS_SERVER}/api/v1/streams/"
    max_retries = 30  # 最多等待30秒，给客户端合理时间
    retry_count = 0
    
    print(f"⏳ 等待客户端音频流准备就绪...")
    print(f"📡 检查URL: {check_url}")
    
    while retry_count < max_retries:
        try:
            response = requests.get(check_url, timeout=5)
            print(f"🔍 检查第{retry_count+1}次，响应状态: {response.status_code}")
            
            if response.status_code == 200:
                streams = response.json()
                print(f"📊 当前流状态: {streams}")
                
                # 检查是否有音频流
                if 'streams' in streams and len(streams['streams']) > 0:
                    for stream in streams['streams']:
                        stream_info = f"app={stream.get('app')}, name={stream.get('name')}, url={stream.get('url', '')}"
                        print(f"🎵 发现流: {stream_info}")
                        
                        # 检查live/audio流
                        if (stream.get('app') == 'live' and stream.get('name') == 'audio') or \
                           ('live/audio' in str(stream.get('url', ''))):
                            print(f"✅ 检测到音频流已就绪: {stream_info}")
                            return True
                else:
                    print(f"📝 暂无活跃流，继续等待...")
            else:
                print(f"⚠️ API响应异常: {response.status_code} - {response.text}")
                
        except Exception as e:
            print(f"⚠️ 检查流状态出错: {e}")
        
        retry_count += 1
        await asyncio.sleep(2)  # 增加检查间隔
    
    print("❌ 等待音频流超时")
    return False

async def start_audio_receiver():
    """从SRS拉取音频流进行语音识别"""
    # 等待音频流准备就绪
    if not await check_audio_stream_ready():
        print("❌ 无法连接到音频流，退出程序")
        return

    pc = RTCPeerConnection()
    audio_task = None
    
    @pc.on("track")
    async def on_track(track):
        nonlocal audio_task
        if track.kind == "audio":
            print(f"🎤 接收到音频轨道，开始语音识别...")
            audio_task = asyncio.create_task(handle_audio(track))

    @pc.on("connectionstatechange")
    async def on_connectionstatechange():
        print(f"WebRTC连接状态: {pc.connectionState}")
        if pc.connectionState in ["failed", "disconnected", "closed"]:
            await pc.close()
    
    # 添加音频接收器 - 这样WebRTC知道我们想要接收音频
    print("🎧 添加音频接收轨道...")
    pc.addTransceiver("audio", direction="recvonly")
    
    # 创建offer
    print("📞 创建WebRTC offer...")
    offer = await pc.createOffer()
    await pc.setLocalDescription(offer)
    print(f"✅ 本地SDP已设置")
    
    # 向SRS请求音频流
    play_url = f"{SRS_SERVER}/rtc/v1/play/"
    streamurl = f"webrtc://{STREAM_HOST}/live/audio"
    
    try:
        print(f"🔄 连接到SRS音频流: {play_url}")
        print(f"🎵 请求音频流: {streamurl}")
        
        request_body = {
            "api": play_url,
            "clientip": None,
            "sdp": pc.localDescription.sdp,
            "streamurl": streamurl
        }
        
        print(f"📤 请求体: {request_body}")
        
        response = requests.post(
            play_url,
            json=request_body,
            headers={"Content-Type": "application/json"},
            timeout=10
        )
        
        print(f"📡 SRS响应状态: {response.status_code}")
        print(f"📝 SRS响应内容: {response.text}")
        
        if response.status_code == 200:
            answer_data = response.json()
            print(f"✅ 收到SRS响应: {answer_data}")
            
            # 检查SRS响应格式
            if answer_data.get("code") == 0 and "sdp" in answer_data:
                # 设置远程描述
                answer = RTCSessionDescription(
                    sdp=answer_data["sdp"],
                    type="answer"
                )
                await pc.setRemoteDescription(answer)
                print(f"✅ 成功连接到SRS音频流，WebRTC连接已建立")
            else:
                print(f"❌ SRS响应错误: {answer_data}")
                return
            
            # 等待连接建立并保持
            print("⏳ 等待WebRTC连接建立...")
            
            # 等待连接状态变化
            connection_timeout = 30  # 30秒超时
            start_time = asyncio.get_event_loop().time()
            
            while pc.connectionState in ["new", "connecting"]:
                await asyncio.sleep(0.5)
                current_time = asyncio.get_event_loop().time()
                if current_time - start_time > connection_timeout:
                    print("❌ WebRTC连接超时")
                    return
                print(f"🔄 连接状态: {pc.connectionState}")
            
            if pc.connectionState == "connected":
                print("🎉 WebRTC连接成功建立！等待音频数据...")
                # 保持连接，等待音频数据；当音频任务结束时触发重连
                while pc.connectionState == "connected":
                    if audio_task is not None and audio_task.done():
                        try:
                            exc = audio_task.exception()
                            if exc:
                                print(f"⚠️ 音频任务异常结束: {exc}")
                            else:
                                print("🔁 音频任务结束，准备重连")
                        except asyncio.CancelledError:
                            print("🔁 音频任务被取消，准备重连")
                        break
                    await asyncio.sleep(1)
            else:
                print(f"❌ WebRTC连接失败，最终状态: {pc.connectionState}")
                return
                
        else:
            print(f"❌ 连接SRS失败: {response.status_code} - {response.text}")
            
    except Exception as e:
        print(f"❌ 连接SRS出错: {e}")
    finally:
        await pc.close()

async def push_rtmp_to_srs():
    """推送RTMP视频流到SRS（这里是示例，实际的数字人视频生成应该在另一个进程）"""
    rtmp_url = f"rtmp://{STREAM_HOST}/live/video"
    print(f"📹 RTMP推流地址: {rtmp_url}")
    print("   请使用FFmpeg或其他工具推送数字人视频到此地址")
    # 实际的RTMP推流逻辑应该在这里实现
    # 例如调用FFmpeg: ffmpeg -re -i video.mp4 -c copy -f flv rtmp://{STREAM_HOST}/live/video

async def main():
    """主函数"""
    print("🚀 语音识别服务已启动")
    print(f"📡 连接到SRS服务器: {SRS_SERVER}")
    
    # 跳过API连通性测试（按需求）
    print("\n🔍 已跳过API连通性测试（按需求）")
    
    # 启动语音识别到数字人服务
    if speech_to_digital_human.start():
        print("✅ 语音识别到数字人服务已启动")
    else:
        print("⚠️ 语音识别到数字人服务启动失败，但语音识别服务仍将继续")
    
    try:
        # 启动RTMP推流任务（如果需要）
        asyncio.create_task(push_rtmp_to_srs())
        
        # 循环启动音频接收和识别，自动重连
        reconnect_delay_seconds = 2
        while True:
            print("🔄 启动音频接收器...")
            try:
                await start_audio_receiver()
            except Exception as loop_err:
                print(f"⚠️ 音频接收循环异常: {loop_err}")
            print(f"⏳ {reconnect_delay_seconds}s 后重试连接音频流…")
            await asyncio.sleep(reconnect_delay_seconds)
    finally:
        # 确保在程序退出时停止服务
        speech_to_digital_human.stop()

if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        print("\n👋 服务已关闭")
    except Exception as e:
        print(f"❌ 服务运行出错: {e}") 