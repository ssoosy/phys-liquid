#!/bin/bash
#SBATCH --job-name phys-liquid-mv
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-gpu=4
#SBATCH --mem-per-gpu=24G
#SBATCH --time 1-0
#SBATCH --partition batch_ugrad
#SBATCH -w ariel-v6
#SBATCH -o /nas2/data/soy1006/repos/logs/slurm-%A-%x.out

cd /nas2/data/soy1006/repos/phys-liquid

# conda 환경 쓰면 주석 풀고 환경 이름 채우세요
source /nas2/data/soy1006/miniconda3/etc/profile.d/conda.sh
conda activate phys-liquid

# 체크포인트 확인
for ckpt in checkpoints/CRM.pth checkpoints/pixel-diffusion.pth checkpoints/ccm-diffusion.pth; do
    if [ ! -f "$ckpt" ]; then
        echo "[ERROR] 체크포인트를 찾을 수 없습니다: $ckpt"
        exit 1
    fi
done

# yaml resume 경로 확인 (로그에 기록만, 중단은 안 함)
echo "[INFO] yaml resume 경로:"
grep -n "resume" configs/nf7_v3_SNR_rd_size_stroke.yaml configs/stage2-v2-snr.yaml || true

# directories / crm_path 하드코딩 패치 (이미 됐으면 자동으로 건너뜀)
python3 - <<'PYEOF'
path = "multiview_batch_inference2.py"
with open(path, "r", encoding="utf-8") as f:
    content = f.read()

old = '''    directories = [
        ("/workspace/data1/", "/workspace/crm_multiview_new/data1"),
        ("/workspace/data2/", "/workspace/crm_multiview_new/data2"),
        ("/workspace/data3/", "/workspace/crm_multiview_new/data3"),
        ("/workspace/data4/", "/workspace/crm_multiview_new/data4"),
    ]

    crm_path = "/workspace/model/CRM/CRM.pth"'''

new = '''    directories = [
        ("data/Phys-Liquid/", "out_new"),
    ]

    crm_path = "checkpoints/CRM.pth"'''

if "data/Phys-Liquid/" in content and 'crm_path = "checkpoints/CRM.pth"' in content:
    print("[INFO] 이미 패치되어 있습니다. 건너뜁니다.")
elif old in content:
    with open(path + ".bak", "w", encoding="utf-8") as f:
        f.write(content)
    content = content.replace(old, new)
    with open(path, "w", encoding="utf-8") as f:
        f.write(content)
    print("[INFO] multiview_batch_inference2.py 패치 완료")
else:
    print("[WARN] 예상한 원본 텍스트를 찾지 못했습니다. 수동 확인 필요.")
PYEOF

mkdir -p out_new

python multiview_batch_inference2.py --scale 5.0 --step 50