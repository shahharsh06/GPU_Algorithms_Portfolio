#!/bin/bash
##ENVIRONMENT SETTINGS; CHANGE WITH CAUTION
#SBATCH --export=NONE                #Do not propagate environment
#SBATCH --get-user-env=L             #Replicate login environment
#
##NECESSARY JOB SPECIFICATIONS
#SBATCH --job-name=Parallel_Cholesky   #Set the job name
#SBATCH --time=16:00:00               #Set the wall clock limit to 16hr
#SBATCH --nodes=1                    #Request 1 node
#SBATCH --ntasks-per-node=1          #Request 1 task per node (for GPU jobs)
#SBATCH --gres=gpu:1                 #Request 1 GPU
#SBATCH --mem=16G                    #Request 16GB memory
#SBATCH --output=cholesky.%j         #Send stdout/err to "cholesky.[jobID]"
#
##OPTIONAL JOB SPECIFICATIONS
##SBATCH --mail-type=ALL              #Send email on all job events
##SBATCH --mail-user=email_address    #Send all emails to email_address
#
##First Executable Line

echo "================================================="
echo "Parallel Cholesky Factorization on GPU (CUDA)"
echo "================================================="

# Show GPU device information by running a small test
echo "GPU Device Information:"
./cholesky_gpu.exe 512

echo "================================================="
echo "Q.1. Testing different matrix sizes with standard configuration"
# Test different matrix sizes with a standard configuration
sizes=(512 1024 2048 4096)
threads=256
blocks=32

for size in "${sizes[@]}"; do
    echo -e "\nMatrix size: ${size}, Threads: ${threads}, Blocks: ${blocks}"
    ./cholesky_gpu.exe ${size} ${threads} ${blocks}
done

echo "================================================="
echo "Q.2. Scaling behavior with fixed matrix size per thread block"
# Test scaling behavior by keeping matrix size per thread block constant
echo -e "\nScaling with fixed load per thread block:"
base_size=1024
threads=256

blocks_array=(1 2 4 8 16 32)
for blocks in "${blocks_array[@]}"; do
    # Scale matrix size proportionally to number of blocks
    size=$((base_size * blocks / blocks_array[0]))
    if [ "$size" -gt 4096 ]; then
        size=4096  # Cap at maximum size
    fi
    echo -e "\nMatrix size: ${size}, Threads: ${threads}, Blocks: ${blocks}"
    ./cholesky_gpu.exe ${size} ${threads} ${blocks}
done

echo "================================================="
echo "Q.3. Single thread vs. parallel implementation comparison"
# Compare single-thread implementation with parallel implementations
echo -e "\nComparing single-thread vs. parallel implementations for size 2048:"
single_threads=1
single_blocks=1
size=2048

# Single thread (baseline)
echo -e "\nBaseline (Single thread):"
./cholesky_gpu.exe ${size} ${single_threads} ${single_blocks}

# Various parallel configurations
thread_configs=(32 64 128 256 512 1024)
for threads in "${thread_configs[@]}"; do
    blocks=32
    echo -e "\nParallel config - Matrix size: ${size}, Threads: ${threads}, Blocks: ${blocks}"
    ./cholesky_gpu.exe ${size} ${threads} ${blocks}
done

echo "================================================="
echo "Q.4. Optimal thread and block configuration testing"
# Find optimal thread/block configuration for a given matrix size
echo -e "\nFinding optimal thread/block configuration for size 4096:"
size=4096

thread_configs=(128 256 512)
block_configs=(8 16 32 64)

for threads in "${thread_configs[@]}"; do
    for blocks in "${block_configs[@]}"; do
        echo -e "\nMatrix size: ${size}, Threads: ${threads}, Blocks: ${blocks}"
        ./cholesky_gpu.exe ${size} ${threads} ${blocks}
    done
done

echo "================================================="
echo "All tests completed!"
echo "================================================="