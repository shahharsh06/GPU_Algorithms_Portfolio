#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <new>

#define MAX_MATRIX_SIZE 4096
#define TOL 1.0e-8

#define ERR_MALLOC 1
#define ERR_MEMCPY 2
#define ERR_KERNEL 3

#define DEBUG 1

// Define Matrix
typedef struct {
        int  n;             // order of matrix (number of rows and columns)
        double **elements;      // Allows access to array values as a matrix
        double *array;			// Linear array, stores matrix row-by-row
} Matrix;

// Device routines ..............................................................

__global__ void device_create_matrix_on_device(Matrix); 
__global__ void device_cholesky_factorization(Matrix);
__global__ void device_cholesky_factorization_parallel(Matrix);

// Initializes A.elements of matrix A to point to the start of each row in A.array 
__global__ void device_create_matrix_on_device(Matrix A) {
    for (int i = 0; i < A.n; i++) A.elements[i] = &(A.array[i*A.n]);
}

// Sequential Cholesky factorization on device
__global__ void device_cholesky_factorization(Matrix A) {
    double sqrt_pivot;
    for (int k = 0; k < A.n; k++) {
        sqrt_pivot = sqrt(A.elements[k][k]);
        for (int j = k; j < A.n; j++) {
            A.elements[k][j] = A.elements[k][j]/sqrt_pivot;
        }
        for (int i = k+1; i < A.n; i++) {
            for (int j = k+1; j < A.n; j++) {
                A.elements[i][j] -= A.elements[k][j] * A.elements[k][i];
            }
        }
        for (int j = k+1; j < A.n; j++) {
            A.elements[j][k] = 0.0;
        }
    }
}

// Parallel Cholesky factorization on device
__global__ void device_cholesky_factorization_parallel(Matrix A) {
    int tid = threadIdx.x;
    int bid = blockIdx.x;
    int blockDim_x = blockDim.x;
    int gridDim_x = gridDim.x;
    
    // Each outer loop iteration k must be processed sequentially
    for (int k = 0; k < A.n; k++) {
        // First thread in first block computes the square root of pivot
        if (tid == 0 && bid == 0) {
            A.elements[k][k] = sqrt(A.elements[k][k]);
        }
        
        // Make sure all threads see the updated pivot value
        __syncthreads();
        
        // Parallelize division of the k-th row
        // Each thread handles a subset of columns
        double sqrt_pivot = A.elements[k][k];
        for (int j = k + 1 + tid + bid * blockDim_x; j < A.n; j += blockDim_x * gridDim_x) {
            A.elements[k][j] = A.elements[k][j] / sqrt_pivot;
        }
        
        // Make sure all threads see the updated row before proceeding
        __syncthreads();
        
        // Parallelize the rank-1 update of the trailing submatrix
        // Each thread updates a subset of the elements
        for (int i = k + 1; i < A.n; i++) {
            // Distribute columns across threads
            for (int j = k + 1 + tid + bid * blockDim_x; j < A.n; j += blockDim_x * gridDim_x) {
                if (j >= i) { // Only update upper triangular portion
                    A.elements[i][j] -= A.elements[k][i] * A.elements[k][j];
                }
            }
        }
        
        // Make sure all threads complete rank-1 update before proceeding
        __syncthreads();
        
        // Zero out the lower triangular part in column k
        // Distributed across threads
        for (int i = k + 1 + tid + bid * blockDim_x; i < A.n; i += blockDim_x * gridDim_x) {
            A.elements[i][k] = 0.0;
        }
        
        // Ensure all threads finish before moving to next iteration
        __syncthreads();
    }
}

// prototypes
__global__ void cholesky_pivot(Matrix A, int k);
__global__ void cholesky_divide_row(Matrix A, int k);
__global__ void cholesky_rank1_update(Matrix A, int k);
__global__ void cholesky_zero_lower(Matrix A, int k);

// definitions
__global__ void cholesky_pivot(Matrix A, int k) {
    if (threadIdx.x == 0 && blockIdx.x == 0) {
        A.elements[k][k] = sqrt(A.elements[k][k]);
    }
}

__global__ void cholesky_divide_row(Matrix A, int k) {
    int idx    = blockIdx.x * blockDim.x + threadIdx.x;
    int stride = gridDim.x  * blockDim.x;
    double pivot = A.elements[k][k];
    for (int j = k+1 + idx; j < A.n; j += stride) {
        A.elements[k][j] /= pivot;
    }
}

