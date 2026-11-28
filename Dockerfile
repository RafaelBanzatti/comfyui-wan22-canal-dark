# ComfyUI + Wan 2.2 5B (imagem -> vídeo) para RunPod
# Os modelos NÃO ficam dentro da imagem: baixam no primeiro boot para /workspace/models
# (assim a imagem fica leve e, com Network Volume, o download acontece só uma vez).
FROM nvidia/cuda:12.6.3-cudnn-runtime-ubuntu24.04

ENV DEBIAN_FRONTEND=noninteractive \
    PIP_NO_CACHE_DIR=1 \
    PYTHONUNBUFFERED=1 \
    VIRTUAL_ENV=/opt/venv \
    PATH=/opt/venv/bin:$PATH

RUN apt-get update && apt-get install -y --no-install-recommends \
        python3 python3-venv python3-dev build-essential \
        git wget curl aria2 ffmpeg libgl1 libglib2.0-0 \
        openssh-server ca-certificates tini \
    && rm -rf /var/lib/apt/lists/* \
    && python3 -m venv /opt/venv \
    && pip install --upgrade pip wheel setuptools

# PyTorch (CUDA 12.6)
RUN pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu126

# ComfyUI + nós extras
RUN git clone --depth 1 https://github.com/comfyanonymous/ComfyUI.git /opt/ComfyUI \
    && pip install -r /opt/ComfyUI/requirements.txt \
    && cd /opt/ComfyUI/custom_nodes \
    && git clone --depth 1 https://github.com/Comfy-Org/ComfyUI-Manager.git \
    && git clone --depth 1 https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git \
    && git clone --depth 1 https://github.com/kijai/ComfyUI-KJNodes.git \
    && for d in */; do [ -f "$d/requirements.txt" ] && pip install -r "$d/requirements.txt" || true; done

# JupyterLab (gerenciar arquivos, subir LoRAs e imagens pelo navegador)
RUN pip install jupyterlab

COPY extra_model_paths.yaml /opt/ComfyUI/extra_model_paths.yaml
COPY workflows/ /opt/workflows/
COPY scripts/ /opt/scripts/
RUN chmod +x /opt/scripts/*.sh

EXPOSE 8188 8888 22
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/opt/scripts/start.sh"]
