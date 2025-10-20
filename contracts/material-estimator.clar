;; Material Estimator Contract
;; Calculate quantities of materials needed for DIY projects

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-INPUT (err u101))
(define-constant ERR-PROJECT-NOT-FOUND (err u102))
(define-constant ERR-CALCULATION-ERROR (err u103))
(define-constant ERR-INSUFFICIENT-DIMENSIONS (err u104))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    project-type: (string-ascii 50),
    length: uint,
    width: uint,
    height: uint,
    area: uint,
    volume: uint,
    material-type: (string-ascii 50),
    calculated-amount: uint,
    waste-factor: uint,
    total-needed: uint,
    calculation-timestamp: uint
  }
)

(define-map material-factors
  { material-type: (string-ascii 50) }
  {
    base-factor: uint,
    waste-percentage: uint,
    unit-coverage: uint,
    density-factor: uint
  }
)

(define-map project-types
  { type-name: (string-ascii 50) }
  {
    calculation-method: (string-ascii 20),
    required-dimensions: uint,
    standard-waste: uint
  }
)

;; Data variables
(define-data-var next-project-id uint u1)
(define-data-var total-projects uint u0)

;; Initialize default material factors
(map-set material-factors
  { material-type: "lumber" }
  {
    base-factor: u100,
    waste-percentage: u10,
    unit-coverage: u1,
    density-factor: u1
  }
)

(map-set material-factors
  { material-type: "paint" }
  {
    base-factor: u350,
    waste-percentage: u5,
    unit-coverage: u350,
    density-factor: u1
  }
)

(map-set material-factors
  { material-type: "flooring" }
  {
    base-factor: u100,
    waste-percentage: u8,
    unit-coverage: u1,
    density-factor: u1
  }
)

(map-set material-factors
  { material-type: "concrete" }
  {
    base-factor: u27,
    waste-percentage: u5,
    unit-coverage: u1,
    density-factor: u27
  }
)

;; Initialize project types
(map-set project-types
  { type-name: "flooring" }
  {
    calculation-method: "area",
    required-dimensions: u2,
    standard-waste: u8
  }
)

(map-set project-types
  { type-name: "painting" }
  {
    calculation-method: "area",
    required-dimensions: u2,
    standard-waste: u5
  }
)

(map-set project-types
  { type-name: "fencing" }
  {
    calculation-method: "linear",
    required-dimensions: u2,
    standard-waste: u10
  }
)

(map-set project-types
  { type-name: "concrete" }
  {
    calculation-method: "volume",
    required-dimensions: u3,
    standard-waste: u5
  }
)

;; Private helper functions
(define-private (calculate-area (length uint) (width uint))
  (* length width)
)

(define-private (calculate-volume (length uint) (width uint) (height uint))
  (* (* length width) height)
)

(define-private (apply-waste-factor (base-amount uint) (waste-percentage uint))
  (let ((waste-amount (/ (* base-amount waste-percentage) u100)))
    (+ base-amount waste-amount)
  )
)

(define-private (get-calculation-method (project-type (string-ascii 50)))
  (match (map-get? project-types { type-name: project-type })
    project-info (get calculation-method project-info)
    "area"
  )
)

(define-private (validate-dimensions (project-type (string-ascii 50)) (length uint) (width uint) (height uint))
  (let ((required-dims (match (map-get? project-types { type-name: project-type })
                        project-info (get required-dimensions project-info)
                        u2)))
    (if (is-eq required-dims u3)
        (and (> length u0) (> width u0) (> height u0))
        (and (> length u0) (> width u0))
    )
  )
)

