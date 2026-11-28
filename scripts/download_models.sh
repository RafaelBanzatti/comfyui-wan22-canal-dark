#!/usr/bin/env bash
# Baixa os modelos para /workspace/models. Arquivos que já existem são pulados.
set -u
M=/workspace/models
mkdir -p $M/{diffusion_models,text_encoders,vae,loras,upscale_models,checkpoints,clip_vision}

dl() {  # dl <url> <pasta> [nome_do_arquivo]
  local url="$1" dir="$2" name="${3:-}"
  [ -z "$name" ] && name="$(basename "${url%%\?*}")"
  if [ -s "$dir/$name" ] && [ ! -f "$dir/$name.aria2" ]; then
    echo "[ok] $name já existe"; return
  fi
  local auth=()
  if [[ "$url" == *huggingface.co* && -n "${HF_TOKEN:-}" ]]; then
    auth=(--header="Authorization: Bearer $HF_TOKEN")
  fi
  if [[ "$url" == *civitai.com* && -n "${CIVITAI_TOKEN:-}" ]]; then
    [[ "$url" == *\?* ]] && url="$url&token=$CIVITAI_TOKEN" || url="$url?token=$CIVITAI_TOKEN"
  fi
  echo "[baixando] $name"
  aria2c -x16 -s16 -k1M --continue=true --console-log-level=warn --summary-interval=30 \
         "${auth[@]}" -d "$dir" -o "$name" "$url" \
    && echo "[ok] $name" || echo "[ERRO] falhou: $name"
}

HF22=https://huggingface.co/Comfy-Org/Wan_2.2_ComfyUI_Repackaged/resolve/main/split_files
HF21=https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files

# --- Wan 2.2 5B (base) ---
dl "$HF22/diffusion_models/wan2.2_ti2v_5B_fp16.safetensors" $M/diffusion_models
dl "$HF22/vae/wan2.2_vae.safetensors"                        $M/vae
dl "$HF21/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" $M/text_encoders

# --- LoRA turbo FastWan (4 passos) ---
dl "https://huggingface.co/Kijai/WanVideo_comfy/resolve/main/FastWan/Wan2_2_5B_FastWanFullAttn_lora_rank_128_bf16.safetensors" $M/loras

# --- Opcional: modelo Turbo completo (DOWNLOAD_TURBO_FULL=1) ---
if [ "${DOWNLOAD_TURBO_FULL:-0}" = "1" ]; then
  dl "https://huggingface.co/Kijai/WanVideo_comfy/resolve/main/Wan22-Turbo/Wan2_2-TI2V-5B-Turbo_fp16.safetensors" $M/diffusion_models
fi

# --- LoRAs extras: EXTRA_LORAS="url1 url2 ..." (Hugging Face ou Civitai) ---
# Civitai: o nome real do arquivo vem do servidor; um marcador evita baixar de novo.
mkdir -p $M/loras/.baixados
for u in ${EXTRA_LORAS:-}; do
  if [[ "$u" == *civitai.com* ]]; then
    mark="$M/loras/.baixados/$(echo -n "$u" | md5sum | cut -c1-16)"
    [ -f "$mark" ] && { echo "[ok] LoRA Civitai já baixada: $u"; continue; }
    url="$u"
    if [ -n "${CIVITAI_TOKEN:-}" ]; then
      [[ "$url" == *\?* ]] && url="$url&token=$CIVITAI_TOKEN" || url="$url?token=$CIVITAI_TOKEN"
    fi
    echo "[baixando] LoRA Civitai: $u"
    aria2c -x16 -s16 -k1M --console-log-level=warn --content-disposition-default-utf8=true \
           --auto-file-renaming=false --allow-overwrite=true -d $M/loras "$url" \
      && touch "$mark" && echo "[ok] $u" || echo "[ERRO] falhou: $u (a LoRA pode exigir CIVITAI_TOKEN)"
  else
    dl "$u" $M/loras
  fi
done

echo "=== DOWNLOADS FINALIZADOS === (aperte R no ComfyUI para atualizar a lista de modelos)"
