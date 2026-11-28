# ComfyUI + Wan 2.2 5B (imagem → vídeo) – Template RunPod

Ao ligar o pod, você já tem:
- ComfyUI (porta **8188**) com o Manager, o VideoHelperSuite e o KJNodes
- Workflows **NORMAL** e **TURBO** no menu *Workflows* do ComfyUI
- JupyterLab (porta **8888**) pra subir imagens e LoRAs e baixar os vídeos
- Download automático do Wan 2.2 5B, VAE, text encoder e **LoRA FastWan (turbo)**

---

## Passo 1 – Publicar a imagem (uma vez só)

### Pelo GitHub (recomendado, não precisa instalar nada no PC)
1. Crie uma conta em **hub.docker.com**. Em *Account settings → Personal access tokens*, gere um token com permissão **Read & Write**.
2. No GitHub, crie um repositório (pode ser privado) e suba **todos** os arquivos desta pasta, incluindo a pasta oculta `.github`.
3. No repositório: *Settings → Secrets and variables → Actions → New repository secret*. Crie 2 segredos:
   - `DOCKERHUB_USERNAME` → seu usuário do Docker Hub
   - `DOCKERHUB_TOKEN` → o token do item 1
4. Vá em *Actions → "Build e publicar imagem no Docker Hub" → Run workflow*. Leva uns 15 a 25 min.
5. A imagem fica em: `SEU_USUARIO/comfyui-wan22-canal-dark:latest`

Toda vez que você alterar algo e der push na branch `main`, ele builda de novo sozinho.

### Ou pelo seu PC (precisa do Docker Desktop)
```
docker login
docker build -t SEU_USUARIO/comfyui-wan22-canal-dark:latest .
docker push SEU_USUARIO/comfyui-wan22-canal-dark:latest
```

---

## Passo 2 – Criar o template no RunPod
*Manage → My Templates → New Template*

| Campo | Valor |
|---|---|
| Template Type | Pod |
| Container Image | `SEU_USUARIO/comfyui-wan22-canal-dark:latest` |
| Container Disk | 30 GB |
| Volume Disk | 40 GB |
| Volume Mount Path | `/workspace` |
| Expose HTTP Ports | `8188,8888` |
| Expose TCP Ports | `22` (opcional, SSH) |

**Variáveis de ambiente (todas opcionais):**

| Variável | Pra quê |
|---|---|
| `JUPYTER_PASSWORD` | Senha do JupyterLab. Sem ela, o token fica em `/workspace/jupyter_token.txt` |
| `EXTRA_LORAS` | Links de LoRAs separados por espaço (Civitai ou Hugging Face) |
| `CIVITAI_TOKEN` | Necessário pra baixar algumas LoRAs do Civitai |
| `HF_TOKEN` | Para modelos restritos do Hugging Face |
| `DOWNLOAD_TURBO_FULL` | `1` = baixa também o modelo Wan 2.2 5B Turbo completo (~10 GB) |

Se a imagem for privada no Docker Hub, cadastre o login em *Settings → Container Registry Auth* e selecione no template.

---

## Passo 3 – Usar
1. Faça o deploy com o template. Pra simular a 3060 12 GB do professor, use uma **RTX A4000 (16 GB)**. Pra testar mais rápido, use uma RTX 4090.
2. **Primeira vez:** os modelos (~18 GB) baixam sozinhos em uns 3 a 5 min. Acompanhe pelo Jupyter abrindo `download.log`.
   O ComfyUI já abre antes de terminar. Quando o log mostrar `DOWNLOADS FINALIZADOS`, aperte **R** no ComfyUI pra atualizar a lista.
3. *Connect → HTTP 8188* abre o ComfyUI. Em *Workflows*, abra o **wan22_5b_i2v_TURBO**.
4. Suba a imagem no nó **IMAGEM PRINCIPAL**, escreva a ação no **PROMPT DA CENA** e clique em Run.
5. Os vídeos ficam em `/workspace/output/canal_dark/` (baixe pelo Jupyter).

**Dica:** se você usar um *Network Volume*, os modelos ficam salvos e o próximo pod liga já pronto. Sem ele, o download se repete a cada pod novo, mas é automático.

## Ajustar qualidade
- **TURBO:** 4 steps e CFG 1. Se a qualidade ficar fraca, use 5 ou 6 steps. Se sair borrado, troque o sampler pra `lcm`.
- **NORMAL:** 20 steps e CFG 5. É a melhor qualidade, mas é lento.
- **LoRAs de estilo:** coloque o link em `EXTRA_LORAS` (ou suba em `/workspace/models/loras`). No ComfyUI, adicione mais um nó *LoraLoaderModelOnly* em sequência, depois da LoRA FastWan. Use só LoRAs feitas pra **Wan 2.2 5B**, porque LoRAs do 14B não funcionam no 5B.

## Estrutura
```
Dockerfile               imagem (ComfyUI + nós + Jupyter)
extra_model_paths.yaml   faz o ComfyUI usar /workspace/models
scripts/start.sh         inicia tudo ao ligar o pod
scripts/download_models.sh  baixa os modelos (pula o que já existe)
scripts/montar_video.py  junta cenas + narração + música
workflows/               workflows NORMAL e TURBO (+ versões API)
.github/workflows/docker.yml  build automático no GitHub
```
