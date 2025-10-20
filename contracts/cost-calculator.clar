;; Cost Calculator Contract
;; Estimate total project cost with current material prices

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-INVALID-PRICE (err u201))
(define-constant ERR-MATERIAL-NOT-FOUND (err u202))
(define-constant ERR-CALCULATION-ERROR (err u203))
(define-constant ERR-INVALID-LABOR-RATE (err u204))
(define-constant ERR-COST-ESTIMATION-FAILED (err u205))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Constants
(define-constant PRECISION u10000) ;; For decimal calculations
(define-constant MAX-MATERIALS-PER-PROJECT u20)

;; Data structures
(define-map material-prices
  { material-type: (string-ascii 50), unit: (string-ascii 20) }
  {
    price-per-unit: uint,
    currency: (string-ascii 10),
    last-updated: uint,
    updated-by: principal,
    supplier: (string-ascii 100)
  }
)


(define-map labor-rates
  { skill-level: (string-ascii 30), region: (string-ascii 50) }
  {
    hourly-rate: uint,
    currency: (string-ascii 10),
    last-updated: uint,
    updated-by: principal
  }
)

(define-map cost-estimates
  { estimate-id: uint }
  {
    requester: principal,
    project-type: (string-ascii 50),
    total-material-cost: uint,
    total-labor-cost: uint,
    total-project-cost: uint,
    estimated-hours: uint,
    materials-count: uint,
    currency: (string-ascii 10),
    calculation-timestamp: uint,
    valid-until: uint
  }
)

(define-map project-materials
  { estimate-id: uint, material-index: uint }
  {
    material-type: (string-ascii 50),
    quantity-needed: uint,
    unit: (string-ascii 20),
    unit-price: uint,
    total-cost: uint
  }
)

;; Data variables
(define-data-var next-estimate-id uint u1)
(define-data-var total-estimates uint u0)
(define-data-var default-currency (string-ascii 10) "USD")

;; Initialize default material prices
(map-set material-prices
  { material-type: "lumber", unit: "board-foot" }
  {
    price-per-unit: u450,
    currency: "USD",
    last-updated: stacks-block-height,
    updated-by: CONTRACT-OWNER,
    supplier: "Local Hardware Store"
  }
)

(map-set material-prices
  { material-type: "paint", unit: "gallon" }
  {
    price-per-unit: u3500,
    currency: "USD",
    last-updated: stacks-block-height,
    updated-by: CONTRACT-OWNER,
    supplier: "Paint Supply Co"
  }
)

(map-set material-prices
  { material-type: "flooring", unit: "sq-ft" }
  {
    price-per-unit: u250,
    currency: "USD",
    last-updated: stacks-block-height,
    updated-by: CONTRACT-OWNER,
    supplier: "Flooring Depot"
  }
)

(map-set material-prices
  { material-type: "concrete", unit: "cubic-yard" }
  {
    price-per-unit: u11000,
    currency: "USD",
    last-updated: stacks-block-height,
    updated-by: CONTRACT-OWNER,
    supplier: "Concrete Plus"
  }
)

;; Initialize labor rates
(map-set labor-rates
  { skill-level: "general", region: "national" }
  {
    hourly-rate: u2500,
    currency: "USD",
    last-updated: stacks-block-height,
    updated-by: CONTRACT-OWNER
  }
)

(map-set labor-rates
  { skill-level: "skilled", region: "national" }
  {
    hourly-rate: u4500,
    currency: "USD",
    last-updated: stacks-block-height,
    updated-by: CONTRACT-OWNER
  }
)

(map-set labor-rates
  { skill-level: "expert", region: "national" }
  {
    hourly-rate: u7500,
    currency: "USD",
    last-updated: stacks-block-height,
    updated-by: CONTRACT-OWNER
  }
)

;; Private helper functions
(define-private (calculate-material-cost (quantity uint) (unit-price uint))
  (* quantity unit-price)
)

(define-private (calculate-labor-cost (hours uint) (hourly-rate uint))
  (* hours hourly-rate)
)


(define-private (estimate-labor-hours (project-type (string-ascii 50)) (area uint))
  (if (is-eq project-type "painting")
      (/ area u200) ;; 200 sq ft per hour
      (if (is-eq project-type "flooring")
          (/ area u100) ;; 100 sq ft per hour
          (if (is-eq project-type "fencing")
              (/ area u50) ;; 50 linear ft per hour
              (/ area u150) ;; default
          )
      )
  )
)

