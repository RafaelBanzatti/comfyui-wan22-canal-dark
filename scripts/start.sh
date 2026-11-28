#!/usr/bin/env bash
set -u
mkdir -p /workspace/{models,input,output,workflows}

# SSH (usa a chave pública cadastrada na sua conta RunPod)
if [ -n "${PUBLIC_KEY:-}" ]; then
  mkdir -p ~/.ssh && echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys && chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys
  ssh-keygen -A >/dev/null 2>&1; mkdir -p /run/sshd; /usr/sbin/sshd
fi

# Workflows aparecem direto no menu Workflows do ComfyUI
mkdir -p /workspace/user/default/workflows
cp -n /opt/workflows/*.json /workspace/user/default/workflows/ 2>/dev/null || true
cp -rn /opt/workflows/api /workspace/workflows/ 2>/dev/null || true
cp -n /opt/scripts/montar_video.py /workspace/ 2>/dev/null || true

# Downloads em segundo plano (acompanhe em /workspace/download.log)
nohup /opt/scripts/download_models.sh > /workspace/download.log 2>&1 &

# JupyterLab na porta 8888. Token = JUPYTER_PASSWORD; se não definir, gera um aleatório
JTOKEN="${JUPYTER_PASSWORD:-$(python -c 'import secrets;print(secrets.token_hex(16))')}"
echo "$JTOKEN" > /workspace/jupyter_token.txt
nohup jupyter lab --ip=0.0.0.0 --port=8888 --no-browser --allow-root \
  --ServerApp.root_dir=/workspace --ServerApp.token="$JTOKEN" \
  --ServerApp.allow_origin='*' > /workspace/jupyter.log 2>&1 &

# ComfyUI na porta 8188
cd /opt/ComfyUI
exec python main.py --listen 0.0.0.0 --port 8188 \
  --input-directory /workspace/input \
  --output-directory /workspace/output \
  --user-directory /workspace/user \
  ${COMFY_ARGS:-}
