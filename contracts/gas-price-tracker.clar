;; Gas Price Tracker Contract
;; Tracks gas price fluctuations and transaction cost analysis for insurance triggers

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-INVALID-PRICE (err u201))
(define-constant ERR-PRICE-DATA-NOT-FOUND (err u202))
(define-constant ERR-INVALID-VOLATILITY (err u203))
(define-constant ERR-TRACKER-PAUSED (err u204))
(define-constant ERR-INSUFFICIENT-DATA (err u205))
(define-constant ERR-INVALID-TIME-WINDOW (err u206))
(define-constant ERR-PRICE-ALERT-EXISTS (err u207))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-GAS-PRICE u1000000) ;; Maximum gas price in microSTX
(define-constant MIN-GAS-PRICE u1)
(define-constant PRICE-HISTORY-LIMIT u200)
(define-constant VOLATILITY-THRESHOLD u25) ;; 25% volatility threshold
(define-constant HIGH-PRICE-MULTIPLIER u3) ;; 3x normal price considered high

;; Data variables
(define-data-var tracker-paused bool false)
(define-data-var current-gas-price uint u1000)
(define-data-var base-gas-price uint u1000)
(define-data-var price-volatility uint u0)
(define-data-var last-price-update uint u0)
(define-data-var total-price-points uint u0)
(define-data-var authorized-price-feeders (list 10 principal) (list CONTRACT-OWNER))
(define-data-var high-price-threshold uint u3000)
(define-data-var price-spike-threshold uint u5000)

;; Data maps
(define-map gas-price-history
  uint
  {
    price: uint,
    block-height: uint,
    timestamp: uint,
    transaction-type: (string-ascii 20)
  }
)

(define-map price-statistics
  uint
  {
    avg-price: uint,
    min-price: uint,
    max-price: uint,
    volatility: uint,
    sample-size: uint
  }
)

(define-map transaction-costs
  { tx-type: (string-ascii 20), time-window: uint }
  {
    avg-cost: uint,
    peak-cost: uint,
    cost-samples: uint,
    last-updated: uint
  }
)

(define-map price-alerts
  uint
  {
    alert-type: (string-ascii 30),
    price-level: uint,
    triggered-at: uint,
    active: bool
  }
)

(define-map volatility-tracking
  uint
  {
    start-price: uint,
    end-price: uint,
    volatility-percentage: uint,
    time-period: uint
  }
)

;; Private functions
(define-private (is-authorized-feeder (caller principal))
  (or (is-eq caller CONTRACT-OWNER)
      (is-some (index-of (var-get authorized-price-feeders) caller))
  )
)

(define-private (calculate-volatility (current-price uint) (previous-price uint))
  (let (
    (price-diff (if (> current-price previous-price)
                    (- current-price previous-price)
                    (- previous-price current-price)))
    (volatility-percentage (/ (* price-diff u100) previous-price))
  )
    (if (> volatility-percentage u100) u100 volatility-percentage)
  )
)

(define-private (update-price-statistics (new-price uint))
  (let (
    (data-point (var-get total-price-points))
    (current-stats (default-to
      { avg-price: new-price, min-price: new-price, max-price: new-price, volatility: u0, sample-size: u1 }
      (map-get? price-statistics data-point)
    ))
    (sample-size (get sample-size current-stats))
    (current-avg (get avg-price current-stats))
    (new-avg (/ (+ (* current-avg sample-size) new-price) (+ sample-size u1)))
    (new-min (if (< new-price (get min-price current-stats)) new-price (get min-price current-stats)))
    (new-max (if (> new-price (get max-price current-stats)) new-price (get max-price current-stats)))
    (new-volatility (calculate-volatility new-price current-avg))
  )
    (map-set price-statistics data-point
      {
        avg-price: new-avg,
        min-price: new-min,
        max-price: new-max,
        volatility: new-volatility,
        sample-size: (+ sample-size u1)
      }
    )
    (ok true)
  )
)

