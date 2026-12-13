# image-encoding Specification

## Purpose

Encode images as JPEG, resize them with the aspect kept, and prepare frames for storage.

## Requirements

### Requirement: JPEG encoding
The package SHALL encode a `CGImage` as JPEG. The quality value SHALL be clamped to 0 through 1. A failed encode SHALL return no data.

#### Scenario: Encode a frame
- **WHEN** a decoded image is encoded with quality 0.8
- **THEN** the result is JPEG data that inspects as a complete image

### Requirement: Downscaling
Downscaling SHALL keep the aspect ratio, SHALL scale to the requested height, and SHALL NOT scale up. A height greater than the source height SHALL keep the source size.

#### Scenario: Downscale to height
- **WHEN** a 640 by 480 image is prepared at height 240
- **THEN** the result is 320 by 240

#### Scenario: No upscale
- **WHEN** a 64 by 48 image is prepared at height 240
- **THEN** the result stays 64 by 48

### Requirement: Prepare encoded input
Preparing encoded data that needs no downscale SHALL keep the original bytes. With `requireJPEG`, a non-JPEG input SHALL be re-encoded as JPEG.

#### Scenario: JPEG without downscale
- **WHEN** a 64 by 48 JPEG is prepared at height 360
- **THEN** the result uses the original bytes

#### Scenario: PNG when JPEG is required
- **WHEN** a PNG is prepared with `requireJPEG`
- **THEN** the result is JPEG data

### Requirement: Prepare decoded input
Preparing a decoded image SHALL encode it as JPEG at the target size.

#### Scenario: Frame from a decoder
- **WHEN** a 640 by 480 `CGImage` is prepared at height 240
- **THEN** the result is 320 by 240 JPEG data
