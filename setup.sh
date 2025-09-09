#!/bin/bash

# GPU Algorithms Portfolio Setup Script
# This script helps set up the development environment

echo "=========================================="
echo "GPU Algorithms Portfolio Setup"
echo "=========================================="

# Check if we're in the right directory
if [ ! -f "README.md" ]; then
    echo "Error: Please run this script from the project root directory"
    exit 1
fi

# Create necessary directories
echo "Creating project directories..."
mkdir -p bin
mkdir -p results
mkdir -p docs

# Check for CUDA installation
echo "Checking CUDA installation..."
if command -v nvcc &> /dev/null; then
    echo "✓ CUDA found: $(nvcc --version | grep release)"
    CUDA_AVAILABLE=true
else
    echo "⚠ CUDA not found. Cholesky factorization will not be available."
    echo "  Please install CUDA Toolkit 11.0 or later"
    CUDA_AVAILABLE=false
fi

# Check for GCC with OpenMP
echo "Checking GCC with OpenMP support..."
if gcc -fopenmp -dumpversion &> /dev/null; then
    echo "✓ GCC with OpenMP found: $(gcc --version | head -n1)"
    OPENMP_AVAILABLE=true
else
    echo "⚠ GCC with OpenMP not found. Strassen multiplication may not work."
    echo "  Please install GCC 7.0 or later with OpenMP support"
    OPENMP_AVAILABLE=false
fi

# Check for Intel compiler (optional)
echo "Checking Intel compiler..."
if command -v icc &> /dev/null; then
    echo "✓ Intel compiler found: $(icc --version | head -n1)"
    INTEL_AVAILABLE=true
else
    echo "ℹ Intel compiler not found (optional)"
    INTEL_AVAILABLE=false
fi

# Check for SLURM (optional)
echo "Checking SLURM..."
if command -v sbatch &> /dev/null; then
    echo "✓ SLURM found: $(sbatch --version | head -n1)"
    SLURM_AVAILABLE=true
else
    echo "ℹ SLURM not found (optional, for HPC cluster execution)"
    SLURM_AVAILABLE=false
fi

# Make scripts executable
echo "Making scripts executable..."
chmod +x scripts/*.sh

# Build available targets
echo "Building available targets..."

if [ "$CUDA_AVAILABLE" = true ]; then
    echo "Building Cholesky factorization (CUDA)..."
    make cholesky_gpu
    if [ $? -eq 0 ]; then
        echo "✓ Cholesky factorization built successfully"
    else
        echo "✗ Failed to build Cholesky factorization"
    fi
fi

if [ "$OPENMP_AVAILABLE" = true ]; then
    echo "Building Strassen multiplication (OpenMP)..."
    make strassen_omp
    if [ $? -eq 0 ]; then
        echo "✓ Strassen multiplication built successfully"
    else
        echo "✗ Failed to build Strassen multiplication"
    fi
fi

if [ "$INTEL_AVAILABLE" = true ] && [ "$OPENMP_AVAILABLE" = true ]; then
    echo "Building Strassen multiplication (Intel compiler)..."
    make strassen_omp_intel
    if [ $? -eq 0 ]; then
        echo "✓ Strassen multiplication (Intel) built successfully"
    else
        echo "✗ Failed to build Strassen multiplication (Intel)"
    fi
fi

echo "=========================================="
echo "Setup Summary:"
echo "=========================================="
echo "CUDA Available: $CUDA_AVAILABLE"
echo "OpenMP Available: $OPENMP_AVAILABLE"
echo "Intel Compiler Available: $INTEL_AVAILABLE"
echo "SLURM Available: $SLURM_AVAILABLE"

echo ""
echo "Next steps:"
echo "1. Run 'make help' to see available build targets"
echo "2. Run 'make test_cholesky' to test Cholesky factorization"
echo "3. Run 'make test_strassen' to test Strassen multiplication"
echo "4. Check the README.md for detailed usage instructions"

echo ""
echo "Setup complete!"
