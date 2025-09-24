;; Network Congestion Oracle Contract
;; Monitors blockchain network congestion and transaction throughput for insurance triggers

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-CONGESTION-LEVEL (err u101))
(define-constant ERR-INVALID-THRESHOLD (err u102))
(define-constant ERR-DATA-NOT-FOUND (err u103))
(define-constant ERR-INVALID-BLOCK-HEIGHT (err u104))
(define-constant ERR-THRESHOLD-ALREADY-SET (err u105))
(define-constant ERR-INVALID-THROUGHPUT (err u106))
(define-constant ERR-ORACLE-PAUSED (err u107))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-CONGESTION-LEVEL u100)
(define-constant MIN-CONGESTION-LEVEL u0)
(define-constant MAX-THROUGHPUT u10000)
(define-constant CONGESTION-HISTORY-LIMIT u100)

;; Data variables
(define-data-var oracle-paused bool false)
(define-data-var current-congestion-level uint u0)
(define-data-var current-throughput uint u0)
(define-data-var last-update-height uint u0)
(define-data-var authorized-updaters (list 10 principal) (list CONTRACT-OWNER))
(define-data-var congestion-threshold uint u75)
(define-data-var throughput-threshold uint u500)
(define-data-var total-data-points uint u0)

;; Data maps
(define-map congestion-history
  uint
  {
    congestion-level: uint,
    throughput: uint,
    block-height: uint,
    timestamp: uint
  }
)

(define-map network-metrics
  uint
  {
    avg-confirmation-time: uint,
    pending-transactions: uint,
    network-capacity: uint,
    congestion-score: uint
  }
)

(define-map congestion-alerts
  uint
  {
    alert-level: uint,
    triggered-at: uint,
    alert-type: (string-ascii 50),
    resolved: bool
  }
)

;; Private functions
(define-private (is-authorized (caller principal))
  (or (is-eq caller CONTRACT-OWNER)
      (is-some (index-of (var-get authorized-updaters) caller))
  )
)

(define-private (calculate-congestion-score (confirmation-time uint) (pending-txs uint) (capacity uint))
  (let (
    (time-factor (if (> confirmation-time u10) (- confirmation-time u10) u0))
    (pending-factor (/ (* pending-txs u100) capacity))
    (base-score (+ time-factor pending-factor))
  )
    (if (> base-score MAX-CONGESTION-LEVEL) MAX-CONGESTION-LEVEL base-score)
  )
)

(define-private (store-congestion-data (level uint) (throughput uint))
  (let (
    (current-height stacks-block-height)
    (current-time current-height) ;; Use block height as timestamp
    (data-point (var-get total-data-points))
  )
    (map-set congestion-history data-point
      {
        congestion-level: level,
        throughput: throughput,
        block-height: current-height,
        timestamp: current-time
      }
    )
    (var-set total-data-points (+ data-point u1))
    (ok true)
  )
)

(define-private (check-congestion-threshold (level uint))
  (>= level (var-get congestion-threshold))
)

(define-private (check-throughput-threshold (throughput uint))
  (<= throughput (var-get throughput-threshold))
)

(define-private (trigger-congestion-alert (level uint) (alert-type (string-ascii 50)))
  (let (
    (alert-id (var-get total-data-points))
    (current-height stacks-block-height)
  )
    (map-set congestion-alerts alert-id
      {
        alert-level: level,
        triggered-at: current-height,
        alert-type: alert-type,
        resolved: false
      }
    )
    (ok alert-id)
  )
)

;; Read-only functions
(define-read-only (get-current-congestion-level)
  (ok (var-get current-congestion-level))
)

(define-read-only (get-current-throughput)
  (ok (var-get current-throughput))
)

(define-read-only (get-congestion-threshold)
  (ok (var-get congestion-threshold))
)

(define-read-only (get-throughput-threshold)
  (ok (var-get throughput-threshold))
)

(define-read-only (is-oracle-paused)
  (ok (var-get oracle-paused))
)

(define-read-only (get-congestion-history (data-point uint))
  (ok (map-get? congestion-history data-point))
)

(define-read-only (get-network-metrics (metric-id uint))
  (ok (map-get? network-metrics metric-id))
)

