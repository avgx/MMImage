# image-metadata Specification

## Purpose

Read and write XMP string fields in JPEG images without recompressing the picture.

## Requirements

### Requirement: Embedding metadata
The package SHALL merge XMP string fields into JPEG data and SHALL keep the compressed image as it is. The caller SHALL provide the namespace URI and the prefix.

#### Scenario: Add a field
- **WHEN** a JPEG is given fields, a namespace and a prefix
- **THEN** the result is JPEG data with the same image and the fields in XMP

#### Scenario: Not a JPEG
- **WHEN** PNG data is given for XMP embedding
- **THEN** the operation returns no data

### Requirement: Namespace is a URI
The namespace SHALL be a URI. A URN is enough; it does not have to be a reachable URL.

#### Scenario: URN namespace
- **WHEN** the namespace is `urn:avgx:framecache:1.0`
- **THEN** the fields can be written and read back

### Requirement: Reading metadata
The package SHALL read named string fields from JPEG data or a JPEG file without decoding pixels. A field that is absent SHALL be absent from the result.

#### Scenario: Read a field
- **WHEN** a JPEG has the field `name` in the selected prefix
- **THEN** the read result contains `name` and its value

#### Scenario: Missing metadata
- **WHEN** a JPEG has no XMP metadata
- **THEN** the read result is nil