__global__ void cholesky_rank1_update(Matrix A, int k) {
    int idx    = blockIdx.x * blockDim.x + threadIdx.x;
    int stride = gridDim.x  * blockDim.x;
    int n_tr   = A.n - (k+1);
    for (int tid = idx; tid < n_tr * n_tr; tid += stride) {
        int i = k+1 + tid / n_tr;
        int j = k+1 + tid % n_tr;
        if (j >= i) {
            A.elements[i][j] -= A.elements[k][i] * A.elements[k][j];
        }
    }
}

__global__ void cholesky_zero_lower(Matrix A, int k) {
    int idx    = blockIdx.x * blockDim.x + threadIdx.x;
    int stride = gridDim.x  * blockDim.x;
    for (int i = k+1 + idx; i < A.n; i += stride) {
        A.elements[i][k] = 0.0;
    }
}

// Host routines ..............................................................

Matrix cholesky_factorization(Matrix&);
Matrix product_with_transpose(Matrix& R);
int compare_matrix(Matrix&, Matrix&);
Matrix clone_matrix(Matrix& A); 
void initialize_spd_matrix(Matrix&, double);
Matrix create_matrix(int, int); 
void free_matrix_memory(Matrix&);
void print_matrix(Matrix&); 
void check_error(cudaError_t, int); 
void print_device_properties(); 

// Cholesky factorization on the host (provided for reference only)
Matrix cholesky_factorization(Matrix& A) {
    double sqrt_pivot;
    Matrix R = clone_matrix(A);
    for (int k = 0; k < R.n; k++) {
        sqrt_pivot = sqrt(R.elements[k][k]);
        for (int j = k; j < R.n; j++) {
            R.elements[k][j] = R.elements[k][j]/sqrt_pivot;
        }
        for (int i = k+1; i < R.n; i++) {
            for (int j = k+1; j < R.n; j++) {
                R.elements[i][j] -= R.elements[k][j] * R.elements[k][i];
            }
        }
        for (int j = k+1; j < R.n; j++) {
            R.elements[j][k] = 0.0;
        }
    }
    return R;
}

// Product with transpose
// - return C = R' * R
Matrix product_with_transpose(Matrix& R) {
    Matrix C = create_matrix(R.n,R.n); 
    for (int i = 0; i < R.n; i++) {
        for (int j = 0; j < R.n; j++) {
            C.elements[i][j] = 0.0;
            for (int k = 0; k < R.n; k++)
                C.elements[i][j] += R.elements[k][i]*R.elements[k][j];
        }
    }
    return C;
}

// Compare if matrix is identical to another by checking if 
// their elements are identical within specified tolerance
int compare_matrix(Matrix& A, Matrix& B) {
    int error = 0;
    if (A.n != B.n) return error;
    if (A.n != B.n) return error;  
    for (int i = 0; i < A.n; i++) {
        for (int j = 0; j < A.n; j++) {
            if (fabs(A.elements[i][j] - B.elements[i][j]) > TOL) error = 1;
        }
    }
    return error;
}   

// Clone matrix 
Matrix clone_matrix(Matrix& A) {
    Matrix C = create_matrix(A.n, A.n);
    for (int i = 0; i < C.n; i++) {
        for (int j = 0; j < C.n; j++) {
            C.elements[i][j] = A.elements[i][j];
        }
    }
    return C;
}

// Initialize an SPD matrix (for testing factorization routine)
void initialize_spd_matrix(Matrix& A, double delta) {
    double value;
    for (int i = 0; i < A.n; i++) {
        A.elements[i][i] = delta;
    }
    for (int i = 0; i < A.n; i++) {
        for (int j = i+1; j < A.n; j++) {
            value =(double)(rand())/(double)(RAND_MAX);
            A.elements[i][j] = value;
            A.elements[j][i] = value;
            A.elements[i][i] += fabs(A.elements[i][j]);
            A.elements[j][j] += fabs(A.elements[i][j]);
        }
    }
}

// Create new matrix
// - matrix entries are uninitialized
Matrix create_matrix(int num_rows, int num_cols) {
    Matrix A;
    A.n = num_rows;
    A.n = num_cols;
    A.elements = new double *[A.n];
    A.array = new double[A.n*A.n];
    for (int i = 0; i < A.n; i++) A.elements[i] = &(A.array[i*A.n]);
    return A;
}

// Delete matrix arrays 
void free_matrix_memory(Matrix& A) {
    delete A.elements;
    delete A.array;
}

// Print matrix
void print_matrix(Matrix& A) {
    printf("\n... Printing matrix ... \n");
    for (int i = 0; i < A.n; i++) {
        for (int j = 0; j < A.n; j++) {
            printf(" %8.4f", A.elements[i][j]);
        }
        printf("\n");
    }
}

