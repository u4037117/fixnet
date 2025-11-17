;; FixNet - Smart Property Maintenance Ledger
;; A comprehensive system for tracking property maintenance, repairs, and inspections

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-input (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-already-completed (err u107))
(define-constant err-invalid-property (err u108))

;; Data Variables
(define-data-var property-counter uint u0)
(define-data-var job-counter uint u0)
(define-data-var inspection-counter uint u0)
(define-data-var worker-counter uint u0)

;; Property status types
(define-constant status-active u1)
(define-constant status-inactive u2)
(define-constant status-under-maintenance u3)

;; Job status types
(define-constant job-status-pending u1)
(define-constant job-status-in-progress u2)
(define-constant job-status-completed u3)
(define-constant job-status-verified u4)
(define-constant job-status-cancelled u5)

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-urgent u4)

;; Data Maps

;; Properties: Store property information
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    address: (string-ascii 200),
    property-type: (string-ascii 50),
    square-footage: uint,
    year-built: uint,
    status: uint,
    registered-at: uint,
    last-inspection: uint
  }
)

;; Workers: Track maintenance workers and their credentials
(define-map workers
  { worker-id: uint }
  {
    worker-address: principal,
    name: (string-ascii 100),
    specialty: (string-ascii 100),
    verified: bool,
    rating: uint,
    jobs-completed: uint,
    registered-at: uint
  }
)

;; Worker lookup by address
(define-map worker-addresses
  { worker-address: principal }
  { worker-id: uint }
)

;; Maintenance Jobs: Track repair and maintenance work
(define-map maintenance-jobs
  { job-id: uint }
  {
    property-id: uint,
    worker-id: uint,
    title: (string-ascii 200),
    description: (string-ascii 500),
    category: (string-ascii 50),
    priority: uint,
    status: uint,
    estimated-cost: uint,
    actual-cost: uint,
    created-at: uint,
    started-at: uint,
    completed-at: uint,
    verified-by: (optional principal),
    verification-notes: (optional (string-ascii 500))
  }
)

;; Inspections: Record property inspections
(define-map inspections
  { inspection-id: uint }
  {
    property-id: uint,
    inspector: principal,
    inspection-type: (string-ascii 100),
    findings: (string-ascii 500),
    passed: bool,
    severity-score: uint,
    recommendations: (string-ascii 500),
    conducted-at: uint,
    next-inspection-due: uint
  }
)

;; Property maintenance history lookup
(define-map property-jobs
  { property-id: uint, job-index: uint }
  { job-id: uint }
)

(define-map property-job-counts
  { property-id: uint }
  { count: uint }
)

;; Property inspection history lookup
(define-map property-inspections
  { property-id: uint, inspection-index: uint }
  { inspection-id: uint }
)

(define-map property-inspection-counts
  { property-id: uint }
  { count: uint }
)

;; Worker job history
(define-map worker-jobs
  { worker-id: uint, job-index: uint }
  { job-id: uint }
)

(define-map worker-job-counts
  { worker-id: uint }
  { count: uint }
)

;; Public Functions

;; Register a new property
(define-public (register-property 
    (address (string-ascii 200))
    (property-type (string-ascii 50))
    (square-footage uint)
    (year-built uint))
  (let
    (
      (new-property-id (+ (var-get property-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> (len address) u0) err-invalid-input)
    (asserts! (> (len property-type) u0) err-invalid-input)
    (asserts! (> square-footage u0) err-invalid-input)
    
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        address: address,
        property-type: property-type,
        square-footage: square-footage,
        year-built: year-built,
        status: status-active,
        registered-at: current-block,
        last-inspection: u0
      }
    )
    
    (map-set property-job-counts { property-id: new-property-id } { count: u0 })
    (map-set property-inspection-counts { property-id: new-property-id } { count: u0 })
    (var-set property-counter new-property-id)
    (ok new-property-id)
  )
)

