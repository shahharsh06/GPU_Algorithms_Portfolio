# GPU Algorithms Portfolio

A comprehensive collection of high-performance GPU algorithms implemented in CUDA and OpenMP, focusing on matrix operations and parallel computing techniques.

## 🚀 Project Overview

This portfolio showcases advanced GPU programming techniques through two main algorithms:

1. **Cholesky Factorization** - GPU-accelerated matrix decomposition using CUDA
2. **Strassen Matrix Multiplication** - Parallel matrix multiplication using OpenMP

## 📁 Project Structure

```
GPU_Algorithms_Portfolio/
├── src/
│   ├── cholesky_factorization/
│   │   └── cholesky_gpu.cu          # CUDA implementation of Cholesky factorization
│   └── strassen_multiplication/
│       └── strassen_omp.cpp         # OpenMP implementation of Strassen's algorithm
├── scripts/
│   ├── cholesky_gpu_job.sh          # SLURM job script for Cholesky GPU tests
│   └── strassen_batch_job.sh        # SLURM job script for Strassen tests
├── docs/
│   ├── cholesky_factorization_report.pdf
│   └── strassen_multiplication_report.pdf
├── results/                         # Output files and performance results
└── README.md
```

## 🛠️ Prerequisites

### For Cholesky Factorization (CUDA)
- NVIDIA GPU with CUDA support
- CUDA Toolkit (version 11.0 or later)
- GCC compiler with C++ support
- SLURM workload manager (for HPC cluster execution)

### For Strassen Matrix Multiplication (OpenMP)
- GCC compiler with OpenMP support
- Intel compiler (optional, for better optimization)
- SLURM workload manager (for HPC cluster execution)

## 🏗️ Building and Compilation

### Cholesky Factorization
```bash
# Compile the CUDA code
nvcc -O3 -arch=sm_70 cholesky_gpu.cu -o cholesky_gpu.exe

# Run with different matrix sizes
./cholesky_gpu.exe 1024 256 32    # matrix_size threads_per_block num_blocks
```

### Strassen Matrix Multiplication
```bash
# Compile with OpenMP support
g++ -O3 -fopenmp strassen_omp.cpp -o strassen_omp.exe

# Run with different configurations
./strassen_omp.exe 10 4    # log2(matrix_size) log2(leaf_size)
```

## 🚀 Running on HPC Clusters

### Cholesky Factorization
```bash
# Submit job to SLURM
sbatch scripts/cholesky_gpu_job.sh
```

### Strassen Matrix Multiplication
```bash
# Submit job to SLURM
sbatch scripts/strassen_batch_job.sh
```

## 📊 Performance Features

### Cholesky Factorization
- **Sequential vs Parallel Comparison**: Compares single-threaded and multi-threaded GPU implementations
- **Scaling Analysis**: Tests performance across different matrix sizes (512 to 4096)
- **Thread/Block Optimization**: Finds optimal CUDA thread and block configurations
- **Speedup Measurements**: Reports performance improvements over sequential implementation

### Strassen Matrix Multiplication
- **Recursive Algorithm**: Implements Strassen's divide-and-conquer approach
- **OpenMP Parallelization**: Uses task-based parallelism for recursive calls
- **Leaf Size Optimization**: Tests different leaf matrix sizes for optimal performance
- **Memory Efficiency**: Optimized memory management with contiguous data storage

## 🔬 Algorithm Details

### Cholesky Factorization
The Cholesky factorization decomposes a symmetric positive-definite matrix A into A = R^T * R, where R is an upper triangular matrix. The GPU implementation includes:

- **Device Memory Management**: Efficient GPU memory allocation and data transfer
- **Parallel Kernel Design**: Multiple CUDA kernels for different factorization steps
- **Synchronization**: Proper thread synchronization for data consistency
- **Error Handling**: Comprehensive CUDA error checking and reporting

### Strassen Matrix Multiplication
Strassen's algorithm reduces the complexity of matrix multiplication from O(n³) to O(n^log₂7) ≈ O(n^2.81) by using a divide-and-conquer approach:

- **Recursive Decomposition**: Divides matrices into submatrices
- **Seven Multiplications**: Uses 7 multiplications instead of 8 for 2x2 blocks
- **Task Parallelism**: OpenMP tasks for parallel recursive calls
- **Memory Optimization**: Efficient submatrix extraction and assembly

## 📈 Performance Results

Detailed performance analysis and results are available in the PDF reports in the `docs/` directory:

- **Cholesky Factorization Report**: GPU performance analysis, scaling behavior, and optimization results
- **Strassen Multiplication Report**: OpenMP parallelization results and leaf size optimization

## 🧪 Testing and Validation

Both implementations include comprehensive testing:

- **Correctness Verification**: Results are validated against reference implementations
- **Performance Benchmarking**: Multiple test configurations for thorough analysis
- **Error Tolerance**: Numerical precision validation with configurable tolerances

## 📝 Usage Examples

### Quick Start - Cholesky Factorization
```bash
# Compile
nvcc -O3 cholesky_gpu.cu -o cholesky_gpu.exe

# Test with 1024x1024 matrix
./cholesky_gpu.exe 1024

# Test with custom thread/block configuration
./cholesky_gpu.exe 2048 512 16
```

### Quick Start - Strassen Multiplication
```bash
# Compile
g++ -O3 -fopenmp strassen_omp.cpp -o strassen_omp.exe

# Test with 1024x1024 matrix, leaf size 16
./strassen_omp.exe 10 4
```

## 🤝 Contributing

This is a portfolio project showcasing GPU programming techniques. Feel free to:

- Report issues or bugs
- Suggest performance optimizations
- Propose additional algorithms
- Improve documentation

## 📄 License

This project is for educational and portfolio purposes. Please cite appropriately if used in academic or research contexts.

## 🔗 Related Resources

- [CUDA Programming Guide](https://docs.nvidia.com/cuda/cuda-c-programming-guide/)
- [OpenMP Documentation](https://www.openmp.org/resources/)
- [Strassen's Algorithm](https://en.wikipedia.org/wiki/Strassen_algorithm)
- [Cholesky Decomposition](https://en.wikipedia.org/wiki/Cholesky_decomposition)

---

**Note**: This portfolio demonstrates advanced parallel computing techniques and is suitable for academic study, research, and professional development in GPU programming.
