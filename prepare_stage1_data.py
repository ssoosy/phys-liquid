"""
Phys-Liquid의 data/Phys-Liquid/<sample>/liquid/*.png 를
CRM train.py(Stage1)가 요구하는 형식으로 변환합니다.

변환 전:
  data/Phys-Liquid/F0020PL1S1R1/liquid/F0020PL1S1R1_0001_000.png
  data/Phys-Liquid/F0020PL1S1R1/liquid/F0020PL1S1R1_0001_001.png
  ...(view 000~005까지)

변환 후:
  liquid_train_data/F0020PL1S1R1_0001/000.png  (symlink)
  liquid_train_data/F0020PL1S1R1_0001/001.png
  ...
  liquid_train_data/caption.csv

실행:
  cd /nas2/data/soy1006/repos/phys-liquid
  python prepare_stage1_data.py
"""

import re
import csv
from pathlib import Path

SRC_ROOT = Path("data/Phys-Liquid")
DST_ROOT = Path("liquid_train_data")
CAPTION = "A 3D model of a transparent liquid."

FILENAME_RE = re.compile(r"^(?P<sample>.+)_(?P<frame>\d{4})_(?P<view>\d{3})\.png$")


def main():
    DST_ROOT.mkdir(exist_ok=True)

    if not SRC_ROOT.is_dir():
        raise SystemExit(f"[ERROR] {SRC_ROOT} 를 찾을 수 없습니다. 이 스크립트를 레포 루트에서 실행하세요.")

    groups = {}  # key: "<sample>_<frame>" -> {view_int: Path}
    n_pattern_mismatch = 0

    sample_dirs = sorted(SRC_ROOT.iterdir())
    print(f"[INFO] {len(sample_dirs)}개 샘플 폴더 발견")

    for sample_dir in sample_dirs:
        liquid_dir = sample_dir / "liquid"
        if not liquid_dir.is_dir():
            continue
        for f in liquid_dir.glob("*.png"):
            m = FILENAME_RE.match(f.name)
            if not m:
                n_pattern_mismatch += 1
                continue
            key = f"{m.group('sample')}_{m.group('frame')}"
            view = int(m.group("view"))
            groups.setdefault(key, {})[view] = f

    n_ok = 0
    n_incomplete = 0
    rows = []

    for key, views in sorted(groups.items()):
        if not all(v in views for v in range(6)):
            n_incomplete += 1
            continue
        out_dir = DST_ROOT / key
        out_dir.mkdir(exist_ok=True)
        for v in range(6):
            dst = out_dir / f"{v:03d}.png"
            if not dst.exists():
                dst.symlink_to(views[v].resolve())
        rows.append((key, CAPTION))
        n_ok += 1

    with open(DST_ROOT / "caption.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["id", "caption"])
        writer.writerows(rows)

    print(f"[INFO] 변환 완료: {n_ok}개 샘플 -> {DST_ROOT}/")
    print(f"[INFO] 6뷰 미충족으로 스킵된 샘플: {n_incomplete}개")
    print(f"[INFO] 파일명 패턴 안 맞아서 스킵된 파일: {n_pattern_mismatch}개")
    print(f"[INFO] caption.csv 생성 완료 ({len(rows)} rows)")

    if n_ok < 100:
        print("[WARN] eval_size(100)보다 샘플 수가 적으면 train 세트가 비어버릴 수 있습니다."
              " configs/nf7_v3_SNR_rd_size_stroke_train.yaml 의 eval_size 값을 낮추는 걸 고려하세요.")


if __name__ == "__main__":
    main()
