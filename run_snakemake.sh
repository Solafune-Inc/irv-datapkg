#!/usr/bin/env bash
#
# Script to run Snakemake workflow with proper environment setup
#

set -e  # Exit on error

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

# Setup PATH to include conda environment binaries (needed for gdal_translate, etc.)
export PATH="/home/yasser/miniconda3/envs/datapkg/bin:$PATH"

# S3 credentials for Copernicus Data Space Ecosystem
# You can either:
#   1. Set these environment variables before running this script
#   2. Create S3_ACCESS_KEY and S3_SECRET_KEY files in the project root
#   3. Edit this script to hardcode your credentials (not recommended for production)
if [ -f "S3_ACCESS_KEY" ] && [ -f "S3_SECRET_KEY" ]; then
    export AWS_ACCESS_KEY_ID=$(cat S3_ACCESS_KEY)
    export AWS_SECRET_ACCESS_KEY=$(cat S3_SECRET_KEY)
elif [ -z "$AWS_ACCESS_KEY_ID" ] || [ -z "$AWS_SECRET_ACCESS_KEY" ]; then
    echo "Warning: S3 credentials not found. Set AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY"
    echo "         or create S3_ACCESS_KEY and S3_SECRET_KEY files."
fi

export AWS_S3_ENDPOINT="https://eodata.dataspace.copernicus.eu"

# Load other API credentials from files
if [ -f "ZENODO_TOKEN" ]; then
    export ZENODO_TOKEN=$(cat ZENODO_TOKEN)
else
    echo "Warning: ZENODO_TOKEN file not found"
    export ZENODO_TOKEN="dummy"
fi

if [ -f "CDSAPI_KEY" ]; then
    export CDSAPI_KEY=$(cat CDSAPI_KEY)
else
    echo "Warning: CDSAPI_KEY file not found"
    export CDSAPI_KEY="dummy"
fi

if [ -f "CDSAPI_URL" ]; then
    export CDSAPI_URL=$(cat CDSAPI_URL)
else
    echo "Warning: CDSAPI_URL file not found"
    export CDSAPI_URL="dummy"
fi

# Run snakemake with all arguments passed to this script
# Default to 4 cores if no arguments provided
if [ $# -eq 0 ]; then
    echo "Running snakemake with default settings (4 cores, all targets)..."
    /home/yasser/miniconda3/envs/datapkg/bin/snakemake --snakefile Snakefile --cores 4 "$@"
else
    echo "Running snakemake with custom arguments..."
    /home/yasser/miniconda3/envs/datapkg/bin/snakemake --snakefile Snakefile "$@"
fi
