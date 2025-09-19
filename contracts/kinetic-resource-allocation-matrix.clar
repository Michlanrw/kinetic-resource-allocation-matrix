;; Kinetic Resource Allocation Matrix
;; Framework for managing quantum-dimensional artifacts with preservation capabilities

;; Protocol initialization and administrative controls
(define-constant NEXUS-OPERATOR tx-sender)

;; System response indicators for operational states
(define-constant ERROR-ARTIFACT-MISSING (err u301))
(define-constant ERROR-ACCESS-FORBIDDEN (err u308))
(define-constant ERROR-DUPLICATE-ENTRY (err u302))
(define-constant ERROR-INVALID-TARGET (err u306))
(define-constant ERROR-OPERATION-BLOCKED (err u307))
(define-constant ERROR-VALUE-OUT-RANGE (err u304))
(define-constant ERROR-INSUFFICIENT-RIGHTS (err u305))
(define-constant ERROR-MALFORMED-INPUT (err u303))

;; Data storage infrastructure for artifact management
(define-data-var artifact-sequence-number uint u0)

;; Access control matrix for artifact viewing privileges
(define-map viewing-authorization-matrix
  { artifact-id: uint, viewer-address: principal }
  { access-enabled: bool }
)

;; Primary artifact information repository
(define-map artifact-information-vault
  { artifact-id: uint }
  {
    artifact-designation: (string-ascii 64),
    current-guardian: principal,
    power-rating: uint,
    creation-timestamp: uint,
    historical-record: (string-ascii 128),
    category-tags: (list 10 (string-ascii 32))
  }
)

;; Internal validation and utility procedures

;; Check if artifact exists in the system
(define-private (artifact-record-exists (target-artifact-id uint))
  (is-some (map-get? artifact-information-vault { artifact-id: target-artifact-id }))
)

;; Validate individual category tag format
(define-private (category-tag-valid (single-tag (string-ascii 32)))
  (and 
    (> (len single-tag) u0)
    (< (len single-tag) u33)
  )
)

;; Comprehensive category validation
(define-private (validate-category-collection (tag-list (list 10 (string-ascii 32))))
  (and
    (> (len tag-list) u0)
    (<= (len tag-list) u10)
    (is-eq (len (filter category-tag-valid tag-list)) (len tag-list))
  )
)

;; String length boundary verification
(define-private (text-length-check (input-text (string-ascii 64)) (min-size uint) (max-size uint))
  (and 
    (>= (len input-text) min-size)
    (<= (len input-text) max-size)
  )
)

;; Guardian verification for artifact ownership
(define-private (verify-guardian-status (target-id uint) (potential-guardian principal))
  (match (map-get? artifact-information-vault { artifact-id: target-id })
    artifact-info (is-eq (get current-guardian artifact-info) potential-guardian)
    false
  )
)

;; Power rating extraction utility
(define-private (get-artifact-power-level (target-id uint))
  (default-to u0 
    (get power-rating 
      (map-get? artifact-information-vault { artifact-id: target-id })
    )
  )
)

;; Sequence number management
(define-private (increment-artifact-sequence)
  (let ((current-seq (var-get artifact-sequence-number)))
    (var-set artifact-sequence-number (+ current-seq u1))
    (ok current-seq)
  )
)

;; Public interface functions for external interactions

;; Create new artifact entry in the nexus
(define-public (create-new-artifact 
  (designation (string-ascii 64)) 
  (power-level uint) 
  (record (string-ascii 128)) 
  (categories (list 10 (string-ascii 32))))
  (let
    (
      (next-artifact-id (+ (var-get artifact-sequence-number) u1))
    )
    ;; Comprehensive input validation sequence
    (asserts! (and (> (len designation) u0) (< (len designation) u65)) ERROR-MALFORMED-INPUT)
    (asserts! (and (> power-level u0) (< power-level u1000000000)) ERROR-VALUE-OUT-RANGE)
    (asserts! (and (> (len record) u0) (< (len record) u129)) ERROR-MALFORMED-INPUT)
    (asserts! (validate-category-collection categories) ERROR-MALFORMED-INPUT)

    ;; Store artifact information in vault
    (map-insert artifact-information-vault
      { artifact-id: next-artifact-id }
      {
        artifact-designation: designation,
        current-guardian: tx-sender,
        power-rating: power-level,
        creation-timestamp: block-height,
        historical-record: record,
        category-tags: categories
      }
    )

    ;; Grant initial access to creator
    (map-insert viewing-authorization-matrix
      { artifact-id: next-artifact-id, viewer-address: tx-sender }
      { access-enabled: true }
    )

    ;; Update sequence counter
    (var-set artifact-sequence-number next-artifact-id)
    (ok next-artifact-id)
  )
)