// Generic error
void check_error(cudaError_t err, int type) {
	if (err != cudaSuccess) {
	    switch(type) {
		    case ERR_MALLOC: 
				fprintf(stderr, "Failed cudaMalloc (error code %s)!\n", cudaGetErrorString(err));
				break;
		    case ERR_MEMCPY: 
				fprintf(stderr, "Failed cudaMemcpy (error code %s)!\n", cudaGetErrorString(err));
				break;
		    case ERR_KERNEL: 
				fprintf(stderr, "Failed kernel launch (error code %s)!\n", cudaGetErrorString(err));
				break;
		}
        exit(0);
	}
}

// Print device properties
void print_device_properties() {
    int i, deviceCount;
    cudaDeviceProp deviceProp;
    cudaGetDeviceCount(&deviceCount);
    printf("------------------------------------------------------------\n");
    printf("Number of GPU devices found = %d\n", deviceCount);
    for ( i = 0; i < deviceCount; ++i ) {
        cudaGetDeviceProperties(&deviceProp, i);
        printf("[Device: %1d] Compute Capability %d.%d.\n", i, deviceProp.major, deviceProp.minor);
        printf(" ... multiprocessor count  = %d\n", deviceProp.multiProcessorCount);
        printf(" ... max threads per multiprocessor = %d\n", deviceProp.maxThreadsPerMultiProcessor);
        printf(" ... max threads per block = %d\n", deviceProp.maxThreadsPerBlock);
        printf(" ... max block dimension   = %d, %d, %d (along x, y, z)\n",
                deviceProp.maxThreadsDim[0], deviceProp.maxThreadsDim[1], deviceProp.maxThreadsDim[2]);
        printf(" ... max grid size         = %d, %d, %d (along x, y, z)\n",
                deviceProp.maxGridSize[0], deviceProp.maxGridSize[1], deviceProp.maxGridSize[2]);
        printf(" ... warp size             = %d\n", deviceProp.warpSize);
        printf(" ... clock rate            = %d MHz\n", deviceProp.clockRate/1000);
    }
    printf("------------------------------------------------------------\n");
}

// Main Program ................................................................

