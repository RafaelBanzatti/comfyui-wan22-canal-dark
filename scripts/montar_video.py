"""
Monta o vídeo final do canal dark:
  cenas animadas (clipes do ComfyUI) + narração + música de fundo.

- Junta os clipes em ordem alfabética (cena_00001, cena_00002, ...).
- Se as cenas forem mais curtas que a narração, repete as cenas até cobrir.
- A música toca baixinho e abaixa sozinha quando a narração fala (ducking).
- O vídeo final tem exatamente a duração da narração.

Precisa do ffmpeg instalado (ffmpeg e ffprobe no PATH).

Uso:
  python montar_video.py --cenas "C:/ComfyUI/output/canal_dark" --narracao narracao.mp3 --musica musica.mp3 --saida video_final.mp4
"""
import argparse
import subprocess
import tempfile
from pathlib import Path


def duracao(arquivo: Path) -> float:
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration",
         "-of", "default=nw=1:nk=1", str(arquivo)],
        capture_output=True, text=True, check=True)
    return float(out.stdout.strip())


def main():
    p = argparse.ArgumentParser(description="Junta cenas + narração + música")
    p.add_argument("--cenas", required=True, help="Pasta com os clipes .mp4 gerados no ComfyUI")
    p.add_argument("--narracao", required=True, help="Áudio da narração (mp3/wav)")
    p.add_argument("--musica", required=True, help="Música de fundo (mp3/wav)")
    p.add_argument("--saida", default="video_final.mp4")
    p.add_argument("--volume-musica", type=float, default=0.15, help="0.0 a 1.0 (padrão 0.15)")
    a = p.parse_args()

    clipes = sorted(Path(a.cenas).glob("*.mp4"))
    if not clipes:
        raise SystemExit(f"Nenhum .mp4 encontrado em {a.cenas}")
    narr = Path(a.narracao)
    total = duracao(narr)
    print(f"{len(clipes)} cenas | narração de {total/60:.1f} min")

    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        lista = tmp / "lista.txt"
        lista.write_text("".join(f"file '{c.resolve().as_posix()}'\n" for c in clipes), encoding="utf-8")
        juntas = tmp / "cenas.mp4"
        # 1) junta as cenas (re-encoda para garantir compatibilidade entre clipes)
        subprocess.run(["ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", str(lista),
                        "-an", "-c:v", "libx264", "-preset", "veryfast", "-crf", "20",
                        "-pix_fmt", "yuv420p", str(juntas)], check=True)

        # 2) vídeo (em loop se precisar) + narração + música com ducking
        filtro = (
            "[1:a]asplit=2[narr][chave];"
            f"[2:a]volume={a.volume_musica}[mus];"
            "[mus][chave]sidechaincompress=threshold=0.05:ratio=8:attack=20:release=400[musduck];"
            "[narr][musduck]amix=inputs=2:duration=first:normalize=0[audio]"
        )
        subprocess.run(["ffmpeg", "-y",
                        "-stream_loop", "-1", "-i", str(juntas),
                        "-i", str(narr),
                        "-stream_loop", "-1", "-i", a.musica,
                        "-filter_complex", filtro,
                        "-map", "0:v", "-map", "[audio]",
                        "-t", f"{total:.3f}",
                        "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-pix_fmt", "yuv420p",
                        "-c:a", "aac", "-b:a", "192k", a.saida], check=True)
    print(f"Pronto: {a.saida}")


if __name__ == "__main__":
    main()
