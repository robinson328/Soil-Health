# LandIQ - Soil Health & Land Registry Smart Contract

## Overview

LandIQ is a blockchain-based land registry and soil health management system built on the Stacks blockchain using Clarity smart contracts. The platform enables farmers to register land parcels, track soil health metrics, and maintain transparent ownership records while authorized assessors conduct and record soil health assessments.

## Features

### Core Functionality

- **Farmer Registration**: On-chain farmer profile management with verification system
- **Land Registry**: Decentralized land parcel registration with geolocation data
- **Soil Health Tracking**: Comprehensive soil assessment with 6 key metrics
- **Assessment History**: Complete historical tracking of all soil assessments
- **Land Transfer**: Secure peer-to-peer land ownership transfers
- **Assessor Authorization**: Role-based access control for soil health assessors
- **Automated Scoring**: Algorithm-based overall soil health score calculation

### Key Metrics Tracked

- pH Level
- Nitrogen content
- Phosphorus content
- Potassium content
- Organic matter
- Moisture levels

## Contract Architecture

### Data Variables

- `land-id-nonce`: Auto-incrementing land parcel identifier
- `assessment-id-nonce`: Auto-incrementing assessment identifier
- `total-registered-land`: Total count of registered land parcels
- `total-farmers`: Total count of registered farmers

### Data Maps

1. **lands**: Core land parcel information
2. **soil-health**: Current soil health status per land parcel
3. **assessments**: Historical assessment records
4. **farmers**: Farmer profile information
5. **land-ownership**: Land ownership mapping
6. **farmer-lands**: Farmer-to-land relationship mapping
7. **authorized-assessors**: Authorized assessor registry
8. **assessment-history**: Assessment history by land and index
9. **land-assessment-count**: Assessment count per land parcel

## Public Functions

### Farmer Management

#### register-farmer
```clarity
(register-farmer (name (string-utf8 100)))
```
Registers a new farmer on the platform.

**Parameters:**
- `name`: Farmer's name (1-100 UTF-8 characters)

**Returns:** `(ok true)` on success

**Requirements:**
- Name must not be empty
- Farmer must not already be registered

---

#### verify-farmer
```clarity
(verify-farmer (farmer principal))
```
Verifies a registered farmer (contract owner only).

**Parameters:**
- `farmer`: Principal address of the farmer to verify

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be contract owner
- Farmer must exist
- Valid principal address

---

### Land Registration

#### register-land
```clarity
(register-land (location-lat int) (location-long int) (size-hectares uint) (land-type (string-ascii 50)))
```
Registers a new land parcel.

**Parameters:**
- `location-lat`: Latitude in microdegrees (-90000000 to 90000000)
- `location-long`: Longitude in microdegrees (-180000000 to 180000000)
- `size-hectares`: Land size in hectares (must be > 0)
- `land-type`: Land classification (non-empty string)

**Returns:** `(ok land-id)` with the new land ID

**Requirements:**
- Caller must be a registered, active farmer
- Valid coordinates and size
- Non-empty land type

---

#### verify-land
```clarity
(verify-land (land-id uint))
```
Verifies a registered land parcel (contract owner only).

**Parameters:**
- `land-id`: ID of the land to verify

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be contract owner
- Land must exist
- Valid land ID

---

### Assessor Management

#### authorize-assessor
```clarity
(authorize-assessor (assessor principal))
```
Authorizes a new soil health assessor (contract owner only).

**Parameters:**
- `assessor`: Principal address of the assessor

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be contract owner
- Valid principal address

---

#### revoke-assessor
```clarity
(revoke-assessor (assessor principal))
```
Revokes assessor authorization (contract owner only).

**Parameters:**
- `assessor`: Principal address of the assessor

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be contract owner
- Valid principal address

---

### Soil Assessment

#### submit-soil-assessment
```clarity
(submit-soil-assessment 
    (land-id uint)
    (ph-level uint)
    (nitrogen uint)
    (phosphorus uint)
    (potassium uint)
    (organic-matter uint)
    (moisture uint)
    (notes (string-utf8 500))
)
```
Submits a soil health assessment for a land parcel.

