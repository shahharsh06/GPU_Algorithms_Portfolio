#!/bin/bash

## NECESSARY JOB SPECIFICATIONS
#SBATCH --job-name=StrassenSpeedupTest    # Set job name to "StrassenSpeedupTest"
#SBATCH --time=8:00:00                      # Set the wall clock limit to 8 hr
#SBATCH --nodes=1                           # Request 1 node
#SBATCH --ntasks-per-node=24                # Request 24 tasks/cores per node
#SBATCH --mem=128G                           # Request 128GB per node 
#SBATCH --output=StrassenSpeedup.%j         # Send stdout/err to "StrassenSpeedup.[jobID]"

## OPTIONAL JOB SPECIFICATIONS
## #SBATCH --account=123456                 # Billing account (if required)
## #SBATCH --mail-type=ALL                  # Email on all job events
## #SBATCH --mail-user=email_address        # Email address for notifications

module load intel

export OMP_NUM_THREADS=5                    # Will change to 1 or 5 depending on requirement.

# Loop over matrix sizes 2^k for k = 10,...,14
# and experiment with different leaf sizes 2^q (e.g., q = 2, 4, 6, 8, 10)
for k in 10 11 12; do                       # Will work on the 10, 11, 12 in at once or 13 and 14 after commenting Standard
    for q in 2 4 6 8 10; do
        echo "Running with matrix size 2^$k and leaf size 2^$q"
        ./strassen_omp.exe $k $q
    done
done