;; Retrieve artifact historical information
(define-public (get-artifact-history (target-artifact uint))
  (let
    (
      (artifact-data (unwrap! (map-get? artifact-information-vault { artifact-id: target-artifact }) ERROR-ARTIFACT-MISSING))
    )
    (ok (get historical-record artifact-data))
  )
)

;; Check viewer access permissions
(define-public (check-viewing-permissions (target-artifact uint) (viewer principal))
  (let
    (
      (permission-record (map-get? viewing-authorization-matrix { artifact-id: target-artifact, viewer-address: viewer }))
    )
    (ok (is-some permission-record))
  )
)

;; Count categories assigned to artifact
(define-public (count-artifact-categories (target-artifact uint))
  (let
    (
      (artifact-data (unwrap! (map-get? artifact-information-vault { artifact-id: target-artifact }) ERROR-ARTIFACT-MISSING))
    )
    (ok (len (get category-tags artifact-data)))
  )
)

;; Validate designation format compliance
(define-public (check-designation-format (test-designation (string-ascii 64)))
  (ok (and (> (len test-designation) u0) (<= (len test-designation) u64)))
)

;; Transfer guardian responsibilities
(define-public (transfer-guardianship (target-artifact uint) (new-guardian principal))
  (let
    (
      (current-artifact-data (unwrap! (map-get? artifact-information-vault { artifact-id: target-artifact }) ERROR-ARTIFACT-MISSING))
    )
    (asserts! (artifact-record-exists target-artifact) ERROR-ARTIFACT-MISSING)
    (asserts! (is-eq (get current-guardian current-artifact-data) tx-sender) ERROR-INSUFFICIENT-RIGHTS)

    ;; Update guardian information
    (map-set artifact-information-vault
      { artifact-id: target-artifact }
      (merge current-artifact-data { current-guardian: new-guardian })
    )
    (ok true)
  )
)

;; Modify existing artifact properties
(define-public (update-artifact-properties 
  (target-artifact uint) 
  (new-designation (string-ascii 64)) 
  (new-power-level uint) 
  (new-record (string-ascii 128)) 
  (new-categories (list 10 (string-ascii 32))))
  (let
    (
      (current-data (unwrap! (map-get? artifact-information-vault { artifact-id: target-artifact }) ERROR-ARTIFACT-MISSING))
    )
    ;; Authorization and validation checks
    (asserts! (artifact-record-exists target-artifact) ERROR-ARTIFACT-MISSING)
    (asserts! (is-eq (get current-guardian current-data) tx-sender) ERROR-INSUFFICIENT-RIGHTS)
    (asserts! (and (> (len new-designation) u0) (< (len new-designation) u65)) ERROR-MALFORMED-INPUT)
    (asserts! (and (> new-power-level u0) (< new-power-level u1000000000)) ERROR-VALUE-OUT-RANGE)
    (asserts! (and (> (len new-record) u0) (< (len new-record) u129)) ERROR-MALFORMED-INPUT)
    (asserts! (validate-category-collection new-categories) ERROR-MALFORMED-INPUT)

    ;; Apply updates to artifact record
    (map-set artifact-information-vault
      { artifact-id: target-artifact }
      (merge current-data { 
        artifact-designation: new-designation, 
        power-rating: new-power-level, 
        historical-record: new-record, 
        category-tags: new-categories 
      })
    )
    (ok true)
  )
)

;; Remove artifact from the nexus permanently
(define-public (remove-artifact-from-nexus (target-artifact uint))
  (let
    (
      (artifact-data (unwrap! (map-get? artifact-information-vault { artifact-id: target-artifact }) ERROR-ARTIFACT-MISSING))
    )
    (asserts! (artifact-record-exists target-artifact) ERROR-ARTIFACT-MISSING)
    (asserts! (is-eq (get current-guardian artifact-data) tx-sender) ERROR-INSUFFICIENT-RIGHTS)

    ;; Permanently remove artifact record
    (map-delete artifact-information-vault { artifact-id: target-artifact })
    (ok true)
  )
)