;; Public functions
(define-public (calculate-materials
  (project-type (string-ascii 50))
  (material-type (string-ascii 50))
  (length uint)
  (width uint)
  (height uint)
)
  (let (
    (project-id (var-get next-project-id))
    (calculation-method (get-calculation-method project-type))
    (material-info (unwrap! (map-get? material-factors { material-type: material-type }) ERR-INVALID-INPUT))
    (base-factor (get base-factor material-info))
    (waste-percentage (get waste-percentage material-info))
    (unit-coverage (get unit-coverage material-info))
  )
    ;; Validate inputs
    (asserts! (validate-dimensions project-type length width height) ERR-INSUFFICIENT-DIMENSIONS)
    
    (let (
      (area (calculate-area length width))
      (volume (calculate-volume length width height))
      (base-amount (if (is-eq calculation-method "volume")
                      (/ volume (get density-factor material-info))
                      (if (is-eq calculation-method "linear")
                          (+ length width)
                          (/ area unit-coverage)
                      )
                   ))
      (total-needed (apply-waste-factor base-amount waste-percentage))
    )
      ;; Store project data
      (map-set projects
        { project-id: project-id }
        {
          owner: tx-sender,
          project-type: project-type,
          length: length,
          width: width,
          height: height,
          area: area,
          volume: volume,
          material-type: material-type,
          calculated-amount: base-amount,
          waste-factor: waste-percentage,
          total-needed: total-needed,
          calculation-timestamp: stacks-block-height
        }
      )
      
      ;; Update counters
      (var-set next-project-id (+ project-id u1))
      (var-set total-projects (+ (var-get total-projects) u1))
      
      (ok {
        project-id: project-id,
        base-amount: base-amount,
        waste-amount: (- total-needed base-amount),
        total-needed: total-needed,
        area: area,
        volume: volume
      })
    )
  )
)

(define-public (update-material-factors
  (material-type (string-ascii 50))
  (base-factor uint)
  (waste-percentage uint)
  (unit-coverage uint)
  (density-factor uint)
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (> base-factor u0) (<= waste-percentage u50)) ERR-INVALID-INPUT)
    
    (map-set material-factors
      { material-type: material-type }
      {
        base-factor: base-factor,
        waste-percentage: waste-percentage,
        unit-coverage: unit-coverage,
        density-factor: density-factor
      }
    )
    (ok true)
  )
)

(define-public (add-project-type
  (type-name (string-ascii 50))
  (calculation-method (string-ascii 20))
  (required-dimensions uint)
  (standard-waste uint)
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= required-dimensions u2) (<= required-dimensions u3)) ERR-INVALID-INPUT)
    
    (map-set project-types
      { type-name: type-name }
      {
        calculation-method: calculation-method,
        required-dimensions: required-dimensions,
        standard-waste: standard-waste
      }
    )
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-project-details (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-material-factors (material-type (string-ascii 50)))
  (map-get? material-factors { material-type: material-type })
)

(define-read-only (get-project-type-info (type-name (string-ascii 50)))
  (map-get? project-types { type-name: type-name })
)

(define-read-only (get-next-project-id)
  (var-get next-project-id)
)

(define-read-only (get-total-projects)
  (var-get total-projects)
)

(define-read-only (estimate-quick-calculation
  (project-type (string-ascii 50))
  (material-type (string-ascii 50))
  (length uint)
  (width uint)
  (height uint)
)
  (let (
    (calculation-method (get-calculation-method project-type))
    (material-info (unwrap! (map-get? material-factors { material-type: material-type }) ERR-INVALID-INPUT))
    (base-factor (get base-factor material-info))
    (waste-percentage (get waste-percentage material-info))
    (unit-coverage (get unit-coverage material-info))
  )
    (let (
      (area (calculate-area length width))
      (volume (calculate-volume length width height))
      (base-amount (if (is-eq calculation-method "volume")
                      (/ volume (get density-factor material-info))
                      (if (is-eq calculation-method "linear")
                          (+ length width)
                          (/ area unit-coverage)
                      )
                   ))
      (total-needed (apply-waste-factor base-amount waste-percentage))
    )
      (ok {
        base-amount: base-amount,
        waste-amount: (- total-needed base-amount),
        total-needed: total-needed,
        area: area,
        volume: volume,
        calculation-method: calculation-method
      })
    )
  )
)

(define-read-only (get-user-projects (user principal))
  ;; This is a simplified version - in practice, you might want to maintain a separate map
  ;; or use a more sophisticated querying mechanism
  (ok "Use project IDs to query individual projects")
)

;; title: material-estimator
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

