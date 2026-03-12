;; Local Market Price Index Contract
;; A blockchain-based system for collecting and publishing verified local market price data

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-invalid-quantity (err u105))
(define-constant err-collector-disabled (err u106))
(define-constant err-invalid-market (err u107))
(define-constant err-invalid-good (err u108))
(define-constant err-submission-limit (err u109))
(define-constant err-invalid-location (err u110))

;; Data Variables
(define-data-var next-good-id uint u1)
(define-data-var next-market-id uint u1)
(define-data-var next-submission-id uint u1)
(define-data-var next-collector-id uint u1)
(define-data-var max-daily-submissions uint u10)
(define-data-var price-deviation-threshold uint u50)

;; Data Maps

;; Market Goods Registry
(define-map goods
  { good-id: uint }
  {
    name: (string-ascii 50),
    category: (string-ascii 30),
    unit: (string-ascii 20),
    active: bool,
    created-at: uint,
    created-by: principal
  }
)

;; Market Locations Registry
(define-map markets
  { market-id: uint }
  {
    name: (string-ascii 50),
    location: (string-ascii 100),
    region: (string-ascii 30),
    active: bool,
    registered-at: uint
  }
)

;; Data Collectors Registry
(define-map collectors
  { collector-address: principal }
  {
    collector-id: uint,
    name: (string-ascii 50),
    region: (string-ascii 30),
    verified: bool,
    active: bool,
    total-submissions: uint,
    reputation-score: uint,
    registered-at: uint
  }
)

;; Price Submissions
(define-map price-submissions
  { submission-id: uint }
  {
    good-id: uint,
    market-id: uint,
    collector: principal,
    price: uint,
    quantity: uint,
    timestamp: uint,
    block-height-record: uint,
    verified: bool,
    flagged: bool
  }
)

;; Daily Price Aggregates
(define-map daily-prices
  { good-id: uint, market-id: uint, date: uint }
  {
    total-price: uint,
    total-quantity: uint,
    submission-count: uint,
    average-price: uint,
    min-price: uint,
    max-price: uint,
    last-updated: uint
  }
)

;; Collector Daily Submission Count
(define-map collector-daily-submissions
  { collector: principal, date: uint }
  { count: uint }
)

;; Good Name Lookup
(define-map good-name-to-id
  { name: (string-ascii 50) }
  { good-id: uint }
)

;; Market Name Lookup
(define-map market-name-to-id
  { name: (string-ascii 50) }
  { market-id: uint }
)

;; Price History Tracking
(define-map price-history
  { good-id: uint, market-id: uint, timestamp: uint }
  { price: uint, submission-id: uint }
)

;; Read-Only Functions

;; Get good details by ID
(define-read-only (get-good (good-id uint))
  (map-get? goods { good-id: good-id })
)

;; Get market details by ID
(define-read-only (get-market (market-id uint))
  (map-get? markets { market-id: market-id })
)

;; Get collector details
(define-read-only (get-collector (collector-address principal))
  (map-get? collectors { collector-address: collector-address })
)

;; Get price submission details
(define-read-only (get-submission (submission-id uint))
  (map-get? price-submissions { submission-id: submission-id })
)

;; Get daily price aggregate
(define-read-only (get-daily-price (good-id uint) (market-id uint) (date uint))
  (map-get? daily-prices { good-id: good-id, market-id: market-id, date: date })
)

;; Get current average price for a good at a market
(define-read-only (get-current-price (good-id uint) (market-id uint))
  (let ((today (get-current-date)))
    (match (map-get? daily-prices { good-id: good-id, market-id: market-id, date: today })
      aggregate (ok (get average-price aggregate))
      (err err-not-found)
    )
  )
)

;; Get good ID by name
(define-read-only (get-good-id-by-name (name (string-ascii 50)))
  (map-get? good-name-to-id { name: name })
)

;; Get market ID by name
(define-read-only (get-market-id-by-name (name (string-ascii 50)))
  (map-get? market-name-to-id { name: name })
)

;; Check if collector is active and verified
(define-read-only (is-collector-active (collector-address principal))
  (match (map-get? collectors { collector-address: collector-address })
    collector-data (and (get active collector-data) (get verified collector-data))
    false
  )
)

;; Get collector daily submission count
(define-read-only (get-collector-submissions-today (collector-address principal))
  (let ((today (get-current-date)))
    (default-to 
      { count: u0 }
      (map-get? collector-daily-submissions { collector: collector-address, date: today })
    )
  )
)