(define-private (store-price-data (price uint) (tx-type (string-ascii 20)))
  (let (
    (current-height stacks-block-height)
    (current-time current-height) ;; Use block height as timestamp
    (price-point (var-get total-price-points))
  )
    (map-set gas-price-history price-point
      {
        price: price,
        block-height: current-height,
        timestamp: current-time,
        transaction-type: tx-type
      }
    )
    (var-set total-price-points (+ price-point u1))
    (ok true)
  )
)

(define-private (check-price-alerts (price uint))
  (let (
    (high-threshold (var-get high-price-threshold))
    (spike-threshold (var-get price-spike-threshold))
  )
    (if (>= price spike-threshold)
      (begin
        (unwrap-panic (trigger-price-alert "PRICE_SPIKE" price))
        true
      )
      (if (>= price high-threshold)
        (begin
          (unwrap-panic (trigger-price-alert "HIGH_PRICE" price))
          true
        )
        true
      )
    )
  )
)

(define-private (trigger-price-alert (alert-type (string-ascii 30)) (price uint))
  (let (
    (alert-id (var-get total-price-points))
    (current-height stacks-block-height)
  )
    (map-set price-alerts alert-id
      {
        alert-type: alert-type,
        price-level: price,
        triggered-at: current-height,
        active: true
      }
    )
    (ok alert-id)
  )
)

;; Read-only functions
(define-read-only (get-current-gas-price)
  (ok (var-get current-gas-price))
)

(define-read-only (get-base-gas-price)
  (ok (var-get base-gas-price))
)

(define-read-only (get-price-volatility)
  (ok (var-get price-volatility))
)

(define-read-only (get-high-price-threshold)
  (ok (var-get high-price-threshold))
)

(define-read-only (get-spike-threshold)
  (ok (var-get price-spike-threshold))
)

(define-read-only (is-tracker-paused)
  (ok (var-get tracker-paused))
)

(define-read-only (get-price-history (price-point uint))
  (ok (map-get? gas-price-history price-point))
)

(define-read-only (get-price-statistics (stat-id uint))
  (ok (map-get? price-statistics stat-id))
)

(define-read-only (get-transaction-costs (tx-type (string-ascii 20)) (time-window uint))
  (ok (map-get? transaction-costs { tx-type: tx-type, time-window: time-window }))
)

(define-read-only (get-price-alert (alert-id uint))
  (ok (map-get? price-alerts alert-id))
)

(define-read-only (get-volatility-tracking (tracking-id uint))
  (ok (map-get? volatility-tracking tracking-id))
)

(define-read-only (get-total-price-points)
  (ok (var-get total-price-points))
)

(define-read-only (is-price-spike (current-price uint))
  (let (
    (base-price (var-get base-gas-price))
    (spike-multiplier HIGH-PRICE-MULTIPLIER)
  )
    (ok (>= current-price (* base-price spike-multiplier)))
  )
)

(define-read-only (get-price-trend-analysis)
  (let (
    (current-price (var-get current-gas-price))
    (base-price (var-get base-gas-price))
    (volatility (var-get price-volatility))
    (is-high (>= current-price (var-get high-price-threshold)))
    (is-spike (>= current-price (var-get price-spike-threshold)))
  )
    (ok {
      current-price: current-price,
      base-price: base-price,
      volatility: volatility,
      is-high-price: is-high,
      is-price-spike: is-spike,
      price-ratio: (/ (* current-price u100) base-price)
    })
  )
)

;; Public functions
(define-public (update-gas-price (new-price uint) (tx-type (string-ascii 20)))
  (begin
    (asserts! (not (var-get tracker-paused)) ERR-TRACKER-PAUSED)
    (asserts! (is-authorized-feeder tx-sender) ERR-UNAUTHORIZED)
    (asserts! (and (>= new-price MIN-GAS-PRICE)
                   (<= new-price MAX-GAS-PRICE)) ERR-INVALID-PRICE)
    
    ;; Calculate volatility based on previous price
    (let (
      (previous-price (var-get current-gas-price))
      (new-volatility (calculate-volatility new-price previous-price))
    )
      ;; Update current values
      (var-set current-gas-price new-price)
      (var-set price-volatility new-volatility)
      (var-set last-price-update stacks-block-height)
      
      ;; Store historical data
      (unwrap! (store-price-data new-price tx-type) ERR-PRICE-DATA-NOT-FOUND)
      (unwrap! (update-price-statistics new-price) ERR-PRICE-DATA-NOT-FOUND)
      
      ;; Check for price alerts
      (check-price-alerts new-price)
      
      (ok true)
    )
  )
)