int main(int argc, char *argv[]) {

	cudaError_t err = cudaSuccess;

    // Timing variables
    cudaEvent_t start, stop;            // GPU timing variables
    //float time_array[5];

    // Print device properties
    print_device_properties();

    // Get device information and set device to use
    int deviceCount;
    cudaGetDeviceCount(&deviceCount);
    if (deviceCount > 0) {
        cudaSetDevice(0);
    } else {
        printf("Warning: No GPU device found ... results may be incorrect\n");
    }

    // Timing initializations
    cudaEventCreate(&start);
    cudaEventCreate(&stop);

    // Read input, validate
    if (argc < 2 || argc > 4) {
        printf("Usage: <executable_name> <matrix_size> [threads_per_block] [num_blocks]\n");
        exit(0);
    }
    
    int matrix_size = atoi(argv[1]);
    if (matrix_size > MAX_MATRIX_SIZE) {
        printf("Maximum matrix size allowed: %d.\n", MAX_MATRIX_SIZE);
        exit(0);
    };
    
    // Set default values for threads and blocks if not provided
    int threadsPerBlock = 256;  // Default value
    int numBlocks = 32;         // Default value
    
    // Override defaults if provided as arguments
    if (argc >= 3) {
        threadsPerBlock = atoi(argv[2]);
    }
    if (argc >= 4) {
        numBlocks = atoi(argv[3]);
    }
    
    // Ensure thread and block values are within reasonable limits
    if (threadsPerBlock <= 0 || threadsPerBlock > 1024) {
        printf("Warning: Invalid threads per block value. Using default: 256\n");
        threadsPerBlock = 256;
    }
    
    if (numBlocks <= 0 || numBlocks > 65535) {
        printf("Warning: Invalid number of blocks. Using default: 32\n");
        numBlocks = 32;
    }

    // Initialize matrix A
    Matrix A = create_matrix(matrix_size, matrix_size); 
    initialize_spd_matrix(A, 1.0);

    // Create a copy of A on the device
    // - initialize number of rows and columns of the copy
    // - allocate dA.elements and dA.array on device
    // - copy A.array that has matrix entries to the device
    // - initialize dA.elements on the device 
    Matrix dA;
    dA.n = A.n;
	
    // Allocate linear arrays on device
    size_t size_elements = dA.n*sizeof(double *);
    size_t size_array = dA.n*dA.n*sizeof(double);
    err = cudaMalloc(&dA.elements, size_elements); check_error(err, ERR_MALLOC); 
    err = cudaMalloc(&dA.array, size_array); check_error(err, ERR_MALLOC);

    // Copy matrix elements to device
    err = cudaMemcpy(dA.array, A.array, size_array, cudaMemcpyHostToDevice); check_error(err, ERR_MEMCPY);

    // Initialize row pointer array dA.elements on device
    device_create_matrix_on_device<<<1,1>>>(dA); 
    err = cudaGetLastError(); check_error(err, ERR_KERNEL);

    // First run the sequential implementation for comparison (if matrix size is not too large)
    float sequential_time = 0.0f;
    if (matrix_size <= 2048) {  // Only run sequential for smaller matrices to avoid long runtimes
        cudaEventRecord(start, 0);
        
        device_cholesky_factorization<<<1, 1>>>(dA);
        err = cudaGetLastError(); check_error(err, ERR_KERNEL);
        
        cudaEventRecord(stop, 0);
        cudaEventSynchronize(stop);
        cudaEventElapsedTime(&sequential_time, start, stop);
        
        // Copy result matrix from device to host for verification
        Matrix R_seq = create_matrix(dA.n, dA.n);
        err = cudaMemcpy(R_seq.array, dA.array, size_array, cudaMemcpyDeviceToHost); check_error(err, ERR_MEMCPY);
        
        // Compute C = R'*R and verify
        Matrix RtR_seq = product_with_transpose(R_seq);
        int error_seq = compare_matrix(A, RtR_seq);
        
        printf("Sequential implementation result: %s\n", 
               (error_seq == 0) ? "SUCCESS" : "FAILURE");
        printf("Sequential execution time: %8.4f ms\n", sequential_time);
        
        // Free matrices used for sequential test
        free_matrix_memory(R_seq);
        free_matrix_memory(RtR_seq);
        
        // Re-initialize dA for parallel implementation
        err = cudaMemcpy(dA.array, A.array, size_array, cudaMemcpyHostToDevice); check_error(err, ERR_MEMCPY);
        device_create_matrix_on_device<<<1,1>>>(dA);
        err = cudaGetLastError(); check_error(err, ERR_KERNEL);
    }
    
    // Now run the parallel implementation
    printf("Running Parallel Cholesky factorization with %d blocks of %d threads each\n", 
           numBlocks, threadsPerBlock);
    
    cudaEventRecord(start, 0);
    
    for (int k = 0; k < dA.n; ++k) {
    cholesky_pivot<<<1,1>>>(dA, k);
    err = cudaGetLastError(); check_error(err, ERR_KERNEL);
    cudaDeviceSynchronize();

    cholesky_divide_row<<<numBlocks, threadsPerBlock>>>(dA, k);
    err = cudaGetLastError(); check_error(err, ERR_KERNEL);
    cudaDeviceSynchronize();

    cholesky_rank1_update<<<numBlocks, threadsPerBlock>>>(dA, k);
    err = cudaGetLastError(); check_error(err, ERR_KERNEL);
    cudaDeviceSynchronize();

    cholesky_zero_lower<<<numBlocks, threadsPerBlock>>>(dA, k);
    err = cudaGetLastError(); check_error(err, ERR_KERNEL);
    cudaDeviceSynchronize();
}

    cudaEventRecord(stop, 0);
    cudaEventSynchronize(stop);
    float parallel_time = 0.0f;
    cudaEventElapsedTime(&parallel_time, start, stop);

    // Copy result matrix from device to host
    Matrix R = create_matrix(dA.n, dA.n);
    err = cudaMemcpy(R.array, dA.array, size_array, cudaMemcpyDeviceToHost); check_error(err, ERR_MEMCPY);

    // Compute C = R'*R
    Matrix RtR = product_with_transpose(R);

    // Compare A with C = R'*R
    int error = compare_matrix(A, RtR);

    if (error != 0) {
        printf("+++  Houston, we have a problem! Factorization failed.\n");
    } else {
        printf("+++  Matrix successfully factored\n"); 
    }
    
    printf("Matrix size: %d, GPU parallel execution time: %8.4f ms\n", A.n, parallel_time);
    
    // If we ran sequential implementation, report speedup
    if (matrix_size <= 2048 && sequential_time > 0) {
        printf("Speedup (sequential/parallel): %8.4f\n", sequential_time / parallel_time);
    }

    // Free allocated arrays for A, R, RtR on host
    free_matrix_memory(A); 
    free_matrix_memory(R); 
    free_matrix_memory(RtR); 

    // Free allocated arrays for dA on device
    cudaFree(dA.elements);
    cudaFree(dA.array);
    
    return 0;
}