;; Register a maintenance worker
(define-public (register-worker
    (name (string-ascii 100))
    (specialty (string-ascii 100)))
  (let
    (
      (new-worker-id (+ (var-get worker-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (is-none (map-get? worker-addresses { worker-address: tx-sender })) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len specialty) u0) err-invalid-input)
    
    (map-set workers
      { worker-id: new-worker-id }
      {
        worker-address: tx-sender,
        name: name,
        specialty: specialty,
        verified: false,
        rating: u0,
        jobs-completed: u0,
        registered-at: current-block
      }
    )
    
    (map-set worker-addresses { worker-address: tx-sender } { worker-id: new-worker-id })
    (map-set worker-job-counts { worker-id: new-worker-id } { count: u0 })
    (var-set worker-counter new-worker-id)
    (ok new-worker-id)
  )
)

;; Verify a worker (only contract owner)
(define-public (verify-worker (worker-id uint))
  (let
    (
      (worker-data (unwrap! (map-get? workers { worker-id: worker-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set workers
      { worker-id: worker-id }
      (merge worker-data { verified: true })
    )
    (ok true)
  )
)

;; Create a maintenance job
(define-public (create-maintenance-job
    (property-id uint)
    (worker-id uint)
    (title (string-ascii 200))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (priority uint)
    (estimated-cost uint))
  (let
    (
      (new-job-id (+ (var-get job-counter) u1))
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-invalid-property))
      (worker-data (unwrap! (map-get? workers { worker-id: worker-id }) err-not-found))
      (current-block stacks-block-height)
      (job-count-data (default-to { count: u0 } (map-get? property-job-counts { property-id: property-id })))
      (worker-job-count-data (default-to { count: u0 } (map-get? worker-job-counts { worker-id: worker-id })))
    )
    (asserts! (is-eq tx-sender (get owner property-data)) err-unauthorized)
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (or (is-eq priority priority-low)
                  (or (is-eq priority priority-medium)
                      (or (is-eq priority priority-high)
                          (is-eq priority priority-urgent)))) err-invalid-input)
    
    (map-set maintenance-jobs
      { job-id: new-job-id }
      {
        property-id: property-id,
        worker-id: worker-id,
        title: title,
        description: description,
        category: category,
        priority: priority,
        status: job-status-pending,
        estimated-cost: estimated-cost,
        actual-cost: u0,
        created-at: current-block,
        started-at: u0,
        completed-at: u0,
        verified-by: none,
        verification-notes: none
      }
    )
    
    (map-set property-jobs
      { property-id: property-id, job-index: (get count job-count-data) }
      { job-id: new-job-id }
    )
    (map-set property-job-counts
      { property-id: property-id }
      { count: (+ (get count job-count-data) u1) }
    )
    
    (map-set worker-jobs
      { worker-id: worker-id, job-index: (get count worker-job-count-data) }
      { job-id: new-job-id }
    )
    (map-set worker-job-counts
      { worker-id: worker-id }
      { count: (+ (get count worker-job-count-data) u1) }
    )
    
    (var-set job-counter new-job-id)
    (ok new-job-id)
  )
)

;; Start a maintenance job
(define-public (start-job (job-id uint))
  (let
    (
      (job-data (unwrap! (map-get? maintenance-jobs { job-id: job-id }) err-not-found))
      (worker-data (unwrap! (map-get? workers { worker-id: (get worker-id job-data) }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get worker-address worker-data)) err-unauthorized)
    (asserts! (is-eq (get status job-data) job-status-pending) err-invalid-status)
    
    (map-set maintenance-jobs
      { job-id: job-id }
      (merge job-data {
        status: job-status-in-progress,
        started-at: current-block
      })
    )
    (ok true)
  )
)

;; Complete a maintenance job
(define-public (complete-job (job-id uint) (actual-cost uint))
  (let
    (
      (job-data (unwrap! (map-get? maintenance-jobs { job-id: job-id }) err-not-found))
      (worker-data (unwrap! (map-get? workers { worker-id: (get worker-id job-data) }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get worker-address worker-data)) err-unauthorized)
    (asserts! (is-eq (get status job-data) job-status-in-progress) err-invalid-status)
    
    (map-set maintenance-jobs
      { job-id: job-id }
      (merge job-data {
        status: job-status-completed,
        actual-cost: actual-cost,
        completed-at: current-block
      })
    )
    
    (map-set workers
      { worker-id: (get worker-id job-data) }
      (merge worker-data {
        jobs-completed: (+ (get jobs-completed worker-data) u1)
      })
    )
    (ok true)
  )
)

;; Verify a completed job (by property owner)
(define-public (verify-job (job-id uint) (verification-notes (string-ascii 500)))
  (let
    (
      (job-data (unwrap! (map-get? maintenance-jobs { job-id: job-id }) err-not-found))
      (property-data (unwrap! (map-get? properties { property-id: (get property-id job-data) }) err-invalid-property))
    )
    (asserts! (is-eq tx-sender (get owner property-data)) err-unauthorized)
    (asserts! (is-eq (get status job-data) job-status-completed) err-invalid-status)
    
    (map-set maintenance-jobs
      { job-id: job-id }
      (merge job-data {
        status: job-status-verified,
        verified-by: (some tx-sender),
        verification-notes: (some verification-notes)
      })
    )
    (ok true)
  )
)

;; Cancel a job
(define-public (cancel-job (job-id uint))
  (let
    (
      (job-data (unwrap! (map-get? maintenance-jobs { job-id: job-id }) err-not-found))
      (property-data (unwrap! (map-get? properties { property-id: (get property-id job-data) }) err-invalid-property))
    )
    (asserts! (is-eq tx-sender (get owner property-data)) err-unauthorized)
    (asserts! (not (is-eq (get status job-data) job-status-verified)) err-already-completed)
    
    (map-set maintenance-jobs
      { job-id: job-id }
      (merge job-data { status: job-status-cancelled })
    )
    (ok true)
  )
)

;; Record an inspection
(define-public (record-inspection
    (property-id uint)
    (inspection-type (string-ascii 100))
    (findings (string-ascii 500))
    (passed bool)
    (severity-score uint)
    (recommendations (string-ascii 500))
    (next-inspection-due uint))
  (let
    (
      (new-inspection-id (+ (var-get inspection-counter) u1))
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-invalid-property))
      (current-block stacks-block-height)
      (inspection-count-data (default-to { count: u0 } (map-get? property-inspection-counts { property-id: property-id })))
    )
    (asserts! (> (len inspection-type) u0) err-invalid-input)
    (asserts! (<= severity-score u10) err-invalid-input)
    
    (map-set inspections
      { inspection-id: new-inspection-id }
      {
        property-id: property-id,
        inspector: tx-sender,
        inspection-type: inspection-type,
        findings: findings,
        passed: passed,
        severity-score: severity-score,
        recommendations: recommendations,
        conducted-at: current-block,
        next-inspection-due: next-inspection-due
      }
    )
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { last-inspection: current-block })
    )
    
    (map-set property-inspections
      { property-id: property-id, inspection-index: (get count inspection-count-data) }
      { inspection-id: new-inspection-id }
    )
    (map-set property-inspection-counts
      { property-id: property-id }
      { count: (+ (get count inspection-count-data) u1) }
    )
    
    (var-set inspection-counter new-inspection-id)
    (ok new-inspection-id)
  )
)

