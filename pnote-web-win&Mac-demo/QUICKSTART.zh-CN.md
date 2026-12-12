# 五分钟运行桌面 Demo

简体中文 | [English](QUICKSTART.md)

需要 Python 3.10 以上、可用 BLE 适配器，以及一台处于可连接状态的录音卡。以下命令从仓库根目录执行。

```bash
cd "pnote-web-win&Mac-demo"
python -m venv .venv
source .venv/bin/activate                 # Windows PowerShell: .\.venv\Scripts\Activate.ps1
pip install -r requirements.txt -r requirements-web.txt
python main.py --web
```

浏览器打开 `http://127.0.0.1:8000`。右上角可切换中文和英文。若要用命令行验证，在 Demo 目录运行 `python main.py` 后输入以下命令。`transcribe` 需要先配置下方的离线语音依赖。

```text
record> scan
record> connect 0
record> smoke
record> list
record> download 0
record> transcribe 0
```

完整命令见 [桌面 Demo README](README.md)。离线语音统一放在 [独立语音目录](../Speech-to-text%E2%80%94text-to-speech/README.md)。从 Demo 目录安装离线语音依赖、下载模型并运行测试。

```bash
cd "../Speech-to-text—text-to-speech"
pip install -r requirements-python.txt
python scripts/fetch_voice_models.py --all
cd "../pnote-web-win&Mac-demo"
python -m unittest discover tests -v
```

模型下载地址、版本和 SHA-256 固定在 `../Speech-to-text—text-to-speech/models/manifest.json`。模型从 sherpa-onnx 官方发布下载，通过 SHA-256 校验后再解压。模型权重不提交到普通 Git 历史。旧 FunASR 回退仍可通过 `requirements-asr.txt` 和 `SONICLOUD_VOICE_BACKEND=funasr` 启用。

## pnote-web-win&Mac-demo

桌面 Demo 位于 [`pnote-web-win&Mac-demo`](./)，同时提供命令行 REPL 和浏览器 Web 控制台，可完成设备扫描、连接巡检、录音控制、文件下载、WAV 试听、实时推流和离线转写。

![录音卡 BLE 控制台](%E5%BD%95%E9%9F%B3%E5%8D%A1%20ble%20%E6%8E%A7%E5%88%B6%E5%8F%B0.png)
