;; LandIQ - Soil Health & Land Registry Smart Contract

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-invalid-size (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-expired (err u107))
(define-constant err-invalid-input (err u108))
(define-constant err-invalid-principal (err u109))

;; Data Variables
(define-data-var land-id-nonce uint u0)
(define-data-var assessment-id-nonce uint u0)
(define-data-var total-registered-land uint u0)
(define-data-var total-farmers uint u0)

;; Data Maps
(define-map lands
    { land-id: uint }
    {
        owner: principal,
        location-lat: int,
        location-long: int,
        size-hectares: uint,
        land-type: (string-ascii 50),
        registered-at: uint,
        verified: bool,
        active: bool
    }
)

(define-map soil-health
    { land-id: uint }
    {
        ph-level: uint,
        nitrogen: uint,
        phosphorus: uint,
        potassium: uint,
        organic-matter: uint,
        moisture: uint,
        overall-score: uint,
        last-updated: uint,
        assessor: principal
    }
)

(define-map assessments
    { assessment-id: uint }
    {
        land-id: uint,
        ph-level: uint,
        nitrogen: uint,
        phosphorus: uint,
        potassium: uint,
        organic-matter: uint,
        moisture: uint,
        overall-score: uint,
        timestamp: uint,
        assessor: principal,
        notes: (string-utf8 500)
    }
)

(define-map farmers
    { farmer: principal }
    {
        name: (string-utf8 100),
        registered-at: uint,
        total-lands: uint,
        verified: bool,
        active: bool
    }
)

(define-map land-ownership
    { land-id: uint }
    { owner: principal }
)

(define-map farmer-lands
    { farmer: principal, land-id: uint }
    { registered: bool }
)

(define-map authorized-assessors
    { assessor: principal }
    { authorized: bool, registered-at: uint }
)

(define-map assessment-history
    { land-id: uint, index: uint }
    { assessment-id: uint }
)

(define-map land-assessment-count
    { land-id: uint }
    { count: uint }
)

;; Private Functions
(define-private (calculate-overall-score (ph uint) (nitrogen uint) (phosphorus uint) (potassium uint) (organic-matter uint) (moisture uint))
    (let
        (
            (ph-score (if (and (>= ph u60) (<= ph u75)) u100 (if (and (>= ph u55) (<= ph u80)) u75 u50)))
            (n-score (if (>= nitrogen u70) u100 (if (>= nitrogen u50) u75 u50)))
            (p-score (if (>= phosphorus u70) u100 (if (>= phosphorus u50) u75 u50)))
            (k-score (if (>= potassium u70) u100 (if (>= potassium u50) u75 u50)))
            (om-score (if (>= organic-matter u70) u100 (if (>= organic-matter u50) u75 u50)))
            (m-score (if (and (>= moisture u60) (<= moisture u80)) u100 (if (and (>= moisture u50) (<= moisture u90)) u75 u50)))
        )
        (/ (+ ph-score n-score p-score k-score om-score m-score) u6)
    )
)

(define-private (validate-score (score uint))
    (and (>= score u0) (<= score u100))
)