(define-public (update-transaction-costs (tx-type (string-ascii 20)) (time-window uint) (avg-cost uint) (peak-cost uint))
  (begin
    (asserts! (not (var-get tracker-paused)) ERR-TRACKER-PAUSED)
    (asserts! (is-authorized-feeder tx-sender) ERR-UNAUTHORIZED)
    (asserts! (and (> avg-cost u0) (>= peak-cost avg-cost)) ERR-INVALID-PRICE)
    
    (let (
      (existing-data (map-get? transaction-costs { tx-type: tx-type, time-window: time-window }))
      (default-cost-data { avg-cost: u0, peak-cost: u0, cost-samples: u0, last-updated: u0 })
      (cost-data (default-to default-cost-data existing-data))
      (current-samples (get cost-samples cost-data))
    )
      (map-set transaction-costs { tx-type: tx-type, time-window: time-window }
        {
          avg-cost: avg-cost,
          peak-cost: peak-cost,
          cost-samples: (+ current-samples u1),
          last-updated: stacks-block-height
        }
      )
      (ok true)
    )
  )
)

(define-public (set-base-gas-price (new-base-price uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= new-base-price MIN-GAS-PRICE)
                   (<= new-base-price MAX-GAS-PRICE)) ERR-INVALID-PRICE)
    
    (var-set base-gas-price new-base-price)
    ;; Recalculate thresholds based on new base price
    (var-set high-price-threshold (* new-base-price HIGH-PRICE-MULTIPLIER))
    (var-set price-spike-threshold (* new-base-price (* HIGH-PRICE-MULTIPLIER u2)))
    (ok true)
  )
)

(define-public (set-price-thresholds (high-threshold uint) (spike-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= high-threshold MIN-GAS-PRICE)
                   (>= spike-threshold high-threshold)) ERR-INVALID-PRICE)
    
    (var-set high-price-threshold high-threshold)
    (var-set price-spike-threshold spike-threshold)
    (ok true)
  )
)

(define-public (track-volatility-period (start-price uint) (end-price uint) (time-period uint))
  (begin
    (asserts! (is-authorized-feeder tx-sender) ERR-UNAUTHORIZED)
    (asserts! (and (> start-price u0) (> end-price u0) (> time-period u0)) ERR-INVALID-PRICE)
    
    (let (
      (volatility-percent (calculate-volatility end-price start-price))
      (tracking-id (var-get total-price-points))
    )
      (map-set volatility-tracking tracking-id
        {
          start-price: start-price,
          end-price: end-price,
          volatility-percentage: volatility-percent,
          time-period: time-period
        }
      )
      (ok tracking-id)
    )
  )
)

(define-public (add-authorized-feeder (new-feeder principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (let (
      (current-feeders (var-get authorized-price-feeders))
    )
      (var-set authorized-price-feeders (unwrap! (as-max-len? (append current-feeders new-feeder) u10) ERR-UNAUTHORIZED))
      (ok true)
    )
  )
)

(define-public (pause-tracker)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set tracker-paused true)
    (ok true)
  )
)

(define-public (unpause-tracker)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set tracker-paused false)
    (ok true)
  )
)

(define-public (resolve-price-alert (alert-id uint))
  (begin
    (asserts! (is-authorized-feeder tx-sender) ERR-UNAUTHORIZED)
    
    (let (
      (alert (unwrap! (map-get? price-alerts alert-id) ERR-PRICE-DATA-NOT-FOUND))
    )
      (map-set price-alerts alert-id
        (merge alert { active: false })
      )
      (ok true)
    )
  )
)