(define-read-only (get-congestion-alert (alert-id uint))
  (ok (map-get? congestion-alerts alert-id))
)

(define-read-only (get-last-update-height)
  (ok (var-get last-update-height))
)

(define-read-only (get-total-data-points)
  (ok (var-get total-data-points))
)

(define-read-only (is-congestion-critical)
  (let (
    (current-level (var-get current-congestion-level))
    (threshold (var-get congestion-threshold))
  )
    (ok (>= current-level threshold))
  )
)

(define-read-only (get-network-status)
  (let (
    (congestion (var-get current-congestion-level))
    (throughput (var-get current-throughput))
    (is-critical (>= congestion (var-get congestion-threshold)))
  )
    (ok {
      congestion-level: congestion,
      throughput: throughput,
      is-critical: is-critical,
      last-updated: (var-get last-update-height)
    })
  )
)

;; Public functions
(define-public (update-congestion-data (congestion-level uint) (throughput uint))
  (begin
    (asserts! (not (var-get oracle-paused)) ERR-ORACLE-PAUSED)
    (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED)
    (asserts! (and (>= congestion-level MIN-CONGESTION-LEVEL)
                   (<= congestion-level MAX-CONGESTION-LEVEL)) ERR-INVALID-CONGESTION-LEVEL)
    (asserts! (<= throughput MAX-THROUGHPUT) ERR-INVALID-THROUGHPUT)
    
    ;; Update current values
    (var-set current-congestion-level congestion-level)
    (var-set current-throughput throughput)
    (var-set last-update-height stacks-block-height)
    
    ;; Store historical data
    (unwrap! (store-congestion-data congestion-level throughput) ERR-DATA-NOT-FOUND)
    
    ;; Check for alerts
    (if (check-congestion-threshold congestion-level)
      (begin 
        (unwrap! (trigger-congestion-alert congestion-level "HIGH_CONGESTION") ERR-DATA-NOT-FOUND)
        true
      )
      true
    )
    
    (if (check-throughput-threshold throughput)
      (begin 
        (unwrap! (trigger-congestion-alert congestion-level "LOW_THROUGHPUT") ERR-DATA-NOT-FOUND)
        true
      )
      true
    )
    
    (ok true)
  )
)

(define-public (update-network-metrics (metric-id uint) (confirmation-time uint) (pending-txs uint) (capacity uint))
  (begin
    (asserts! (not (var-get oracle-paused)) ERR-ORACLE-PAUSED)
    (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED)
    
    (let (
      (congestion-score (calculate-congestion-score confirmation-time pending-txs capacity))
    )
      (map-set network-metrics metric-id
        {
          avg-confirmation-time: confirmation-time,
          pending-transactions: pending-txs,
          network-capacity: capacity,
          congestion-score: congestion-score
        }
      )
      
      ;; Update current congestion level based on calculated score
      (var-set current-congestion-level congestion-score)
      (var-set last-update-height stacks-block-height)
      
      (ok true)
    )
  )
)

(define-public (set-congestion-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= new-threshold MIN-CONGESTION-LEVEL)
                   (<= new-threshold MAX-CONGESTION-LEVEL)) ERR-INVALID-THRESHOLD)
    
    (var-set congestion-threshold new-threshold)
    (ok true)
  )
)

(define-public (set-throughput-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= new-threshold MAX-THROUGHPUT) ERR-INVALID-THRESHOLD)
    
    (var-set throughput-threshold new-threshold)
    (ok true)
  )
)

(define-public (add-authorized-updater (new-updater principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (let (
      (current-list (var-get authorized-updaters))
    )
      (var-set authorized-updaters (unwrap! (as-max-len? (append current-list new-updater) u10) ERR-UNAUTHORIZED))
      (ok true)
    )
  )
)

(define-public (pause-oracle)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set oracle-paused true)
    (ok true)
  )
)

(define-public (unpause-oracle)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set oracle-paused false)
    (ok true)
  )
)

(define-public (resolve-alert (alert-id uint))
  (begin
    (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED)
    
    (let (
      (alert (unwrap! (map-get? congestion-alerts alert-id) ERR-DATA-NOT-FOUND))
    )
      (map-set congestion-alerts alert-id
        (merge alert { resolved: true })
      )
      (ok true)
    )
  )
)