;; Calculate current date (simplified as block height divided by 144 for daily blocks)
(define-read-only (get-current-date)
  (/ stacks-block-height u144)
)

;; Get price history entry
(define-read-only (get-price-history (good-id uint) (market-id uint) (timestamp uint))
  (map-get? price-history { good-id: good-id, market-id: market-id, timestamp: timestamp })
)

;; Check if price is within acceptable range (not an outlier)
(define-read-only (is-price-valid (good-id uint) (market-id uint) (new-price uint))
  (let (
    (today (get-current-date))
    (daily-data (map-get? daily-prices { good-id: good-id, market-id: market-id, date: today }))
  )
    (match daily-data
      aggregate
        (let (
          (avg (get average-price aggregate))
          (deviation (var-get price-deviation-threshold))
          (upper-bound (+ avg (/ (* avg deviation) u100)))
          (lower-bound (- avg (/ (* avg deviation) u100)))
        )
          (and (>= new-price lower-bound) (<= new-price upper-bound))
        )
      true
    )
  )
)

;; Get contract statistics
(define-read-only (get-stats)
  (ok {
    total-goods: (- (var-get next-good-id) u1),
    total-markets: (- (var-get next-market-id) u1),
    total-submissions: (- (var-get next-submission-id) u1),
    total-collectors: (- (var-get next-collector-id) u1)
  })
)

;; Public Functions

;; Register a new good in the system
(define-public (register-good (name (string-ascii 50)) (category (string-ascii 30)) (unit (string-ascii 20)))
  (let (
    (good-id (var-get next-good-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? good-name-to-id { name: name })) err-already-exists)
    
    (map-set goods
      { good-id: good-id }
      {
        name: name,
        category: category,
        unit: unit,
        active: true,
        created-at: stacks-block-height,
        created-by: tx-sender
      }
    )
    
    (map-set good-name-to-id { name: name } { good-id: good-id })
    (var-set next-good-id (+ good-id u1))
    (ok good-id)
  )
)

;; Register a new market location
(define-public (register-market (name (string-ascii 50)) (location (string-ascii 100)) (region (string-ascii 30)))
  (let (
    (market-id (var-get next-market-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? market-name-to-id { name: name })) err-already-exists)
    
    (map-set markets
      { market-id: market-id }
      {
        name: name,
        location: location,
        region: region,
        active: true,
        registered-at: stacks-block-height
      }
    )
    
    (map-set market-name-to-id { name: name } { market-id: market-id })
    (var-set next-market-id (+ market-id u1))
    (ok market-id)
  )
)

;; Register a new data collector
(define-public (register-collector (collector-address principal) (name (string-ascii 50)) (region (string-ascii 30)))
  (let (
    (collector-id (var-get next-collector-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? collectors { collector-address: collector-address })) err-already-exists)
    
    (map-set collectors
      { collector-address: collector-address }
      {
        collector-id: collector-id,
        name: name,
        region: region,
        verified: true,
        active: true,
        total-submissions: u0,
        reputation-score: u100,
        registered-at: stacks-block-height
      }
    )
    
    (var-set next-collector-id (+ collector-id u1))
    (ok collector-id)
  )
)

;; Submit a price report
(define-public (submit-price (good-id uint) (market-id uint) (price uint) (quantity uint))
  (let (
    (submission-id (var-get next-submission-id))
    (today (get-current-date))
    (collector-data (unwrap! (map-get? collectors { collector-address: tx-sender }) err-unauthorized))
    (daily-submission-data (get-collector-submissions-today tx-sender))
    (price-is-valid (is-price-valid good-id market-id price))
  )
    ;; Validate collector status
    (asserts! (get active collector-data) err-collector-disabled)
    (asserts! (get verified collector-data) err-unauthorized)
    
    ;; Check daily submission limit
    (asserts! (< (get count daily-submission-data) (var-get max-daily-submissions)) err-submission-limit)
    
    ;; Validate good and market exist
    (asserts! (is-some (map-get? goods { good-id: good-id })) err-invalid-good)
    (asserts! (is-some (map-get? markets { market-id: market-id })) err-invalid-market)
    
    ;; Validate price and quantity
    (asserts! (> price u0) err-invalid-price)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    ;; Create price submission
    (map-set price-submissions
      { submission-id: submission-id }
      {
        good-id: good-id,
        market-id: market-id,
        collector: tx-sender,
        price: price,
        quantity: quantity,
        timestamp: stacks-block-height,
        block-height-record: stacks-block-height,
        verified: true,
        flagged: (not price-is-valid)
      }
    )
    
    ;; Update price history
    (map-set price-history
      { good-id: good-id, market-id: market-id, timestamp: stacks-block-height }
      { price: price, submission-id: submission-id }
    )
    
    ;; Update daily submissions count
    (map-set collector-daily-submissions
      { collector: tx-sender, date: today }
      { count: (+ (get count daily-submission-data) u1) }
    )
    
    ;; Update collector statistics
    (map-set collectors
      { collector-address: tx-sender }
      (merge collector-data { total-submissions: (+ (get total-submissions collector-data) u1) })
    )
    
    ;; Update daily price aggregate and complete submission
    (begin
      (update-daily-aggregate good-id market-id today price quantity)
      (var-set next-submission-id (+ submission-id u1))
      (ok submission-id)
    )
  )
)

