#!/bin/bash
set -ex

echo "Starting calico calibration job"
INPUT_DIR=${INPUT_DIR:-/tmp/calico_input}
OUTPUT_DIR="/mnt/nfs/calibration/calico_output_$(date +%Y%m%d-%H%M%S)"
mkdir -p $INPUT_DIR/data/camera_0 $INPUT_DIR/data/camera_1 $INPUT_DIR/data/camera_2
mkdir -p $OUTPUT_DIR

# Check if images are already populated (from calibration_consumer.py)
# If external directories exist and have images, use them
# Otherwise, fall back to tarball extraction for backward compatibility
for i in 0 1 2; do
  EXTERNAL_DIR="$INPUT_DIR/data/camera_$i/external"
  if [ -d "$EXTERNAL_DIR" ] && [ "$(ls -A $EXTERNAL_DIR 2>/dev/null)" ]; then
    echo "Using existing images in $EXTERNAL_DIR for camera $i"
  else
    echo "No images found in $EXTERNAL_DIR, falling back to tarball extraction for camera $i"
    STREAM_DIR="/mnt/nfs/streams/jpeg/live-stream-camera-$i"
    TARBALL=$(find "$STREAM_DIR" -name '*.tar.gz' -o -name '*.tar' -printf '%T@ %p\n' | sort -nr | sed -n '2p' | cut -d' ' -f2-)
    if [ -z "$TARBALL" ]; then
        echo "Error: No tarball found in $STREAM_DIR and no images in $EXTERNAL_DIR"
        exit 1
    fi
    mkdir -p "$EXTERNAL_DIR"
    echo "Extracting $TARBALL to $EXTERNAL_DIR"
    tar -xf "$TARBALL" -C "$EXTERNAL_DIR"
  fi
done

# Create configuration files from JSON
echo "Creating configuration files"
JSON_FILE="/mnt/nfs/calibration/charuco_board.json"

cp /mnt/nfs/calibration/network_specification_file.json $INPUT_DIR/network_specification_file.json
cp /mnt/nfs/calibration/pattern_square_mm0.txt $INPUT_DIR/pattern_square_mm0.txt

# Verify and copy detector_params.yml
DETECTOR_PARAMS="/calico/src/detector_params.yml"
if [ ! -f "$DETECTOR_PARAMS" ]; then
    echo "Error: detector_params.yml not found at $DETECTOR_PARAMS"
    ls -la /calico/src/ || true
    exit 1
fi

echo "Found detector_params.yml at: $DETECTOR_PARAMS"
echo "File contents (first 5 lines):"
head -5 "$DETECTOR_PARAMS" || true

# Run calibration
echo "Running calico..."
/calico/build/calico --charuco --calibrate --input=$INPUT_DIR --output=$OUTPUT_DIR --src-dir=/calico/src/ --max-external=10

echo "Calibration finished. Results in $OUTPUT_DIR"