;; Public functions
(define-public (calculate-total-cost
  (project-type (string-ascii 50))
  (materials-list (list 10 { material-type: (string-ascii 50), quantity: uint, unit: (string-ascii 20) }))
  (estimated-area uint)
  (skill-level (string-ascii 30))
  (region (string-ascii 50))
)
  (let (
    (estimate-id (var-get next-estimate-id))
    (labor-info (unwrap! (map-get? labor-rates { skill-level: skill-level, region: region }) ERR-INVALID-LABOR-RATE))
    (hourly-rate (get hourly-rate labor-info))
    (estimated-hours (estimate-labor-hours project-type estimated-area))
    (total-labor-cost (calculate-labor-cost estimated-hours hourly-rate))
  )
    (let (
      (material-costs (fold calculate-material-costs-fold materials-list { total: u0, index: u0, estimate-id: estimate-id }))
      (total-material-cost (get total material-costs))
      (total-project-cost (+ total-material-cost total-labor-cost))
      (materials-count (len materials-list))
    )
      ;; Store the cost estimate
      (map-set cost-estimates
        { estimate-id: estimate-id }
        {
          requester: tx-sender,
          project-type: project-type,
          total-material-cost: total-material-cost,
          total-labor-cost: total-labor-cost,
          total-project-cost: total-project-cost,
          estimated-hours: estimated-hours,
          materials-count: materials-count,
          currency: (var-get default-currency),
          calculation-timestamp: stacks-block-height,
          valid-until: (+ stacks-block-height u1440) ;; Valid for ~10 days
        }
      )
      
      ;; Update counters
      (var-set next-estimate-id (+ estimate-id u1))
      (var-set total-estimates (+ (var-get total-estimates) u1))
      
      (ok {
        estimate-id: estimate-id,
        total-material-cost: total-material-cost,
        total-labor-cost: total-labor-cost,
        total-project-cost: total-project-cost,
        estimated-hours: estimated-hours,
        hourly-rate: hourly-rate,
        materials-count: materials-count
      })
    )
  )
)

(define-private (calculate-material-costs-fold 
  (material { material-type: (string-ascii 50), quantity: uint, unit: (string-ascii 20) })
  (accumulator { total: uint, index: uint, estimate-id: uint })
)
  (let (
    (material-type (get material-type material))
    (quantity (get quantity material))
    (unit (get unit material))
    (price-info (map-get? material-prices { material-type: material-type, unit: unit }))
    (unit-price (match price-info
                  info (get price-per-unit info)
                  u0))
    (material-cost (calculate-material-cost quantity unit-price))
    (current-index (get index accumulator))
  )
    ;; Store individual material cost
    (map-set project-materials
      { estimate-id: (get estimate-id accumulator), material-index: current-index }
      {
        material-type: material-type,
        quantity-needed: quantity,
        unit: unit,
        unit-price: unit-price,
        total-cost: material-cost
      }
    )
    
    {
      total: (+ (get total accumulator) material-cost),
      index: (+ current-index u1),
      estimate-id: (get estimate-id accumulator)
    }
  )
)

(define-public (update-material-price
  (material-type (string-ascii 50))
  (unit (string-ascii 20))
  (new-price uint)
  (supplier (string-ascii 100))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> new-price u0) ERR-INVALID-PRICE)
    
    ;; Update material price
    (map-set material-prices
      { material-type: material-type, unit: unit }
      {
        price-per-unit: new-price,
        currency: (var-get default-currency),
        last-updated: stacks-block-height,
        updated-by: tx-sender,
        supplier: supplier
      }
    )
    (ok true)
  )
)

(define-public (update-labor-rate
  (skill-level (string-ascii 30))
  (region (string-ascii 50))
  (new-rate uint)
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> new-rate u0) ERR-INVALID-LABOR-RATE)
    
    (map-set labor-rates
      { skill-level: skill-level, region: region }
      {
        hourly-rate: new-rate,
        currency: (var-get default-currency),
        last-updated: stacks-block-height,
        updated-by: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (set-default-currency (new-currency (string-ascii 10)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set default-currency new-currency)
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-cost-breakdown (estimate-id uint))
  (map-get? cost-estimates { estimate-id: estimate-id })
)

(define-read-only (get-material-price (material-type (string-ascii 50)) (unit (string-ascii 20)))
  (map-get? material-prices { material-type: material-type, unit: unit })
)

(define-read-only (get-labor-rate (skill-level (string-ascii 30)) (region (string-ascii 50)))
  (map-get? labor-rates { skill-level: skill-level, region: region })
)


(define-read-only (get-project-material-details (estimate-id uint) (material-index uint))
  (map-get? project-materials { estimate-id: estimate-id, material-index: material-index })
)

(define-read-only (get-next-estimate-id)
  (var-get next-estimate-id)
)

(define-read-only (get-total-estimates)
  (var-get total-estimates)
)

(define-read-only (get-default-currency)
  (var-get default-currency)
)

(define-read-only (estimate-quick-cost
  (material-type (string-ascii 50))
  (unit (string-ascii 20))
  (quantity uint)
)
  (let (
    (price-info (unwrap! (map-get? material-prices { material-type: material-type, unit: unit }) ERR-MATERIAL-NOT-FOUND))
    (unit-price (get price-per-unit price-info))
    (total-cost (calculate-material-cost quantity unit-price))
  )
    (ok {
      material-type: material-type,
      quantity: quantity,
      unit: unit,
      unit-price: unit-price,
      total-cost: total-cost,
      currency: (get currency price-info),
      supplier: (get supplier price-info)
    })
  )
)

(define-read-only (get-user-estimates (user principal))
  ;; This is a simplified version - in practice, you might want to maintain a separate map
  ;; or use a more sophisticated querying mechanism
  (ok "Use estimate IDs to query individual cost breakdowns")
)

;; title: cost-calculator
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