(define-private (validate-principal (address principal))
    (not (is-eq address 'SP000000000000000000002Q6VF78))
)

(define-private (validate-coordinates (lat int) (long int))
    (and 
        (and (>= lat (- 90000000)) (<= lat 90000000))
        (and (>= long (- 180000000)) (<= long 180000000))
    )
)

(define-private (validate-string-length (str (string-utf8 100)))
    (> (len str) u0)
)

(define-private (validate-notes (notes (string-utf8 500)))
    (<= (len notes) u500)
)

;; Public Functions - Farmer Management
(define-public (register-farmer (name (string-utf8 100)))
    (let
        (
            (farmer-data (map-get? farmers { farmer: tx-sender }))
            (validated-name name)
        )
        (asserts! (validate-string-length name) err-invalid-input)
        (asserts! (is-none farmer-data) err-already-exists)
        (map-set farmers
            { farmer: tx-sender }
            {
                name: validated-name,
                registered-at: stacks-block-height,
                total-lands: u0,
                verified: false,
                active: true
            }
        )
        (var-set total-farmers (+ (var-get total-farmers) u1))
        (ok true)
    )
)

(define-public (verify-farmer (farmer principal))
    (let
        (
            (validated-farmer farmer)
            (farmer-data (unwrap! (map-get? farmers { farmer: validated-farmer }) err-not-found))
        )
        (asserts! (validate-principal farmer) err-invalid-principal)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set farmers
            { farmer: validated-farmer }
            (merge farmer-data { verified: true })
        )
        (ok true)
    )
)

;; Public Functions - Land Registration
(define-public (register-land (location-lat int) (location-long int) (size-hectares uint) (land-type (string-ascii 50)))
    (let
        (
            (new-land-id (+ (var-get land-id-nonce) u1))
            (farmer-data (unwrap! (map-get? farmers { farmer: tx-sender }) err-not-found))
            (validated-lat location-lat)
            (validated-long location-long)
            (validated-type land-type)
        )
        (asserts! (validate-coordinates location-lat location-long) err-invalid-input)
        (asserts! (> size-hectares u0) err-invalid-size)
        (asserts! (> (len land-type) u0) err-invalid-input)
        (asserts! (get active farmer-data) err-unauthorized)
        
        (map-set lands
            { land-id: new-land-id }
            {
                owner: tx-sender,
                location-lat: validated-lat,
                location-long: validated-long,
                size-hectares: size-hectares,
                land-type: validated-type,
                registered-at: stacks-block-height,
                verified: false,
                active: true
            }
        )
        
        (map-set land-ownership
            { land-id: new-land-id }
            { owner: tx-sender }
        )
        
        (map-set farmer-lands
            { farmer: tx-sender, land-id: new-land-id }
            { registered: true }
        )
        
        (map-set farmers
            { farmer: tx-sender }
            (merge farmer-data { total-lands: (+ (get total-lands farmer-data) u1) })
        )
        
        (var-set land-id-nonce new-land-id)
        (var-set total-registered-land (+ (var-get total-registered-land) u1))
        (ok new-land-id)
    )
)

(define-public (verify-land (land-id uint))
    (let
        (
            (validated-id land-id)
            (land-data (unwrap! (map-get? lands { land-id: validated-id }) err-not-found))
        )
        (asserts! (> land-id u0) err-invalid-input)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set lands
            { land-id: validated-id }
            (merge land-data { verified: true })
        )
        (ok true)
    )
)

;; Public Functions - Assessor Management
(define-public (authorize-assessor (assessor principal))
    (let
        (
            (validated-assessor assessor)
        )
        (asserts! (validate-principal assessor) err-invalid-principal)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-assessors
            { assessor: validated-assessor }
            { authorized: true, registered-at: stacks-block-height }
        )
        (ok true)
    )
)

(define-public (revoke-assessor (assessor principal))
    (let
        (
            (validated-assessor assessor)
        )
        (asserts! (validate-principal assessor) err-invalid-principal)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-assessors
            { assessor: validated-assessor }
            { authorized: false, registered-at: stacks-block-height }
        )
        (ok true)
    )
)

;; Public Functions - Soil Assessment
(define-public (submit-soil-assessment 
    (land-id uint)
    (ph-level uint)
    (nitrogen uint)
    (phosphorus uint)
    (potassium uint)
    (organic-matter uint)
    (moisture uint)
    (notes (string-utf8 500))
)
    (let
        (
            (validated-id land-id)
            (land-data (unwrap! (map-get? lands { land-id: validated-id }) err-not-found))
            (assessor-auth (unwrap! (map-get? authorized-assessors { assessor: tx-sender }) err-unauthorized))
            (new-assessment-id (+ (var-get assessment-id-nonce) u1))
            (overall-score (calculate-overall-score ph-level nitrogen phosphorus potassium organic-matter moisture))
            (current-count (default-to { count: u0 } (map-get? land-assessment-count { land-id: validated-id })))
        )
        (asserts! (> land-id u0) err-invalid-input)
        (asserts! (validate-notes notes) err-invalid-input)
        (asserts! (get verified land-data) err-not-verified)
        (asserts! (get active land-data) err-unauthorized)
        (asserts! (get authorized assessor-auth) err-unauthorized)
        (asserts! (validate-score ph-level) err-invalid-score)
        (asserts! (validate-score nitrogen) err-invalid-score)
        (asserts! (validate-score phosphorus) err-invalid-score)
        (asserts! (validate-score potassium) err-invalid-score)
        (asserts! (validate-score organic-matter) err-invalid-score)
        (asserts! (validate-score moisture) err-invalid-score)
        
        (map-set soil-health
            { land-id: validated-id }
            {
                ph-level: ph-level,
                nitrogen: nitrogen,
                phosphorus: phosphorus,
                potassium: potassium,
                organic-matter: organic-matter,
                moisture: moisture,
                overall-score: overall-score,
                last-updated: stacks-block-height,
                assessor: tx-sender
            }
        )
        
        (map-set assessments
            { assessment-id: new-assessment-id }
            {
                land-id: validated-id,
                ph-level: ph-level,
                nitrogen: nitrogen,
                phosphorus: phosphorus,
                potassium: potassium,
                organic-matter: organic-matter,
                moisture: moisture,
                overall-score: overall-score,
                timestamp: stacks-block-height,
                assessor: tx-sender,
                notes: notes
            }
        )
        
        (map-set assessment-history
            { land-id: validated-id, index: (get count current-count) }
            { assessment-id: new-assessment-id }
        )
        
        (map-set land-assessment-count
            { land-id: validated-id }
            { count: (+ (get count current-count) u1) }
        )
        
        (var-set assessment-id-nonce new-assessment-id)
        (ok new-assessment-id)
    )
)