;; Update daily price aggregate
(define-private (update-daily-aggregate (good-id uint) (market-id uint) (date uint) (price uint) (quantity uint))
  (let (
    (existing-aggregate (map-get? daily-prices { good-id: good-id, market-id: market-id, date: date }))
  )
    (match existing-aggregate
      aggregate
        (let (
          (new-total-price (+ (get total-price aggregate) (* price quantity)))
          (new-total-quantity (+ (get total-quantity aggregate) quantity))
          (new-submission-count (+ (get submission-count aggregate) u1))
          (new-average (/ new-total-price new-total-quantity))
          (new-min (if (< price (get min-price aggregate)) price (get min-price aggregate)))
          (new-max (if (> price (get max-price aggregate)) price (get max-price aggregate)))
        )
          (map-set daily-prices
            { good-id: good-id, market-id: market-id, date: date }
            {
              total-price: new-total-price,
              total-quantity: new-total-quantity,
              submission-count: new-submission-count,
              average-price: new-average,
              min-price: new-min,
              max-price: new-max,
              last-updated: stacks-block-height
            }
          )
          true
        )
      (map-set daily-prices
        { good-id: good-id, market-id: market-id, date: date }
        {
          total-price: (* price quantity),
          total-quantity: quantity,
          submission-count: u1,
          average-price: price,
          min-price: price,
          max-price: price,
          last-updated: stacks-block-height
        }
      )
    )
  )
)

;; Update collector status
(define-public (update-collector-status (collector-address principal) (active bool))
  (let (
    (collector-data (unwrap! (map-get? collectors { collector-address: collector-address }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set collectors
      { collector-address: collector-address }
      (merge collector-data { active: active })
    )
    (ok true)
  )
)

;; Update collector verification status
(define-public (update-collector-verification (collector-address principal) (verified bool))
  (let (
    (collector-data (unwrap! (map-get? collectors { collector-address: collector-address }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set collectors
      { collector-address: collector-address }
      (merge collector-data { verified: verified })
    )
    (ok true)
  )
)

;; Update collector reputation score
(define-public (update-collector-reputation (collector-address principal) (reputation-score uint))
  (let (
    (collector-data (unwrap! (map-get? collectors { collector-address: collector-address }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set collectors
      { collector-address: collector-address }
      (merge collector-data { reputation-score: reputation-score })
    )
    (ok true)
  )
)

;; Flag a submission for review
(define-public (flag-submission (submission-id uint))
  (let (
    (submission-data (unwrap! (map-get? price-submissions { submission-id: submission-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set price-submissions
      { submission-id: submission-id }
      (merge submission-data { flagged: true })
    )
    (ok true)
  )
)

;; Update good status
(define-public (update-good-status (good-id uint) (active bool))
  (let (
    (good-data (unwrap! (map-get? goods { good-id: good-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set goods
      { good-id: good-id }
      (merge good-data { active: active })
    )
    (ok true)
  )
)

;; Update market status
(define-public (update-market-status (market-id uint) (active bool))
  (let (
    (market-data (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set markets
      { market-id: market-id }
      (merge market-data { active: active })
    )
    (ok true)
  )
)

;; Update max daily submissions limit
(define-public (set-max-daily-submissions (new-limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set max-daily-submissions new-limit)
    (ok true)
  )
)

;; Update price deviation threshold
(define-public (set-price-deviation-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set price-deviation-threshold new-threshold)
    (ok true)
  )
)

;; title: price-index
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

