#!/usr/bin/env bash
set -euo pipefail

# ===== 入力ポイント（ここだけ編集でOK） =====
WORKDIR="${1:-}"        # 引数で渡せる。空なら実行時に聞く

# ===== 実行時入力 =====
if [ -z "${WORKDIR}" ]; then
  read -r -p "作業フォルダのフルパスを入力（例: /path/to/Vina/1）: " WORKDIR
fi
cd "$WORKDIR"

# 受け皿
mkdir -p Res

# receptor チェック
if [ ! -f receptor.pdbqt ]; then
  echo "ERROR: ${WORKDIR}/receptor.pdbqt が見つかりません。" >&2
  exit 1
fi

# Ligand ファイル数を数えて連番で回す（欠番があっても存在分だけ実行）
shopt -s nullglob
mapfile -t ligs < <(ls Ligand/*.pdbqt 2>/dev/null | sed -E 's#.*/([0-9]+)\.pdbqt#\1#' | sort -n)
if [ ${#ligs[@]} -eq 0 ]; then
  echo "ERROR: Ligand/*.pdbqt が見つかりません。" >&2
  exit 1
fi

echo "Docking 開始（${#ligs[@]} 個）..."
for n in "${ligs[@]}"; do
  LIG="Ligand/${n}.pdbqt"
  OUT="Res/${n}_out.pdbqt"
  LOG="Res/${n}_log.txt"
  echo "  [${n}] $LIG -> $OUT"

  # 画面表示もしつつログ保存（stdout+stderr）
  {
    echo "## Vina run $(date)"
    echo "receptor: $(readlink -f receptor.pdbqt)"
    echo "ligand:   $(readlink -f "$LIG")"
    echo "center:   3.639 21.583 14.222"
    echo "size:     60 60 35"
    echo "-----"
    vina \
      --receptor receptor.pdbqt \
      --ligand   "$LIG" \
      --center_x 3.639 --center_y 21.583 --center_z 14.222 \
      --size_x 60 --size_y 60 --size_z 35 \
      --out "$OUT"
  } 2>&1 | tee "$LOG"
done

echo "完了: 出力は Res/ に保存しました。"

# 細胞内領域
#    --center_x 3.639 --center_y 21.583 --center_z 14.222 \
#    --size_x 60 --size_y 60 --size_z 35 \