;; Public Functions - Land Transfer
(define-public (transfer-land (land-id uint) (new-owner principal))
    (let
        (
            (validated-id land-id)
            (validated-owner new-owner)
            (land-data (unwrap! (map-get? lands { land-id: validated-id }) err-not-found))
            (old-owner-data (unwrap! (map-get? farmers { farmer: tx-sender }) err-not-found))
            (new-owner-data (unwrap! (map-get? farmers { farmer: validated-owner }) err-not-found))
        )
        (asserts! (> land-id u0) err-invalid-input)
        (asserts! (validate-principal new-owner) err-invalid-principal)
        (asserts! (is-eq (get owner land-data) tx-sender) err-unauthorized)
        (asserts! (get active land-data) err-unauthorized)
        (asserts! (get verified new-owner-data) err-not-verified)
        (asserts! (get active new-owner-data) err-unauthorized)
        
        (map-set lands
            { land-id: validated-id }
            (merge land-data { owner: validated-owner })
        )
        
        (map-set land-ownership
            { land-id: validated-id }
            { owner: validated-owner }
        )
        
        (map-delete farmer-lands { farmer: tx-sender, land-id: validated-id })
        
        (map-set farmer-lands
            { farmer: validated-owner, land-id: validated-id }
            { registered: true }
        )
        
        (map-set farmers
            { farmer: tx-sender }
            (merge old-owner-data { total-lands: (- (get total-lands old-owner-data) u1) })
        )
        
        (map-set farmers
            { farmer: validated-owner }
            (merge new-owner-data { total-lands: (+ (get total-lands new-owner-data) u1) })
        )
        
        (ok true)
    )
)

;; Read-Only Functions
(define-read-only (get-land-info (land-id uint))
    (ok (unwrap! (map-get? lands { land-id: land-id }) err-not-found))
)

(define-read-only (get-soil-health (land-id uint))
    (ok (unwrap! (map-get? soil-health { land-id: land-id }) err-not-found))
)

(define-read-only (get-farmer-info (farmer principal))
    (ok (unwrap! (map-get? farmers { farmer: farmer }) err-not-found))
)

(define-read-only (get-assessment (assessment-id uint))
    (ok (unwrap! (map-get? assessments { assessment-id: assessment-id }) err-not-found))
)

(define-read-only (is-authorized-assessor (assessor principal))
    (match (map-get? authorized-assessors { assessor: assessor })
        auth-data (ok (get authorized auth-data))
        (ok false)
    )
)

(define-read-only (get-land-owner (land-id uint))
    (ok (unwrap! (map-get? land-ownership { land-id: land-id }) err-not-found))
)

(define-read-only (get-assessment-count (land-id uint))
    (ok (default-to { count: u0 } (map-get? land-assessment-count { land-id: land-id })))
)

(define-read-only (get-assessment-by-index (land-id uint) (index uint))
    (ok (unwrap! (map-get? assessment-history { land-id: land-id, index: index }) err-not-found))
)

(define-read-only (get-total-lands)
    (ok (var-get total-registered-land))
)

(define-read-only (get-total-farmers)
    (ok (var-get total-farmers))
)

(define-read-only (owns-land (farmer principal) (land-id uint))
    (match (map-get? farmer-lands { farmer: farmer, land-id: land-id })
        land-data (ok (get registered land-data))
        (ok false)
    )
)

(define-read-only (get-contract-owner)
    (ok contract-owner)
)