**Parameters:**
- `land-id`: ID of the land being assessed
- `ph-level`: pH level (0-100 scale)
- `nitrogen`: Nitrogen content (0-100 scale)
- `phosphorus`: Phosphorus content (0-100 scale)
- `potassium`: Potassium content (0-100 scale)
- `organic-matter`: Organic matter content (0-100 scale)
- `moisture`: Moisture level (0-100 scale)
- `notes`: Assessment notes (max 500 characters)

**Returns:** `(ok assessment-id)` with the new assessment ID

**Requirements:**
- Caller must be an authorized assessor
- Land must exist, be verified, and active
- All metric values must be 0-100
- Notes must not exceed 500 characters

**Scoring Algorithm:**
The overall score is calculated as the average of six component scores:
- pH: Optimal 6.0-7.5 (60-75)
- Nitrogen: Optimal >= 70
- Phosphorus: Optimal >= 70
- Potassium: Optimal >= 70
- Organic Matter: Optimal >= 70
- Moisture: Optimal 60-80

---

### Land Transfer

#### transfer-land
```clarity
(transfer-land (land-id uint) (new-owner principal))
```
Transfers land ownership to another verified farmer.

**Parameters:**
- `land-id`: ID of the land to transfer
- `new-owner`: Principal address of the new owner

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be the current land owner
- Land must be active
- New owner must be a registered, verified, and active farmer
- Valid principal address

---

## Read-Only Functions

### get-land-info
```clarity
(get-land-info (land-id uint))
```
Retrieves complete land parcel information.

**Returns:** Land data including owner, location, size, type, registration date, verification status, and active status.

---

### get-soil-health
```clarity
(get-soil-health (land-id uint))
```
Retrieves current soil health data for a land parcel.

**Returns:** Current soil health metrics including all measurements, overall score, last update time, and assessor.

---

### get-farmer-info
```clarity
(get-farmer-info (farmer principal))
```
Retrieves farmer profile information.

**Returns:** Farmer data including name, registration date, total lands, verification status, and active status.

---

### get-assessment
```clarity
(get-assessment (assessment-id uint))
```
Retrieves a specific assessment record.

**Returns:** Complete assessment data including all metrics, timestamp, assessor, and notes.

---

### is-authorized-assessor
```clarity
(is-authorized-assessor (assessor principal))
```
Checks if an address is an authorized assessor.

**Returns:** `(ok true)` if authorized, `(ok false)` otherwise.

---

### get-land-owner
```clarity
(get-land-owner (land-id uint))
```
Retrieves the owner of a land parcel.

**Returns:** Land ownership record with owner principal.

---

### get-assessment-count
```clarity
(get-assessment-count (land-id uint))
```
Retrieves the total number of assessments for a land parcel.

**Returns:** Assessment count record.

---

### get-assessment-by-index
```clarity
(get-assessment-by-index (land-id uint) (index uint))
```
Retrieves an assessment ID by its index in a land's history.

**Parameters:**
- `land-id`: ID of the land
- `index`: Index in the assessment history (0-based)

**Returns:** Assessment ID at the specified index.

---

### get-total-lands
```clarity
(get-total-lands)
```
Retrieves the total number of registered land parcels.

**Returns:** Total registered land count.

---

### get-total-farmers
```clarity
(get-total-farmers)
```
Retrieves the total number of registered farmers.

**Returns:** Total farmer count.

---

### owns-land
```clarity
(owns-land (farmer principal) (land-id uint))
```
Checks if a farmer owns a specific land parcel.

**Returns:** `(ok true)` if farmer owns the land, `(ok false)` otherwise.

---

### get-contract-owner
```clarity
(get-contract-owner)
```
Retrieves the contract owner's principal address.

**Returns:** Contract owner principal.

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-unauthorized | Caller not authorized for this action |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-score | Score value outside valid range (0-100) |
| u105 | err-invalid-size | Invalid land size (must be > 0) |
| u106 | err-not-verified | Resource not yet verified |
| u107 | err-expired | Resource has expired |
| u108 | err-invalid-input | Invalid input parameter |
| u109 | err-invalid-principal | Invalid principal address |