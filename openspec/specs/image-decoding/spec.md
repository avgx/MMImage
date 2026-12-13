# image-decoding Specification

## Purpose

Recognize complete JPEG and PNG data, say why data is unusable, and decode it at full or reduced size.

## Requirements

### Requirement: Supported formats
The package SHALL accept JPEG and PNG data. Data that is not a JPEG or PNG image SHALL fail with `notAnImage`.

#### Scenario: HTML error page
- **WHEN** the bytes are an HTML page served with status 200
- **THEN** inspection fails with `notAnImage`

### Requirement: Completeness
A recognized image SHALL have its end marker and a complete Image I/O status. A JPEG SHALL end with `FF D9`; a PNG SHALL end with the `IEND` chunk. A known image that is incomplete SHALL fail with `truncated`.

#### Scenario: JPEG without EOI
- **WHEN** a valid JPEG is cut before its `FF D9` marker
- **THEN** inspection fails with `truncated`

#### Scenario: PNG without IEND
- **WHEN** a valid PNG is cut before its `IEND` chunk
- **THEN** inspection fails with `truncated`

### Requirement: Pixel size
A successful inspection SHALL report the image width and height in pixels.

#### Scenario: Inspect a JPEG
- **WHEN** a 64 by 48 JPEG is inspected
- **THEN** the result has type `jpeg` and size 64 by 48

### Requirement: Decoding
Decoding SHALL return the full image, or a thumbnail no larger than `maxPixelSize` on its longer side. A thumbnail SHALL NOT scale the image up.

#### Scenario: Thumbnail
- **WHEN** a 640 by 480 image is decoded with `maxPixelSize` 320
- **THEN** the returned image is 320 by 240

#### Scenario: Unreadable data
- **WHEN** the data cannot be decoded as an image
- **THEN** decoding returns no image
