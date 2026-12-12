# Run the desktop demo in five minutes

English | [简体中文](QUICKSTART.zh-CN.md)

You need Python 3.10 or later, a working BLE adapter, and a recorder card that is ready to connect. Run the following commands from the repository root.

```bash
cd "pnote-web-win&Mac-demo"
python -m venv .venv
source .venv/bin/activate                 # Windows PowerShell: .\.venv\Scripts\Activate.ps1
pip install -r requirements.txt -r requirements-web.txt
python main.py --web
```

Open `http://127.0.0.1:8000` in a browser. Use the selector in the top-right corner to switch between Chinese and English. To try the command-line REPL, run `python main.py` from the demo directory and enter the commands below. Set up offline speech dependencies before running `transcribe`.

```text
record> scan
record> connect 0
record> smoke
record> list
record> download 0
record> transcribe 0
```

See the [desktop demo README](README.md) for the complete command list. Offline voice is isolated in [Speech-to-text—text-to-speech](../Speech-to-text%E2%80%94text-to-speech/README.md). From the demo directory, install the offline speech dependencies, download the models, and run the tests.

```bash
cd "../Speech-to-text—text-to-speech"
pip install -r requirements-python.txt
python scripts/fetch_voice_models.py --all
cd "../pnote-web-win&Mac-demo"
python -m unittest discover tests -v
```

Model archives are pinned in `../Speech-to-text—text-to-speech/models/manifest.json`, downloaded from official sherpa-onnx releases, and verified with SHA-256 before extraction. Model weights are intentionally kept out of normal Git history. To use the legacy FunASR fallback, install `requirements-asr.txt` and set `SONICLOUD_VOICE_BACKEND=funasr`.

## Windows/macOS Web demo

The desktop demo provides both a command-line REPL and a browser-based Web console for device discovery, connection checks, recording control, file downloads, WAV playback, real-time streaming, and offline transcription.

![SoniCloud recorder BLE console](%E5%BD%95%E9%9F%B3%E5%8D%A1%20ble%20%E6%8E%A7%E5%88%B6%E5%8F%B0.png)
