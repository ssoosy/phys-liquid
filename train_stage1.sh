#!/bin/bash
#SBATCH --job-name phys-liquid-train1
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-gpu=4
#SBATCH --mem-per-gpu=24G
#SBATCH --time 1-0
#SBATCH --partition batch_ugrad
#SBATCH -w ariel-v7

#SBATCH -o /nas2/data/soy1006/repos/logs/slurm-%A-%x.out

cd /nas2/data/soy1006/repos/phys-liquid

source /nas2/data/soy1006/miniconda3/etc/profile.d/conda.sh
conda activate phys-liquid

export PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True
accelerate launch --num_processes 1 --num_machines 1 --mixed_precision fp16 \
    train.py --config configs/nf7_v3_SNR_rd_size_stroke_train.yaml --logdir train_logs