;; Update property status
(define-public (update-property-status (property-id uint) (new-status uint))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-invalid-property))
    )
    (asserts! (is-eq tx-sender (get owner property-data)) err-unauthorized)
    (asserts! (or (is-eq new-status status-active)
                  (or (is-eq new-status status-inactive)
                      (is-eq new-status status-under-maintenance))) err-invalid-status)
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { status: new-status })
    )
    (ok true)
  )
)

;; Update worker rating
(define-public (update-worker-rating (worker-id uint) (new-rating uint))
  (let
    (
      (worker-data (unwrap! (map-get? workers { worker-id: worker-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rating u100) err-invalid-input)
    
    (map-set workers
      { worker-id: worker-id }
      (merge worker-data { rating: new-rating })
    )
    (ok true)
  )
)

;; Transfer property ownership
(define-public (transfer-property (property-id uint) (new-owner principal))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-invalid-property))
    )
    (asserts! (is-eq tx-sender (get owner property-data)) err-unauthorized)
    
    (map-set properties
      { property-id: property-id }
      (merge property-data { owner: new-owner })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get property details
(define-read-only (get-property (property-id uint))
  (ok (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
)

;; Get worker details
(define-read-only (get-worker (worker-id uint))
  (ok (unwrap! (map-get? workers { worker-id: worker-id }) err-not-found))
)

;; Get worker by address
(define-read-only (get-worker-by-address (worker-address principal))
  (let
    (
      (worker-id-data (unwrap! (map-get? worker-addresses { worker-address: worker-address }) err-not-found))
    )
    (ok (unwrap! (map-get? workers { worker-id: (get worker-id worker-id-data) }) err-not-found))
  )
)

;; Get maintenance job details
(define-read-only (get-job (job-id uint))
  (ok (unwrap! (map-get? maintenance-jobs { job-id: job-id }) err-not-found))
)

;; Get inspection details
(define-read-only (get-inspection (inspection-id uint))
  (ok (unwrap! (map-get? inspections { inspection-id: inspection-id }) err-not-found))
)

;; Get property job by index
(define-read-only (get-property-job (property-id uint) (job-index uint))
  (let
    (
      (job-id-data (unwrap! (map-get? property-jobs { property-id: property-id, job-index: job-index }) err-not-found))
    )
    (ok (unwrap! (map-get? maintenance-jobs { job-id: (get job-id job-id-data) }) err-not-found))
  )
)

;; Get property inspection by index
(define-read-only (get-property-inspection (property-id uint) (inspection-index uint))
  (let
    (
      (inspection-id-data (unwrap! (map-get? property-inspections { property-id: property-id, inspection-index: inspection-index }) err-not-found))
    )
    (ok (unwrap! (map-get? inspections { inspection-id: (get inspection-id inspection-id-data) }) err-not-found))
  )
)

;; Get worker job by index
(define-read-only (get-worker-job (worker-id uint) (job-index uint))
  (let
    (
      (job-id-data (unwrap! (map-get? worker-jobs { worker-id: worker-id, job-index: job-index }) err-not-found))
    )
    (ok (unwrap! (map-get? maintenance-jobs { job-id: (get job-id job-id-data) }) err-not-found))
  )
)

;; Get total property count
(define-read-only (get-property-count)
  (ok (var-get property-counter))
)

;; Get total worker count
(define-read-only (get-worker-count)
  (ok (var-get worker-counter))
)

;; Get total job count
(define-read-only (get-job-count)
  (ok (var-get job-counter))
)

;; Get total inspection count
(define-read-only (get-inspection-count)
  (ok (var-get inspection-counter))
)

;; Get property job count
(define-read-only (get-property-job-count (property-id uint))
  (ok (get count (default-to { count: u0 } (map-get? property-job-counts { property-id: property-id }))))
)

;; Get property inspection count
(define-read-only (get-property-inspection-count (property-id uint))
  (ok (get count (default-to { count: u0 } (map-get? property-inspection-counts { property-id: property-id }))))
)

;; Get worker job count
(define-read-only (get-worker-job-count (worker-id uint))
  (ok (get count (default-to { count: u0 } (map-get? worker-job-counts { worker-id: worker-id }))))
)

;; title: fixnet-ledger
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

